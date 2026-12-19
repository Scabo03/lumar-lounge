// TextSizeBenchTests.swift
// =====================================================================
// The tables at every text size (D-129): what a low-vision player sees.
//
// Nothing of this can be heard, so no listening test ever found it: at the larger text
// sizes the raise button left the screen, the player's own fiches wrapped digit by digit
// or were gone, and the cards were drawn over the buttons. Every element was still in the
// accessibility tree, and VoiceOver read it.
//
// So here the tables are LOOKED at. Each one is opened at several text sizes, taken to a
// real decision, photographed, and measured:
//
//  • every control, every number and every badge that counts is wholly INSIDE the screen;
//  • no two of them OVERLAP: nothing is drawn over anything;
//  • the player's fiches are on ONE line, not a column of digits;
//  • the player's cards are never SMALLER than at the ordinary text size: they are what
//    gives way when room runs out, and they may not pay for larger text around them.
//
// It says nothing about whether a text is comfortable to read. That takes a person.
//
// Then each is opened once more with the ceiling of D-129 lifted, for the accessibility audit
// to say which texts do not follow the player's size by themselves (see `BenchAudit`).
//
// VoiceOver stays off, and the pauses are collapsed (`-uiTesting`): nothing here is about
// rhythm. The photographs are kept with the result, named `dt·<table>·<size>·<screen>`.
//
// BENCH_SIZES: "all" for the five sizes of the report, or a comma-separated list of names.
// The default is the three that say the most: the one most people have, the largest of the
// ordinary ones, and the largest there is.

import XCTest

@MainActor
class TextSizeBenchCase: BenchTestCase {

    struct Size { let name: String; let category: String }

    static let sizes: [Size] = [
        Size(name: "default", category: "UICTContentSizeCategoryL"),
        Size(name: "largest-ordinary", category: "UICTContentSizeCategoryXXXL"),
        Size(name: "accessibility-1", category: "UICTContentSizeCategoryAccessibilityM"),
        Size(name: "accessibility-2", category: "UICTContentSizeCategoryAccessibilityL"),
        Size(name: "accessibility-3", category: "UICTContentSizeCategoryAccessibilityXL"),
        Size(name: "accessibility-5", category: "UICTContentSizeCategoryAccessibilityXXXL"),
    ]

    private var chosen: [Size] {
        switch ProcessInfo.processInfo.environment["BENCH_SIZES"] {
        case nil: return Self.sizes.filter { ["default", "largest-ordinary", "accessibility-5"].contains($0.name) }
        case "all": return Self.sizes
        case let names?: return Self.sizes.filter { names.split(separator: ",").contains(Substring($0.name)) }
        }
    }

    private(set) var size = TextSizeBenchCase.sizes[0]
    private(set) var tableName = ""
    /// How tall the player's cards were at the ordinary size, where this run looked at it.
    private var ordinaryCards: CGFloat?
    /// This launch is for the audit: nothing is photographed or measured.
    private var auditing = false

    /// Opens a table at each text size in turn and hands it over, ready to be looked at.
    func atEachSize(_ name: String, casino: String, table: String, _ look: () -> Void) {
        tableName = name
        ordinaryCards = nil
        func open(_ size: Size, _ arguments: [String] = []) {
            self.size = size
            start("looks", extraArguments: ["-uiTesting", "-UIPreferredContentSizeCategoryName", size.category] + arguments,
                  seed: 1_047_628_763, voiceOver: false)
            bench.open(casino: casino, table: table)
            look()
            bench.finish()
        }
        for size in chosen { open(size) }
        auditing = true
        open(Self.sizes[0], ["-benchTextCeiling", "off"])
        auditing = false
    }

    /// The table, or one of its boxes, is on screen as a player would see it: photographs it
    /// — or, in the launch that is for the audit, audits its text. `screen` is the name the
    /// sessions' own audit gives it.
    func photograph(_ screen: String) {
        guard !auditing else { bench.audit(screen, kinds: .dynamicType); return }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "dt·\(tableName)·\(size.name)·\(screen)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The check itself, on the elements that count. `optional` ones are measured only if
    /// the table has them at this moment.
    func expectAllInSight(_ identifiers: [String], optional: [String] = [], moment: String,
                          file: StaticString = #filePath, line: UInt = #line) {
        guard !auditing else { return }
        let at = "\(tableName), \(moment), \(size.name)"
        let window = bench.app.windows.firstMatch.frame
        var frames: [(id: String, frame: CGRect)] = []
        for id in identifiers + optional {
            let element = bench.element(id)
            guard element.exists else {
                if identifiers.contains(id) { XCTFail("\(at): «\(id)» is not there", file: file, line: line) }
                continue
            }
            frames.append((id, element.frame))
        }
        func text(_ r: CGRect) -> String { "(\(Int(r.minX)),\(Int(r.minY)) \(Int(r.width))×\(Int(r.height)))" }
        for (id, frame) in frames {
            if !window.insetBy(dx: -1, dy: -1).contains(frame) {
                XCTFail("\(at): «\(id)» \(text(frame)) is not wholly on the screen \(text(window))", file: file, line: line)
            }
            if id == "hero.cards" {
                if size.name == "default" { ordinaryCards = frame.height }
                else if let ordinary = ordinaryCards, frame.height < ordinary - 1 {
                    XCTFail("\(at): the player's cards are \(Int(frame.height)) points tall, and \(Int(ordinary)) at the ordinary size", file: file, line: line)
                }
            }
            if id == "hero.stack", frame.width < 2 * frame.height {
                XCTFail("\(at): the player's fiches are broken over several lines \(text(frame))", file: file, line: line)
            }
        }
        for (i, a) in frames.enumerated() {
            for b in frames[(i + 1)...] {
                let shared = a.frame.intersection(b.frame)
                if !shared.isNull, shared.width > 1.5, shared.height > 1.5 {
                    XCTFail("\(at): «\(a.id)» and «\(b.id)» overlap by \(Int(shared.width))×\(Int(shared.height))", file: file, line: line)
                }
            }
        }
        bench.note("looked at \(at): \(frames.count) elements")
    }
}

/// The four poker tables and their boxes.
@MainActor
final class PokerTextSizeBenchTests: TextSizeBenchCase {
    override class var game: String { "textsizepoker" }

    private func look(_ table: String, opponents: Int, pot: String, extra: [String] = [], raiseBox: Bool) {
        let call = bench.app.buttons["action.checkcall"]
        guard bench.wait(40, { call.exists && call.isEnabled }) else { XCTFail("no decision ever came"); return }
        photograph("\(table) table")
        expectAllInSight(["table.leave", pot, "action.checkcall", "action.fold", "action.raise", "hero.stack", "hero.cards"]
                         + (1...opponents).map { "opponent.\($0)" } + extra, moment: "table")
        guard raiseBox else { return }
        let raise = bench.app.buttons["action.raise"]
        guard raise.exists, raise.isHittable else { XCTFail("\(tableName) \(size.name): Raise cannot be pressed"); return }
        raise.tap()
        guard bench.wait(10, { self.bench.app.buttons["raise.confirm"].exists }) else { XCTFail("the raise box did not open"); return }
        photograph("\(table) raise box")
        expectAllInSight(["raise.minus", "raise.value", "raise.plus", "raise.allin", "raise.cancel", "raise.confirm"],
                         optional: ["raise.cap"], moment: "raise box")
    }

    func testTexas() {
        atEachSize("texas", casino: "riverwood", table: "riverwood.table.classic") {
            look("riverwood.table.classic", opponents: 3, pot: "table.pot", raiseBox: true)
        }
    }

    func testOmaha() {
        atEachSize("omaha", casino: "skypool", table: "skypool.table.marble") {
            look("skypool.table.marble", opponents: 3, pot: "omahatable.pot", raiseBox: true)
        }
    }

    func testStud() {
        atEachSize("stud", casino: "clocktower", table: "clocktower.table.stud") {
            look("clocktower.table.stud", opponents: 2, pot: "studtable.pot", extra: ["opponent.1.board", "opponent.2.board"], raiseBox: true)
        }
    }

    func testDraw() {
        atEachSize("draw", casino: "riverwood", table: "riverwood.table.draw") {
            look("riverwood.table.draw", opponents: 3, pot: "drawtable.pot", extra: ["action.bet"], raiseBox: false)
            let call = bench.app.buttons["action.checkcall"], confirm = bench.app.buttons["draw.confirm"]
            for _ in 0..<6 where !confirm.exists {
                if call.isEnabled, call.isHittable { call.tap() }
                _ = bench.wait(5) { confirm.exists || call.isEnabled }
            }
            guard confirm.exists else { XCTFail("\(tableName) \(size.name): the exchange box never opened"); return }
            photograph("draw exchange box")
            expectAllInSight(["draw.box.title", "draw.box.count", "draw.confirm"] + (0..<5).map { "draw.card.\($0)" },
                             moment: "exchange box")
        }
    }
}

/// The tables that are not poker.
@MainActor
final class TextSizeBenchTests: TextSizeBenchCase {
    override class var game: String { "textsize" }

    func testMachiavelli() {
        atEachSize("machiavelli", casino: "clocktower", table: "clocktower.table.machiavelli") {
            let piazza = bench.app.buttons["machiavelli.action.piazza"]
            guard bench.wait(60, { piazza.exists && self.bench.looksLit(piazza) }) else { XCTFail("the turn never came"); return }
            photograph("machiavelli table")
            let cards = bench.identifiers(startingWith: "machiavelli.hand.card.")
            expectAllInSight(["table.leave", "machiavelli.hand.header", "machiavelli.action.piazza", "machiavelli.action.pass",
                              "machiavelli.action.draw", "opponent.1"] + cards.prefix(6), moment: "table")
            guard piazza.isHittable else { return }
            piazza.tap()
            guard bench.wait(10, { self.bench.app.buttons["machiavelli.box.close"].exists }) else { XCTFail("the box did not open"); return }
            photograph("machiavelli box")
            expectAllInSight(["machiavelli.box.close", "machiavelli.box.state"], moment: "box")
        }
    }

    func testBlackjack() {
        atEachSize("blackjack", casino: "riverwood", table: "riverwood.table.blackjack") {
            let confirm = bench.app.buttons["bet.confirm"], hit = bench.app.buttons["action.hit"]
            guard bench.wait(40, { confirm.exists }) else { XCTFail("the wager box never opened"); return }
            photograph("blackjack wager box")
            expectAllInSight(["bet.value", "bet.minus", "bet.plus", "bet.max", "bet.confirm"], moment: "wager box")
            for _ in 0..<6 where !hit.isEnabled {           // a natural ends the round at once: bet again
                if confirm.exists, confirm.isHittable { confirm.tap() }
                _ = bench.wait(8) { hit.isEnabled }
            }
            guard hit.isEnabled else { XCTFail("no decision ever came"); return }
            photograph("blackjack table")
            expectAllInSight(["table.leave", "blackjack.dealer", "blackjack.hand", "blackjack.hand.cards", "blackjack.stakes",
                              "action.hit", "action.stand", "action.double", "action.split", "action.surrender"], moment: "table")
        }
    }

    func testRoulette() {
        atEachSize("roulette", casino: "riverwood", table: "riverwood.table.roulette") {
            let red = bench.app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier BEGINSWITH 'roulette.cell.red.'")).firstMatch
            let spin = bench.app.buttons["roulette.confirm"]
            guard bench.wait(40, { red.exists && red.isHittable }) else { XCTFail("the red cell is not reachable"); return }
            for _ in 0..<5 where !spin.isEnabled { red.tap(); _ = bench.wait(3) { spin.isEnabled } }
            photograph("roulette table")
            expectAllInSight(["roulette.leave", "roulette.felt", "roulette.register.total", "roulette.confirm"], moment: "table")
        }
    }
}
