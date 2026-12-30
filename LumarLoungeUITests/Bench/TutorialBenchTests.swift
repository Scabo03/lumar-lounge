// TutorialBenchTests.swift
// =====================================================================
// The tutorials on the bench (D-150): the real app, the real croupier's turn on the spoken
// channel, VoiceOver on where the system can run it.
//
// THE BENCH DOES NOT KNOW THE SCRIPTS. A tutorial says where it stands in an element only a
// program looks at (`tutorial.probe`): which step, of which kind, what it asks for, what is
// dimmed. The bench reads that and does what a player who listens would do — finds what the
// croupier asks to find, presses what he asks to press — and, on the way, presses every
// dimmed button it meets, to see that none of them acts. So a script can change without a
// line of this file changing, and the same code plays all three games.
//
// What is asserted here: every step goes on; no control is ever disabled; a dimmed one never
// moves the step; the player's chips are what they were. What the trace judge adds
// (`trace-check`): nothing talks over the croupier, a phrase waits for the voice, repetitions
// wait for stillness and are two at most, a dimmed control never acts.

import XCTest

/// Plays a tutorial by reading its probe.
@MainActor
struct TutorialPlayer {
    let bench: Bench

    /// Where the tutorial stands: "step=T18;kind=premi;phase=listening;expect=action.checkcall;…".
    ///
    /// Read from ONE snapshot of the element, and empty when there is none: the probe goes
    /// away with the table, and asking a missing element for its label is a test failure of
    /// its own — the last step of every tutorial is the one that closes the table.
    func probe() -> [String: String] {
        guard let text = try? bench.element("tutorial.probe").snapshot().label else { return [:] }
        var fields: [String: String] = [:]
        for part in text.split(separator: ";") {
            let pair = part.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            if pair.count == 2 { fields[String(pair[0])] = String(pair[1]) } else { fields[String(part)] = "" }
        }
        return fields
    }

    func ids(_ field: String?) -> [String] { (field ?? "").split(separator: ",").map(String.init) }

    /// The chips the lobby shows.
    func lobbyChips() -> String { bench.element("chrome.chips").label }

    /// Waits for the tutorial to be at a step other than `step`, or over.
    @discardableResult
    func waitToLeave(_ step: String, _ timeout: TimeInterval = 90) -> Bool {
        bench.wait(timeout) {
            let now = probe()
            return now["step"] != step || now["over"] != nil || now["declined"] != nil
        }
    }

    /// Waits until the step has begun: its phrase asked for, the game no longer flowing by itself.
    func waitToBegin(_ step: String, _ timeout: TimeInterval = 120) -> Bool {
        bench.wait(timeout) {
            let now = probe()
            return now["step"] != step || (now["phase"] != "waiting" && now["phase"] != nil)
        }
    }

    /// Presses every control that is dimmed at this step, once: none of them may move the step.
    func pressTheDimmed(at step: String, _ pressed: inout Set<String>) {
        for id in ids(probe()["dim"]) where !pressed.contains("\(step)|\(id)") {
            let control = bench.element(id)
            guard control.exists, control.isHittable else { continue }
            pressed.insert("\(step)|\(id)")
            XCTAssertTrue(control.isEnabled, "\(step): \(id) is dimmed, and must still be enabled and reachable")
            bench.press(control, "dimmed \(id) at \(step)")
            bench.listenFor(1.2)
            XCTAssertEqual(probe()["step"], step, "\(step): pressing the dimmed \(id) moved the tutorial on")
            XCTAssertTrue(control.exists, "\(step): the dimmed \(id) is gone after being pressed")
        }
    }

    /// Brings VoiceOver's cursor to an element the way a player who swipes does; where
    /// VoiceOver cannot run there is no cursor, and the step goes on by itself.
    func find(_ identifier: String, at step: String) {
        guard bench.voiceOverOn, #available(iOS 27.0, *) else { return }
        let service = XCUIDevice.shared.voiceOverService
        // Backwards first, then forwards: wherever the cursor is, the element is on the way.
        for move in [{ try service.moveBackward() }, { try service.moveForward() }] {
            for _ in 0..<26 {
                if probe()["step"] != step { return }
                _ = try? move()
                usleep(250_000)
                bench.listen()
            }
        }
        // Not met by swiping (a box, or an end of the screen): touch it, as exploring by touch does.
        if probe()["step"] == step, bench.element(identifier).exists { bench.element(identifier).tap() }
    }

    /// Plays from wherever the tutorial is to its end. `answer` decides the two choices.
    func play(wrongPresses: Bool = true, subtitles: Bool = false, stopAt: String? = nil,
              file: StaticString = #filePath, line: UInt = #line) {
        var pressed: Set<String> = []
        var seen: [String] = []
        let deadline = Date().addingTimeInterval(30 * 60)
        while Date() < deadline {
            let now = probe()
            guard let step = now["step"], let kind = now["kind"] else { break }       // over
            if step == stopAt { break }
            if seen.last != step { seen.append(step); bench.note("tutorial step \(step) \(kind)") }
            guard waitToBegin(step) else {
                XCTFail("\(step) never began: the game it waits for did not come", file: file, line: line); return
            }
            if probe()["step"] != step { continue }

            // No control of the table is ever disabled in a tutorial (D-139).
            for id in ids(probe()["dim"]) + ids(probe()["expect"]) {
                let control = bench.element(id)
                if control.exists { XCTAssertTrue(control.isEnabled, "\(step): \(id) is disabled", file: file, line: line) }
            }

            switch kind {
            case "dice":
                break
            case "trova":
                if let target = now["find"] { find(target, at: step) }
            case "scegli":
                if wrongPresses { pressTheDimmed(at: step, &pressed) }
                let lesson = step.hasSuffix("00")
                let choice = lesson || subtitles ? now["yes"] : now["no"]
                if let choice { bench.press(bench.element(choice), "\(step): \(choice)") }
            case "premi":
                if wrongPresses { pressTheDimmed(at: step, &pressed) }
                guard let wanted = ids(probe()["expect"]).first else { break }
                let control = bench.element(wanted)
                guard bench.wait(20, { control.exists && control.isHittable }) else {
                    XCTFail("\(step): \(wanted) is what the croupier asks for, and it is not on screen", file: file, line: line); return
                }
                bench.press(control, "\(step): \(wanted)")
            case "regola":
                if wrongPresses { pressTheDimmed(at: step, &pressed) }
                adjust(step, wrongPresses: wrongPresses)
            default:
                XCTFail("\(step): a step of a kind the bench does not know (\(kind))", file: file, line: line); return
            }
            guard waitToLeave(step) else {
                XCTFail("\(step) (\(kind)) never went on. Probe: \(probe())", file: file, line: line); return
            }
        }
        bench.note("tutorial steps: \(seen.joined(separator: " "))")
    }

    /// Brings an element of a row that scrolls under the finger. With VoiceOver the row
    /// follows the cursor: the cursor is walked towards the element, as a player who swipes
    /// does. Without VoiceOver the tap scrolls by itself.
    func bringIntoReach(_ element: XCUIElement) {
        guard bench.voiceOverOn, #available(iOS 27.0, *), element.exists, !element.isHittable else { return }
        let service = XCUIDevice.shared.voiceOverService
        for move in [{ try service.moveForward() }, { try service.moveBackward() }] {
            for _ in 0..<70 {
                if element.isHittable { return }
                _ = try? move()
                usleep(200_000)
                bench.listen()
            }
        }
    }

    /// The Machiavelli's box: its ribbon holds the hand and the whole table, so the probe names
    /// the cards the step asks for (`pick`) and one it does not (`other`). The other is pressed
    /// first, and must not be selected; then each of the asked ones, in the ribbon's order.
    private func compose(_ step: String, wrongPresses: Bool) {
        func pool() -> Int { bench.identifiers(startingWith: "machiavelli.pool.card.").count }
        if wrongPresses, let other = probe()["other"], !other.isEmpty {
            let card = bench.element(other)
            bringIntoReach(card)
            if card.exists, card.isHittable {
                let before = pool()
                bench.press(card, "\(step): a card the keeper does not ask for")
                bench.listenFor(1.5)
                XCTAssertEqual(pool(), before, "\(step): a card the step does not ask for was selected")
                XCTAssertEqual(probe()["step"], step, "\(step): a card the step does not ask for moved the tutorial on")
            }
        }
        for _ in 0..<8 where probe()["step"] == step {
            guard let next = ids(probe()["pick"]).first else { break }
            let card = bench.element(next)
            bringIntoReach(card)
            bench.press(card, "\(step): \(next)")
            XCTAssertTrue(bench.wait(8) { !ids(probe()["pick"]).contains(next) || probe()["step"] != step },
                          "\(step): \(next) is a card the keeper asks for, and pressing it did not select it")
        }
    }

    /// Brings the open box to the value the step asks for.
    private func adjust(_ step: String, wrongPresses: Bool) {
        let now = probe()
        if now["pick"] != nil || now["other"] != nil {
            compose(step, wrongPresses: wrongPresses)
            return
        }
        if now["cards"] != nil {
            // The exchange box: every card once. A card the script keeps refuses; the ones it
            // changes are selected — and then the box holds what the step asks for.
            for index in 0..<5 where probe()["step"] == step {
                let card = bench.element("draw.card.\(index)")
                if card.exists { bench.press(card, "\(step): card \(index)") }
                bench.listenFor(0.8)
            }
            return
        }
        guard let target = now["target"].flatMap(Int.init) else { return }
        let plus = bench.element(bench.element("raise.plus").exists ? "raise.plus" : "bet.plus")
        let minus = bench.element(bench.element("raise.minus").exists ? "raise.minus" : "bet.minus")
        for _ in 0..<12 where probe()["step"] == step {
            guard let value = probe()["value"].flatMap(Int.init), value != target else { break }
            bench.press(value < target ? plus : minus, "\(step): \(value < target ? "plus" : "minus")")
            bench.listenFor(0.6)
        }
    }
}

/// What the tutorials share on the bench.
@MainActor
class TutorialBenchTestCase: BenchTestCase {
    /// The casino, the lobby row of the table the tutorial is offered at, and of the tutorial itself.
    class var casino: String { "riverwood" }
    class var table: String { "" }
    class var tutorial: String { "" }

    /// From Home into the casino's lobby.
    private func enterTheCasino() {
        let entry = bench.app.buttons["home.casino.\(Self.casino)"]
        XCTAssertTrue(bench.wait(30) { entry.exists && entry.isEnabled }, "Home never showed the casino \(Self.casino)")
        bench.press(entry, "casino \(Self.casino)")
    }

    /// The whole lesson: sat down for the first time, offered, taken, played to the end.
    func playTheLessonFromTheOffer() {
        start("lesson", extraArguments: ["-benchTutorial", "offer"])
        let player = TutorialPlayer(bench: bench)
        enterTheCasino()
        let row = bench.app.buttons[Self.table]
        XCTAssertTrue(bench.wait(20) { row.exists }, "the lobby never showed \(Self.table)")

        // The lobby lists the tutorials under the tables — and none for the Roulette (D-149).
        XCTAssertTrue(bench.element(Self.tutorial).exists, "the lobby has no row for \(Self.tutorial)")
        XCTAssertTrue(bench.element("\(Self.casino).tutorials.header").exists)
        XCTAssertFalse(bench.element("\(Self.casino).tutorial.roulette").exists, "the Roulette offers no tutorial")
        let chipsBefore = player.lobbyChips()

        bench.press(row, "table \(Self.table)")
        XCTAssertTrue(bench.wait(40) { player.probe()["step"] != nil },
                      "sitting down for the first time did not open on the croupier's offer")
        XCTAssertTrue(player.probe()["step"]?.hasSuffix("00") == true, "the first step is the offer: \(player.probe())")

        player.play()

        // The last step is "Lascia il tavolo": pressing it brings the lobby back.
        XCTAssertTrue(bench.wait(30) { self.bench.element("\(Self.casino).title").exists },
                      "the tutorial did not end on the lobby")
        XCTAssertEqual(player.lobbyChips(), chipsBefore, "the player's chips changed over a tutorial")
        bench.note("tutorial done; chips \(chipsBefore) before and after")

        // Offered once: the same table now opens as a table, on its first hand. The test ends
        // there, at the table: how each game is left in the middle of play is its own bench's
        // business (the blackjack opens on its wager box, with the leave button behind it).
        bench.press(bench.app.buttons[Self.table], "table \(Self.table), again")
        XCTAssertTrue(bench.wait(30) { self.bench.element("table.leave").exists }, "the table did not open")
        bench.listenFor(6)
        XCTAssertFalse(bench.element("tutorial.probe").exists, "the tutorial was offered a second time")
        bench.note("second visit: the table, and no offer")
    }

    /// Opens the tutorial from the lobby's list, and waits for the croupier's first step.
    func openFromTheList(_ scenario: String, extraArguments: [String] = [], voiceOver: Bool = true) -> TutorialPlayer {
        start(scenario, extraArguments: ["-benchTutorial", "none"] + extraArguments, voiceOver: voiceOver)
        let player = TutorialPlayer(bench: bench)
        enterTheCasino()
        let row = bench.app.buttons[Self.tutorial]
        XCTAssertTrue(bench.wait(20) { row.exists }, "the lobby never showed \(Self.tutorial)")
        bench.press(row, "tutorial \(Self.tutorial)")
        XCTAssertTrue(bench.wait(40) { player.probe()["step"] != nil }, "the tutorial did not open")
        XCTAssertTrue(player.probe()["step"]?.hasSuffix("01") == true,
                      "opened from the list, the tutorial starts from the welcome: \(player.probe())")
        return player
    }
}

@MainActor
final class TexasTutorialBenchTests: TutorialBenchTestCase {
    override class var game: String { "tutorialtexas" }
    override class var table: String { "riverwood.table.classic" }
    override class var tutorial: String { "riverwood.tutorial.texas" }

    func testTheLessonFromTheOfferToTheExit() { playTheLessonFromTheOffer() }

    /// The player does nothing: the croupier repeats himself twice, then is silent — and the
    /// table is not frozen (D-139).
    func testTwoRepetitionsThenSilence() {
        let player = openFromTheList("idle")
        // T02, the choice of the subtitles: the first step that waits for the player.
        XCTAssertTrue(bench.wait(60) { player.probe()["kind"] == "scegli" && player.probe()["phase"] == "listening" },
                      "the choice of the subtitles never came")
        let step = player.probe()["step"] ?? ""
        XCTAssertTrue(bench.wait(40) { player.probe()["reps"] == "1" }, "no first repetition after stillness")
        XCTAssertTrue(bench.wait(50) { player.probe()["reps"] == "2" }, "no second repetition")
        bench.listenFor(45)        // longer than either wait: a third would have come by now
        XCTAssertEqual(player.probe()["reps"], "2", "the croupier repeated himself a third time")
        XCTAssertEqual(player.probe()["step"], step, "the step moved by itself")
        // …and the right control still answers.
        if let yes = player.probe()["yes"] { bench.press(bench.element(yes), "the choice, after the silence") }
        XCTAssertTrue(player.waitToLeave(step, 30), "after the silence the table no longer answered")
        bench.leaveTable(to: "riverwood")
    }

    /// The player keeps moving the cursor: no repetition comes while they explore; one comes
    /// when they stop (D-139).
    func testNoRepetitionWhileThePlayerExplores() {
        let player = openFromTheList("explore")
        guard bench.voiceOverOn else { return }      // without VoiceOver there is no cursor to move
        XCTAssertTrue(bench.wait(60) { player.probe()["kind"] == "scegli" && player.probe()["phase"] == "listening" },
                      "the choice of the subtitles never came")
        let places = ["opponent.1", "table.pot", "hero.cards", "opponent.2", "table.board", "hero.stack"]
        let until = Date().addingTimeInterval(40)
        var index = 0
        while Date() < until {
            bench.element(places[index % places.count]).tap()     // a touch moves the cursor there
            index += 1
            bench.listenFor(3.5)
            XCTAssertEqual(player.probe()["reps"], "0", "the croupier repeated himself to a player who was exploring")
        }
        XCTAssertTrue(bench.wait(40) { player.probe()["reps"] == "1" }, "no repetition once the player had stopped")
        bench.leaveTable(to: "riverwood")
    }

    /// The subtitles, looked at (D-141): chosen, they are written in their band, above the
    /// felt and inside the screen, at the ordinary text size and at the largest; not chosen,
    /// the band takes no room at all.
    func testSubtitlesAreWrittenInTheirBandAndNowhereElse() {
        for category in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            for wanted in [true, false] {
                let player = openFromTheList("subtitles", extraArguments: ["-UIPreferredContentSizeCategoryName", category],
                                             voiceOver: false)
                defer { bench.finish() }
                let band = bench.element("tutorial.band")
                player.play(wrongPresses: false, subtitles: wanted, stopAt: "T09")
                XCTAssertEqual(player.probe()["subs"], wanted ? "1" : "0")
                let screen = bench.app.frame
                if wanted {
                    XCTAssertTrue(bench.wait(20) { band.exists && band.frame.height > 10 }, "\(category): the subtitles are not on screen")
                    XCTAssertFalse(band.label.isEmpty)
                    XCTAssertTrue(screen.contains(band.frame.insetBy(dx: 1, dy: 1)), "\(category): the band leaves the screen: \(band.frame)")
                    let felt = bench.element("table.container").frame
                    let buttons = bench.element("action.checkcall").frame
                    XCTAssertLessThanOrEqual(band.frame.maxY, felt.minY + 2, "\(category): the band covers the felt")
                    XCTAssertGreaterThanOrEqual(band.frame.minY, bench.element("opponent.1").frame.maxY - 2,
                                                "\(category): the band covers the opponents")
                    XCTAssertLessThanOrEqual(felt.maxY, buttons.minY + 2, "\(category): the felt was pushed onto the buttons")
                } else {
                    XCTAssertTrue(!band.exists || band.frame.height < 1, "\(category): without subtitles the band takes room: \(band.frame)")
                }
                bench.note("subtitles|\(category)|\(wanted)|band=\(band.exists ? "\(band.frame)" : "none")")
            }
        }
    }
}

@MainActor
final class DrawTutorialBenchTests: TutorialBenchTestCase {
    override class var game: String { "tutorialdraw" }
    override class var table: String { "riverwood.table.draw" }
    override class var tutorial: String { "riverwood.tutorial.draw" }

    func testTheLessonFromTheOfferToTheExit() { playTheLessonFromTheOffer() }
}

@MainActor
final class BlackjackTutorialBenchTests: TutorialBenchTestCase {
    override class var game: String { "tutorialblackjack" }
    override class var table: String { "riverwood.table.blackjack" }
    override class var tutorial: String { "riverwood.tutorial.blackjack" }

    func testTheLessonFromTheOfferToTheExit() { playTheLessonFromTheOffer() }
}

/// The Skypool's tutorial: Omaha Pot Limit at the Marble table (D-158).
@MainActor
final class OmahaTutorialBenchTests: TutorialBenchTestCase {
    override class var game: String { "tutorialomaha" }
    override class var casino: String { "skypool" }
    override class var table: String { "skypool.table.marble" }
    override class var tutorial: String { "skypool.tutorial.omaha" }

    func testTheLessonFromTheOfferToTheExit() { playTheLessonFromTheOffer() }
}

/// The ClockTower's Seven-Card Stud (D-159).
@MainActor
final class StudTutorialBenchTests: TutorialBenchTestCase {
    override class var game: String { "tutorialstud" }
    override class var casino: String { "clocktower" }
    override class var table: String { "clocktower.table.stud" }
    override class var tutorial: String { "clocktower.tutorial.stud" }

    func testTheLessonFromTheOfferToTheExit() { playTheLessonFromTheOffer() }
}

/// The Machiavelli of the ClockTower, told by its keeper (D-160): one prepared game against
/// the Studente — a draw, six combinations composed in the box of Piazza, and going out.
@MainActor
final class MachiavelliTutorialBenchTests: TutorialBenchTestCase {
    override class var game: String { "tutorialmachiavelli" }
    override class var casino: String { "clocktower" }
    override class var table: String { "clocktower.table.machiavelli" }
    override class var tutorial: String { "clocktower.tutorial.machiavelli" }

    func testTheLessonFromTheOfferToTheExit() { playTheLessonFromTheOffer() }
}
