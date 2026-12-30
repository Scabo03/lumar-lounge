// RulesBenchTests.swift
// =====================================================================
// The Rules section on the bench (D-152): what only VoiceOver, and only the eye, can say.
//
//  • WITH VOICEOVER — every screen of the section lands the cursor when it appears
//    (D-057): the tiles on their title, a page on its own, and — coming back from a page —
//    the tiles on THAT PAGE'S TILE. Every screen passes the accessibility audit.
//  • A PAGE IS WALKED the way a blind player reads it, swipe after swipe: VoiceOver must
//    reach the title, every heading and every item, in the order they are written, and
//    NOTHING ELSE — the page of the poker hands draws seventy cards, and not one of them
//    may be an element. The headings must be read as headings: that is what the rotor
//    moves by, and a UI test cannot turn the rotor.
//  • LOOKED AT — at the largest text size and in the dark appearance: nothing leaves the
//    screen sideways, nothing is drawn over anything, and the audit judges the text.
//
// The pages are not known here: the test reads the app's own tree. A page added tomorrow
// is covered as soon as it is in `pages`.

import XCTest

@MainActor
final class RulesBenchTests: BenchTestCase {

    override class var game: String { "rules" }

    private static let pages = ["hands", "texas", "omaha", "draw", "stud", "blackjack", "roulette", "machiavelli"]

    /// Home → the tiles, pressing as the listener would.
    private func openTheTiles() -> XCUIElement? {
        let home = bench.element("home.title")
        guard bench.wait(30, { home.exists }) else { XCTFail("Home never appeared"); return nil }
        let entry = bench.app.buttons["home.rules"]
        guard bench.wait(10, { entry.exists }) else { XCTFail("Home has no Rules tile"); return nil }
        bench.press(entry, "the Rules tile on Home")
        let title = bench.element("rules.title")
        guard bench.wait(15, { title.exists }) else { XCTFail("the Rules tiles never appeared"); return nil }
        return title
    }

    /// The tiles → one page. Returns its title.
    private func open(_ page: String) -> XCUIElement? {
        let tile = bench.app.buttons["rules.tile.\(page)"]
        guard bench.wait(10, { tile.exists }) else { XCTFail("no tile for \(page)"); return nil }
        bench.press(tile, "the \(page) tile")
        let heading = bench.element("rules.page.\(page).title")
        guard bench.wait(15, { heading.exists }) else { XCTFail("the \(page) page never appeared"); return nil }
        return heading
    }

    // MARK: - Focus and audit, with VoiceOver

    func testEveryRulesScreenLandsFocusAndPassesTheAudit() {
        start("pages")
        guard let title = openTheTiles() else { return }
        bench.expectFocus(on: title, "the Rules title on entering from Home")
        bench.expectUniqueIdentifiers("rules tiles")
        bench.audit("rules tiles")

        for page in Self.pages {
            guard let heading = open(page) else { continue }
            bench.expectFocus(on: heading, "the \(page) page title on opening it")
            bench.expectUniqueIdentifiers("rules page \(page)")
            bench.audit("rules page \(page)")

            bench.press(bench.app.buttons["chrome.back"], "back to the tiles")
            guard bench.wait(15, { title.exists }) else { XCTFail("Back did not return to the tiles from \(page)"); return }
            // Not the title again: whoever reads the pages in a row is one swipe from the next.
            bench.expectFocus(on: bench.app.buttons["rules.tile.\(page)"], "the \(page) tile on coming back from its page")
        }

        bench.press(bench.app.buttons["chrome.back"], "back to Home")
        let home = bench.element("home.title")
        guard bench.wait(15, { home.exists }) else { XCTFail("Back did not return Home from the tiles"); return }
        bench.expectFocus(on: home, "the Home title on coming back from the Rules")
    }

    // MARK: - A page, swipe after swipe

    /// The page of the poker hands is the one with the most to get wrong: ten steps of a
    /// ranking that could have been a table, and a dozen rows of cards.
    func testAPageIsReadHeadingByHeadingAndItemByItem() {
        start("walk")
        guard openTheTiles() != nil, open("hands") != nil else { return }
        guard bench.voiceOverOn else { bench.note("VoiceOver cannot run here: the walk is skipped"); return }

        // What the page is made of, as the app itself declares it, in the order it is written.
        let ours = bench.app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'rules.'"))
            .allElementsBoundByIndex.map { (id: $0.identifier, label: $0.label) }
        XCTAssertGreaterThan(ours.count, 30, "the page of the hands has its ranking, its examples and its headings")

        let reached = bench.voiceOverReach(limit: ours.count + 25)
        // Every one of them, in order.
        var next = 0
        var headings: [String] = []
        for heard in reached where next < ours.count && Bench.says(heard, ours[next].label) {
            // A heading is read with its trait after its name: more than the name alone.
            if ours[next].id.hasSuffix(".title") {
                let name = Bench.normalise(ours[next].label), said = Bench.normalise(heard)
                if said.hasPrefix(name) { headings.append(String(said.dropFirst(name.count)).trimmingCharacters(in: .whitespaces)) }
            }
            next += 1
        }
        XCTAssertEqual(next, ours.count,
                       "VoiceOver did not reach «\(next < ours.count ? ours[next].id : "")» after \(next) of \(ours.count) elements; it read: \(reached.suffix(6))")
        // Read as headings: each with the same word after its name, and that word is not nothing.
        let traits = Set(headings)
        XCTAssertEqual(headings.count, ours.filter { $0.id.hasSuffix(".title") }.count, "a heading was not read with its name first")
        XCTAssertTrue(traits.count == 1 && traits.first?.isEmpty == false,
                      "the title and the section headings are not all announced as headings: \(traits)")
        // And nothing else of the page: the frame around it (back, two badges, settings) and no more.
        // A card read on its own, or a row of them, would show up here as dozens of extra stops.
        XCTAssertLessThanOrEqual(reached.count, ours.count + 6,
                                 "VoiceOver stops on \(reached.count) elements, the page declares \(ours.count): something inside an item is read by itself")
        bench.note("walked the hands page: \(reached.count) stops for \(ours.count) declared elements; headings read with «\(traits.first ?? "")»")
    }

    // MARK: - Looked at

    /// Every screen of the section at the largest text size there is, then once more in the
    /// dark appearance at the ordinary size. The simulators are in the light one by default,
    /// which is where a text without a colour of its own goes black on black (D-123).
    func testTheRulesScreensHoldAtTheLargestTextAndInBothAppearances() {
        let before = XCUIDevice.shared.appearance
        defer { XCUIDevice.shared.appearance = before }

        look("largest-text", arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        bench.finish()
        XCUIDevice.shared.appearance = .dark
        look("dark", arguments: [])
    }

    private func look(_ name: String, arguments: [String]) {
        start("looks", extraArguments: arguments, voiceOver: false)
        guard openTheTiles() != nil else { return }
        measure("rules tiles", name)
        for page in Self.pages {
            guard open(page) != nil else { continue }
            measure("rules page \(page)", name)
            bench.app.buttons["chrome.back"].tap()
            XCTAssertTrue(bench.wait(15) { self.bench.element("rules.title").exists }, "\(name): Back did not return from \(page)")
        }
    }

    /// Photographs the screen, measures what is on it, and has the audit judge it.
    private func measure(_ screen: String, _ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "rules·\(name)·\(screen.replacingOccurrences(of: " ", with: "-"))"
        shot.lifetime = .keepAlways
        add(shot)

        let window = bench.app.windows.firstMatch.frame
        let ours = bench.app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'rules.'"))
            .allElementsBoundByIndex.map { (id: $0.identifier, frame: $0.frame) }
        XCTAssertFalse(ours.isEmpty, "\(screen) \(name): nothing of the Rules is on screen")
        func text(_ r: CGRect) -> String { "(\(Int(r.minX)),\(Int(r.minY)) \(Int(r.width))×\(Int(r.height)))" }
        for element in ours {
            // The screen scrolls, so an element may be below it; it may never be beside it.
            if element.frame.minX < window.minX - 1 || element.frame.maxX > window.maxX + 1 {
                XCTFail("\(screen) \(name): «\(element.id)» \(text(element.frame)) leaves the screen sideways")
            }
            if element.frame.width < 20 || element.frame.height < 10 {
                XCTFail("\(screen) \(name): «\(element.id)» \(text(element.frame)) is squeezed to nothing")
            }
        }
        for (i, a) in ours.enumerated() {
            for b in ours[(i + 1)...] {
                let shared = a.frame.intersection(b.frame)
                if !shared.isNull, shared.width > 1.5, shared.height > 1.5 {
                    XCTFail("\(screen) \(name): «\(a.id)» and «\(b.id)» overlap by \(Int(shared.width))×\(Int(shared.height))")
                }
            }
        }
        bench.note("looked at \(screen), \(name): \(ours.count) elements")
        bench.audit("\(screen) \(name)")

        // The examples are further down than the first screenful: each is brought to the top of
        // the screen and photographed, for a person to look at. The photographs assert nothing:
        // one that cannot be taken is noted, and the test goes on.
        for id in ours.map(\.id) where Self.examples.contains(id) {
            let example = bench.element(id)
            guard bringToTheTop(example, of: window) else {
                bench.note("\(screen) \(name): «\(id)» could not be brought into sight for its photograph"); continue
            }
            let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            picture.name = "rules·\(name)·example·\(id)"
            picture.lifetime = .keepAlways
            add(picture)
        }
    }

    /// Scrolls until `element` starts just under the frame at the top of the screen. A drag
    /// that is held at its end, so that the page stops where the finger does: a swipe would
    /// throw it past the place.
    private func bringToTheTop(_ element: XCUIElement, of window: CGRect) -> Bool {
        let top = window.minY + 150, grip = bench.app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        var before = CGFloat.greatestFiniteMagnitude
        for _ in 0..<80 {
            let ahead = element.frame.minY - top
            // There, or the page has ended and it is as high as it gets.
            guard ahead > 24, abs(ahead - before) > 2 else { return element.frame.intersects(window) }
            before = ahead
            let step = min(ahead, window.height * 0.45)
            grip.press(forDuration: 0.05, thenDragTo: grip.withOffset(CGVector(dx: 0, dy: -step)),
                       withVelocity: .fast, thenHoldForDuration: 0.15)
        }
        return false
    }

    /// The items with cards or numbers worth a look: one of each kind.
    private static let examples: Set<String> = [
        "rules.hands.rank.9", "rules.hands.rank.2", "rules.hands.kicker.example", "rules.hands.split.example",
        "rules.omaha.two.example", "rules.machiavelli.melds.3", "rules.roulette.bet.straight", "rules.potlimit.3",
    ]
}
