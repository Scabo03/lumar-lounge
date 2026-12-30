// Bench.swift
// =====================================================================
// The end-to-end bench (D-114): what every game's bench test stands on.
//
// A bench test plays a REAL session of the real app — real driver, real pacing,
// real spoken channel — the way a blind player does: VoiceOver on, a double tap
// to activate. It checks, on the screen, the things only the player's ear could
// check before; and it leaves behind a diagnostic trace that the host-side judge
// (`trace-check`) holds to the invariants of the spoken channel.
//
// TWO WAYS OF LISTENING, chosen by what the OS offers:
//   • iOS 27 and later — `XCUIDevice.voiceOverService`: VoiceOver really runs, the
//     announcements are really spoken, and the test can read back what was said.
//   • earlier systems — no VoiceOver in a UI test. The app's own VoiceOver mode is
//     switched on instead, so the whole pacing pipeline runs against estimated
//     speaking times. Everything is checked except what only VoiceOver can tell.
//
// THE SAME TEST runs on a simulator and on the phone: nothing here knows which.
// Only the destination passed to `xcodebuild` changes.
//
// Environment (passed by `scripts/bench.sh` as TEST_RUNNER_<NAME>):
//   BENCH_RUN_ID     groups the traces of one bench run            (default: a timestamp)
//   BENCH_VOICEOVER  "0" to keep VoiceOver off even where available (default: on)
//   BENCH_SEED       deals from this seed, to replay a failing run  (default: one per run,
//                    chosen at random and written in the log)

import XCTest

@MainActor
final class Bench {

    let app = XCUIApplication()
    let game: String
    let scenario: String
    let runID: String
    /// iOS VoiceOver is really running for this test.
    private(set) var voiceOverOn = false
    private let started = Date()
    private var lastHeard = ""
    /// `BENCH_LISTEN=0` stops the test from asking VoiceOver what it is saying. Used
    /// to prove that listening does not itself disturb the speech it observes.
    private let listening = ProcessInfo.processInfo.environment["BENCH_LISTEN"] != "0"
    /// What VoiceOver was heard to say, in order, with the second it was first heard.
    private(set) var transcript: [(at: TimeInterval, text: String)] = []

    init(game: String, scenario: String) {
        self.game = game
        self.scenario = scenario
        let environment = ProcessInfo.processInfo.environment
        runID = environment["BENCH_RUN_ID"] ?? "local-\(Int(Date().timeIntervalSince1970))"
    }

    /// The trace label: how the host-side judge finds this run and what to expect of it.
    var label: String { "\(runID)|\(game)|\(scenario)|vo=\(voiceOverOn ? 1 : 0)|mode=\(voiceOverOn ? 0 : 1)" }

    private var elapsed: TimeInterval { Date().timeIntervalSince(started) }

    /// A line in the test log that the bench runner can pick out again.
    func note(_ text: String) {
        print("BENCHLOG|\(runID)|\(game)|\(scenario)|\(String(format: "%.2f", elapsed))|\(text)")
    }

    // MARK: - Launch and teardown

    /// Turns VoiceOver on where the system can, then launches the app into a
    /// recorded, labelled session at the player's real rhythm.
    ///
    /// - Parameter voiceOver: `false` for a test that only LOOKS at the screen: VoiceOver
    ///   off, the app's own mode off, and no trace for the judge.
    func launch(seed: UInt64? = nil, extraArguments: [String] = [], voiceOver: Bool = true) {
        let environment = ProcessInfo.processInfo.environment
        if voiceOver, environment["BENCH_VOICEOVER"] != "0", #available(iOS 27.0, *) {
            do {
                try XCUIDevice.shared.voiceOverService.enable()
                voiceOverOn = XCUIDevice.shared.voiceOverService.isEnabled
            } catch {
                XCTFail("VoiceOver could not be switched on: \(error)")
            }
        } else if #available(iOS 27.0, *) {
            // An earlier test may have left it on; this run asked for it off.
            try? XCUIDevice.shared.voiceOverService.disable()
        }

        var arguments = ["-resetWallet", "-AppleLanguages", "(it)", "-AppleLocale", "it_IT"]
        if voiceOver { arguments += ["-benchLabel", label] }
        if !voiceOverOn { arguments += ["-benchVoiceOverMode", voiceOver ? "on" : "off"] }
        // The deal. No seed is built in: every run plays different hands, so the
        // bench keeps meeting situations nobody scripted. But the seed it played is
        // always WRITTEN DOWN — the runner picks one per run, or it is picked here —
        // so a run that failed can be dealt again, card for card, with BENCH_SEED.
        // A test that asks for a seed of its own gets it, whatever the run deals from: it
        // compares what is on the table with something written down (the reading orders).
        let dealt = seed ?? environment["BENCH_SEED"].flatMap(UInt64.init)
            ?? UInt64.random(in: 1...999_999_999)
        arguments += ["-benchSeed", String(dealt)]
        app.launchArguments += arguments + extraArguments
        app.launch()
        note("launched; voiceOver=\(voiceOverOn) seed=\(dealt) label=\(label)")
        if voiceOverOn { warmUpVoiceOver() }
    }

    /// Waits until VoiceOver is actually SPEAKING. On a simulator that has just been
    /// created, VoiceOver reports itself enabled at once but says nothing for a long
    /// while — measured: up to two minutes before its first word. A bench that
    /// started pressing in that silence would blame the app for it. So nothing is
    /// asserted until VoiceOver has been heard; if it never speaks, that is a fault
    /// of the environment and the test says so.
    private func warmUpVoiceOver() {
        guard #available(iOS 27.0, *) else { return }
        let service = XCUIDevice.shared.voiceOverService
        let began = Date()
        let deadline = began.addingTimeInterval(240)
        while Date() < deadline {
            if let heard = try? service.currentSpeech().utterance, !heard.isEmpty { break }
            // A swipe makes VoiceOver speak the next element as soon as it is able to.
            if let heard = try? service.moveForward().utterance, !heard.isEmpty { break }
            usleep(500_000)
        }
        let waited = Date().timeIntervalSince(began)
        if listen() == nil, (try? service.currentSpeech().utterance) == nil {
            XCTFail("VoiceOver is enabled but did not speak within \(Int(waited)) s: the environment is not ready")
        }
        note("VoiceOver warm-up: first speech after \(String(format: "%.1f", waited)) s")
    }

    /// Leaves the device as it was found: VoiceOver off, app terminated. Called from
    /// `tearDown`, so it runs after a failure too — a simulator left with VoiceOver
    /// on makes every later tap land as a focus move instead of a press.
    func finish() {
        app.terminate()
        if #available(iOS 27.0, *), voiceOverOn {
            try? XCUIDevice.shared.voiceOverService.disable()
        }
        if !transcript.isEmpty {
            note("VoiceOver transcript: \(transcript.count) utterances")
            for entry in transcript { note("heard@\(String(format: "%.2f", entry.at))|\(entry.text)") }
        }
    }

    // MARK: - Finding and pressing

    func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Presses a control the way the current listener would. With VoiceOver that is
    /// TWO gestures, exactly as a blind player makes them: a touch that moves the
    /// cursor onto the control and starts VoiceOver reading it, then a double tap
    /// that activates it — usually while VoiceOver is still speaking. That overlap
    /// is not an accident of the test: it is the very condition under which iOS
    /// drops an announcement the app posts in response (D-108), so the bench
    /// reproduces it on every press.
    func press(_ element: XCUIElement, _ what: String) {
        guard element.exists else { XCTFail("cannot press \(what): it is not on screen"); return }
        if voiceOverOn {
            element.tap()                 // the cursor lands here; VoiceOver starts reading
            usleep(350_000)               // a quick player does not wait for the end
            listen()
            element.doubleTap()           // activate
        } else {
            element.tap()
        }
        note("pressed \(what)")
    }

    /// Two activations as close together as the system allows.
    ///
    /// WITHOUT VoiceOver this is a true finger bounce: one double-tap gesture, two
    /// touches about a tenth of a second apart, well inside the window the input
    /// belt guards (D-106). Two separate `tap()` calls would NOT be one — XCUITest
    /// waits for the app to settle after each, and the second lands a second or two
    /// later, when it proves nothing.
    ///
    /// WITH VoiceOver an activation is itself a double tap, so two of them cannot be
    /// closer than about a second and a half: this is then "two activations in a
    /// row", a weaker thing, and the tests that use it say so. The true bounce is
    /// what the same tests exercise where VoiceOver is off (iOS 18).
    ///
    /// Either way the gesture is made at a POINT of the screen, not on the element:
    /// a finger bounces where it is, whatever is under it by then — the first press
    /// may well have removed the control.
    func pressTwiceQuickly(_ element: XCUIElement, _ what: String) {
        guard element.exists else { XCTFail("cannot press \(what): it is not on screen"); return }
        // An ABSOLUTE point of the screen, worked out once. A coordinate tied to the
        // element is looked up again at every gesture — and the lookup fails when the
        // first press has taken the element away, which is exactly the case to test.
        let frame = element.frame
        let point = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        if voiceOverOn {
            point.tap(); usleep(350_000)
            point.doubleTap(); point.doubleTap()
            note("pressed \(what) twice in a row (two VoiceOver activations)")
        } else {
            point.doubleTap()
            note("pressed \(what) twice in a row (a finger bounce)")
        }
    }

    // MARK: - Waiting (and listening while waiting)

    /// Polls until `condition` holds. Every poll also samples what VoiceOver is
    /// saying, so the time spent waiting builds the transcript of the session.
    @discardableResult
    func wait(_ timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while true {
            if condition() { return true }
            if Date() >= deadline { return false }
            listen()
            usleep(150_000)
        }
    }

    /// Waits for an element to be present and usable.
    func waitUsable(_ element: XCUIElement, _ timeout: TimeInterval) -> Bool {
        wait(timeout) { element.exists && element.isEnabled && element.isHittable }
    }

    /// Whether a button is drawn lit — as a sighted player sees it — rather than dimmed:
    /// the average brightness of what is on screen where it stands.
    func looksLit(_ element: XCUIElement) -> Bool {
        guard let image = element.screenshot().image.cgImage else { return false }
        var pixel = [UInt8](repeating: 0, count: 4)
        guard let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))     // one pixel = the average
        return (Int(pixel[0]) + Int(pixel[1]) + Int(pixel[2])) / 3 > 90
    }

    /// Lets time pass while still listening.
    func listenFor(_ seconds: TimeInterval) { wait(seconds) { false } }

    /// Samples VoiceOver's current speech and records it if it is new.
    @discardableResult
    func listen() -> String? {
        guard voiceOverOn, listening, #available(iOS 27.0, *) else { return nil }
        guard let heard = try? XCUIDevice.shared.voiceOverService.currentSpeech().utterance,
              !heard.isEmpty else { return nil }
        if heard != lastHeard {
            lastHeard = heard
            transcript.append((elapsed, heard))
        }
        return heard
    }

    /// Swipes VoiceOver to the next element and returns what it said there (nil
    /// where VoiceOver cannot run). Used to prove the cursor is where it should be:
    /// from a given element, the NEXT one is known.
    func voiceOverNext() -> String? {
        guard voiceOverOn, #available(iOS 27.0, *) else { return nil }
        guard let heard = try? XCUIDevice.shared.voiceOverService.moveForward().utterance else { return nil }
        if heard != lastHeard { lastHeard = heard; transcript.append((elapsed, heard)) }
        return heard
    }

    /// Walks VoiceOver through everything it can reach from where the cursor is:
    /// back to the first element, then forward to the last. Returns what it read, in
    /// reading order. This is the blind player exploring a screen by swipes — and the
    /// only way to know what VoiceOver can REACH, which is not what XCUITest can see
    /// (its hierarchy lists the elements hidden from accessibility too).
    func voiceOverReach(limit: Int = 45) -> [String] {
        guard voiceOverOn, #available(iOS 27.0, *) else { return [] }
        let service = XCUIDevice.shared.voiceOverService
        // At either end of a screen VoiceOver stays where it is and, after a pause,
        // repeats the element it is on: a repeat that took long is the end.
        func walk(_ step: () throws -> String?, _ limit: Int) -> [String] {
            var read: [String] = []
            for _ in 0..<limit {
                let began = Date()
                guard let heard = try? step(), !heard.isEmpty else { break }
                if heard == read.last, Date().timeIntervalSince(began) > 1.2 { break }
                read.append(heard)
            }
            return read
        }
        let first = walk({ try service.moveBackward().utterance }, 30).last
        var reached = walk({ try service.moveForward().utterance }, limit)
        if let first, reached.first != first { reached.insert(first, at: 0) }     // where the walk starts from
        for heard in reached where heard != lastHeard { lastHeard = heard; transcript.append((elapsed, heard)) }
        return reached
    }

    /// D-027, D-118: a modal box hides EVERYTHING behind it, the frame around the table
    /// included. Explores the box the way a blind player does and fails on every element
    /// of the screen BEHIND it that VoiceOver can still reach. `outside` are identifiers
    /// of elements that are not the box's. Where VoiceOver cannot run nothing is checked.
    ///
    /// `ownPrefix` is how the box's own identifiers begin. The box and what is behind it
    /// may carry the same name — the amount in the raise box is called like the button
    /// that opened it — and VoiceOver reading the box's own element is no leak.
    func expectNothingReachable(behind modal: String, outside identifiers: [String], ownPrefix: String,
                                file: StaticString = #filePath, line: UInt = #line) {
        guard voiceOverOn else { return }
        let behind = identifiers.map { element($0) }.filter(\.exists).map(\.label).filter { !$0.isEmpty }
        // The hierarchy XCUITest sees lists the hidden elements too: if none of them is
        // there at all, the check below would pass by looking at nothing.
        XCTAssertFalse(behind.isEmpty, "\(modal): none of the elements behind it was found, so nothing was checked",
                       file: file, line: line)
        let own = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", ownPrefix))
            .allElementsBoundByIndex.map(\.label).filter { !$0.isEmpty }
        let reached = voiceOverReach()
        XCTAssertFalse(reached.isEmpty, "\(modal): VoiceOver read nothing inside the box", file: file, line: line)
        let foreign = reached.filter { heard in !own.contains { Self.says(heard, $0) } }
        let leaked = behind.filter { label in foreign.contains { Self.says($0, label) } }
        note("VoiceOver reach inside \(modal): \(reached.count) element(s); from behind it: \(leaked.isEmpty ? "none" : "\(leaked)")")
        XCTAssertTrue(leaked.isEmpty, "\(modal): VoiceOver walks out of the box onto \(leaked)", file: file, line: line)
    }

    // MARK: - Known defects

    /// Reports whether a KNOWN defect showed itself in this run. See `KnownDefect`.
    func observe(_ defect: KnownDefect, manifested: Bool, _ detail: String = "") {
        note("known-defect|\(defect.name)|\(manifested ? "seen" : "not seen")|\(detail)")
    }

    /// The utterances first heard at or after `mark` seconds into the test.
    func heard(since mark: TimeInterval) -> [String] {
        transcript.filter { $0.at >= mark }.map(\.text)
    }

    var now: TimeInterval { elapsed }

    // MARK: - Assertions the ear used to make

    /// VoiceOver must come to rest on `element`. Skipped (not failed) where
    /// VoiceOver cannot run — the trace still records the landing there.
    ///
    /// Two ways of knowing, tried in this order:
    ///  1. LISTENING. A landing makes VoiceOver read the element, so within a few
    ///     seconds it should be heard speaking that element's label.
    ///  2. PROBING. An announcement already in flight can drown the landing's read:
    ///     the cursor is in the right place but nothing said so. Then the test asks
    ///     the cursor itself — one swipe away and one swipe back makes VoiceOver read
    ///     the element it is on. This disturbs the speech in progress, so it is the
    ///     fallback, never the first resort, and the log says when it was needed.
    func expectFocus(on element: XCUIElement, _ what: String, within timeout: TimeInterval = 7,
                     file: StaticString = #filePath, line: UInt = #line) {
        expectFocus(onAnyOf: [element], what, within: timeout, file: file, line: line)
    }

    /// As above, for a ZONE: the cursor must be on one of several elements that
    /// together are the place the player needs to be (the hero zone of a poker
    /// table is the stack and the cards). The log says which one it was.
    func expectFocus(onAnyOf elements: [XCUIElement], _ what: String, within timeout: TimeInterval = 7,
                     file: StaticString = #filePath, line: UInt = #line) {
        guard voiceOverOn else { return }
        // A landing can be read a moment BEFORE the test gets here (the press that
        // caused it returns after VoiceOver has begun), so look a little way back too.
        let mark = max(0, elapsed - 1.5)
        func labels() -> [String] { elements.filter(\.exists).map(\.label).filter { !$0.isEmpty } }
        func matched(_ utterances: [String]) -> String? {
            let candidates = labels()
            return candidates.first { label in utterances.contains { Self.says($0, label) } }
        }
        var found: String?
        func heardIt() -> Bool {
            let spoken = listen() ?? ""
            found = matched([spoken] + heard(since: mark))
            return found != nil
        }
        if wait(timeout, heardIt) || heardIt() {
            note("focus landed on \(what) (heard: «\(String((found ?? "").prefix(40)))»)")
            return
        }
        guard !labels().isEmpty else {
            XCTFail("VoiceOver focus cannot be on \(what): none of its elements is on screen", file: file, line: line)
            return
        }
        let probed = probeCursor()
        if let on = matched(probed) {
            note("focus is on \(what) (probed: «\(String(on.prefix(40)))»; its landing was not spoken — drowned by: \(heard(since: mark).suffix(2)))")
        } else {
            XCTFail("VoiceOver focus is not on \(what) (\(labels().map { "«\($0.prefix(50))»" }.joined(separator: " / "))). "
                    + "Heard since the landing was due: \(heard(since: mark).suffix(4)); the cursor itself is on: \(probed)",
                    file: file, line: line)
        }
    }

    /// Makes VoiceOver say which element its cursor is on: one step away and one
    /// step back, in both directions (so it works at either end of the screen).
    private func probeCursor() -> [String] {
        guard #available(iOS 27.0, *) else { return [] }
        let service = XCUIDevice.shared.voiceOverService
        var found: [String] = []
        if (try? service.moveForward()) != nil, let back = try? service.moveBackward().utterance { found.append(back) }
        if (try? service.moveBackward()) != nil, let forth = try? service.moveForward().utterance { found.append(forth) }
        return found
    }

    /// Whether what VoiceOver said is that element's label.
    ///
    /// Two facts about what the service reports shape the comparison. It hands back
    /// at most the first 64 characters of an utterance, so a long label arrives cut;
    /// and a label with a live value in it ("La tua mano, 13 carte.") may have been
    /// read a moment before the value changed. So: an exact prefix either way, or —
    /// for those two cases — the same first three words.
    static func says(_ utterance: String, _ label: String) -> Bool {
        let u = normalise(utterance), l = normalise(label)
        guard !u.isEmpty, !l.isEmpty else { return false }
        if u.hasPrefix(l) { return true }                       // label, then trait and hint
        if u.count >= 40, l.hasPrefix(u) { return true }        // a long label, cut at 64 characters
        let uw = u.split(separator: " "), lw = l.split(separator: " ")
        let shared = zip(uw, lw).prefix { $0 == $1 }.count
        return shared >= 3 && shared >= min(lw.count, 4) - 1    // same opening, different live value
    }

    static func normalise(_ text: String) -> String {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    // MARK: - Subtree stability

    /// The identifiers of the accessibility elements matching `prefix`, in the order
    /// the system reports them. Two snapshots taken either side of a state change
    /// must be equal for a subtree that is meant to be stable (D-046).
    func identifiers(startingWith prefix: String) -> [String] {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
            .allElementsBoundByIndex
            .map(\.identifier)
    }

    /// No two elements of a screen may carry the same identifier: it means a
    /// container's name was pushed down onto its children, and none of them can be
    /// addressed (the blackjack wager box, found by this very check).
    func expectUniqueIdentifiers(_ screen: String, ignoring allowed: Set<String> = [],
                                 file: StaticString = #filePath, line: UInt = #line) {
        let all = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier != ''"))
            .allElementsBoundByIndex
            .map(\.identifier)
        // Only OUR identifiers: SwiftUI names an SF Symbol image after the symbol
        // ("chevron.right"), and five rows legitimately carry five of those.
        let namespaces = ["home.", "riverwood.", "skypool.", "clocktower.", "table.", "hero.", "action.", "raise.",
                          "draw.", "drawtable.", "bet.", "blackjack.", "roulette.", "machiavelli.", "opponent.",
                          "seat.", "stud", "omaha", "settings.", "chrome.", "debug.", "endgame.", "root.", "rules."]
        let ours = all.filter { id in namespaces.contains { id.hasPrefix($0) } || id.hasSuffix("box") }
        let repeated = Dictionary(grouping: ours, by: { $0 }).filter { $0.value.count > 1 && !allowed.contains($0.key) }
        XCTAssertTrue(repeated.isEmpty,
                      "\(screen): identifiers shared by more than one element: \(repeated.mapValues(\.count))",
                      file: file, line: line)
    }

    // MARK: - Accessibility audit

    /// Runs Xcode's accessibility audit on the current screen, under the policy in
    /// `BenchAudit`: some kinds of finding FAIL the test, the others are recorded as
    /// declared debt and counted, so they are visible and cannot grow unnoticed.
    ///
    /// - Parameter kinds: what to look for; by default everything the policy asks of this
    ///   screen in a session.
    func audit(_ screen: String, kinds: XCUIAccessibilityAuditType? = nil,
               file: StaticString = #filePath, line: UInt = #line) {
        var failing: [String] = []
        var debt: [String] = []
        // What the audit was looking at, kept with the test result.
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "audit-\(screen.replacingOccurrences(of: " ", with: "-"))"
        shot.lifetime = .keepAlways
        XCTContext.runActivity(named: "audit \(screen)") { $0.add(shot) }
        do {
            try app.performAccessibilityAudit(for: kinds ?? BenchAudit.kinds(inASessionOn: screen)) { issue in
                let identifier = issue.element?.identifier ?? ""
                let label = issue.element?.label ?? ""
                let subject = identifier.isEmpty ? label : identifier
                let contrast = issue.auditType == .contrast
                let inSight = !contrast || self.isInSight(issue.element)
                let temporary = contrast && self.isOnADebugBadge(issue.element)
                let disabled = contrast && inSight && self.isOnADisabledControl(issue.element)
                let kind = issue.auditType.benchName + (inSight ? "" : " out of sight")
                    + (disabled ? " on a disabled control" : "")
                let line = "\(kind)|\(subject)|\(issue.compactDescription)"
                if BenchAudit.fails(issue, on: screen, inSight: inSight, temporary: temporary, disabled: disabled) {
                    failing.append(line)
                } else {
                    debt.append(line)
                }
                return true     // handled here: failures are reported once, below, all together
            }
        } catch {
            XCTFail("\(screen): the accessibility audit could not run: \(error)", file: file, line: line)
        }
        note("audit \(screen): \(failing.count) failing, \(debt.count) recorded as debt")
        for entry in failing { note("audit-fail|\(screen)|\(entry)") }
        for entry in debt { note("audit-debt|\(screen)|\(entry)") }
        XCTAssertTrue(failing.isEmpty,
                      "\(screen): the accessibility audit found \(failing.count) issue(s) of an enforced kind:\n  "
                      + failing.joined(separator: "\n  "), file: file, line: line)
    }

    /// Whether the player can SEE an element: nothing lies over it — a box's darkening
    /// layer does — and it is not past the end of the area it scrolls in. The audit judges
    /// the colours at the spot where the element would be, whether or not it shows there.
    private func isInSight(_ element: XCUIElement?) -> Bool {
        guard let element, element.exists else { return true }     // nothing to judge by: keep it
        guard element.isHittable else { return false }
        let centre = CGPoint(x: element.frame.midX, y: element.frame.midY)
        let sameText = NSPredicate(format: "label == %@", element.label)
        return app.scrollViews.allElementsBoundByIndex.allSatisfy { area in
            area.frame.contains(centre)
                || !area.descendants(matching: element.elementType).matching(sameText).firstMatch.exists
        }
    }

    /// Whether an element is a control that cannot be pressed now, or the text of one: the
    /// audit reports the text inside a button as an element of its own, which is enabled
    /// whatever its button is — so the button is found by where it stands.
    private func isOnADisabledControl(_ element: XCUIElement?) -> Bool {
        guard let element, element.exists else { return false }
        if !element.isEnabled { return true }
        let frame = element.frame
        return app.buttons.allElementsBoundByIndex
            .contains { $0.exists && !$0.isEnabled && $0.frame.insetBy(dx: -2, dy: -2).contains(frame) }
    }

    /// Whether an element is part of one of the two temporary debug badges.
    private func isOnADebugBadge(_ element: XCUIElement?) -> Bool {
        guard let element, element.exists else { return false }
        return ["debug.diagnostics.badge", "debug.freeplay.badge"].map { self.element($0) }
            .contains { $0.exists && $0.frame.insetBy(dx: -2, dy: -2).contains(element.frame) }
    }

    // MARK: - Getting to a table

    /// Home → casino → table, pressing as the listener would.
    func open(casino: String, table: String) {
        // On screen as it stands, or past its end: at the largest text sizes Home and the
        // lobbies are long, and the press scrolls to the row by itself. Either way the
        // transition is over.
        func ready(_ row: XCUIElement, _ timeout: TimeInterval) -> Bool {
            guard wait(timeout, { row.exists && row.isEnabled }) else { return false }
            _ = wait(2) { row.isHittable }
            return true
        }
        let entry = app.buttons["home.casino.\(casino)"]
        XCTAssertTrue(ready(entry, 30), "Home never showed the \(casino) casino")
        press(entry, "casino \(casino)")
        let row = app.buttons[table]
        XCTAssertTrue(ready(row, 20), "the \(casino) lobby never showed table \(table)")
        press(row, "table \(table)")
    }

    /// Stands up from the table and checks the lobby comes back.
    func leaveTable(to casino: String, button identifier: String = "table.leave") {
        let leave = element(identifier)
        guard wait(10, { leave.exists && leave.isHittable }) else {
            XCTFail("the leave-table control is not reachable"); return
        }
        press(leave, "leave table")
        XCTAssertTrue(wait(20) { self.element("\(casino).title").exists },
                      "leaving the table did not bring the \(casino) lobby back")
    }
}

/// A defect the bench can SEE, that the project knows about and has not yet decided
/// to fix (each is in ROADMAP.md with its evidence). It is checked, counted and
/// printed on every run — never silently tolerated — and it does not fail the run:
/// a bench that is red for reasons everyone already knows teaches people to stop
/// reading red. The day one is fixed, its `observe` becomes an ordinary assertion
/// and its entry is deleted from here.
///
/// THE LIST IS EMPTY. The three it was born with — the stale "0 carte" at Machiavelli,
/// the frame reachable behind a modal box, the second Draw of a double press — were
/// fixed in December 2026 (D-118…D-121) and are assertions now. To add one:
///
///     static let somethingSeen = KnownDefect(name: "game-what-happens")
///
/// with the evidence in its comment and a line in ROADMAP.md.
struct KnownDefect {
    let name: String
}

extension XCUIAccessibilityAuditType {
    var benchName: String {
        switch self {
        case .contrast: return "contrast"
        case .elementDetection: return "element detection"
        case .hitRegion: return "hit region"
        case .sufficientElementDescription: return "element description"
        case .dynamicType: return "dynamic type"
        case .textClipped: return "text clipped"
        case .trait: return "trait"
        default: return "audit type \(rawValue)"
        }
    }
}

/// Every bench test class: one `Bench` per test, always wound down.
@MainActor
class BenchTestCase: XCTestCase {
    private(set) var bench: Bench!

    /// The game and scenario this class benches; subclasses override.
    class var game: String { "unknown" }

    func start(_ scenario: String, extraArguments: [String] = [], seed: UInt64? = nil, voiceOver: Bool = true) {
        continueAfterFailure = true
        bench = Bench(game: type(of: self).game, scenario: scenario)
        bench.launch(seed: seed, extraArguments: extraArguments, voiceOver: voiceOver)
    }

    override func tearDown() async throws {
        await MainActor.run { bench?.finish() }
        try await super.tearDown()
    }
}
