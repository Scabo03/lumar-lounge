// ReadingOrderBenchTests.swift
// =====================================================================
// What VoiceOver finds on each table, and in what order (D-129).
//
// A table can be laid out again for the eye — fiches above the cards, a row of badges that
// wraps at a larger text size — and a blind player must not notice. The order of reading is
// part of how they play: they know how many swipes away the pot is. So it is walked here the
// way they walk it, from the first element to the last, at a moment when the game waits for
// them, and held to the list below.
//
// The lists were recorded on the tables as they were BEFORE the text sizes were repaired.
// Each table is walked twice: at the ordinary text size and at the largest there is.
//
// Where VoiceOver cannot run (before iOS 27) there is nothing to walk, and nothing is checked.

import XCTest

@MainActor
final class ReadingOrderBenchTests: BenchTestCase {
    override class var game: String { "readingorder" }

    /// Opens a table, waits for `ready`, and walks it.
    private func walk(_ name: String, casino: String, table: String, limit: Int = 40, expected: String,
                      ready: () -> Bool) {
        for category in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            start("walk", extraArguments: ["-UIPreferredContentSizeCategoryName", category], seed: 1_047_628_763)
            defer { bench.finish() }
            guard bench.voiceOverOn else { return }
            bench.open(casino: casino, table: table)
            guard bench.wait(120, ready) else { XCTFail("\(name): the table never waited for the player"); return }
            bench.listenFor(3)          // whatever is being said ends
            let named = bench.app.descendants(matching: .any).matching(NSPredicate(format: "identifier != '' AND label != ''"))
                .allElementsBoundByIndex.map { (id: $0.identifier, label: $0.label) }
            let heard = bench.voiceOverReach(limit: limit)
            var order: [String] = []
            for utterance in heard {
                var id = named.filter { Bench.says(utterance, $0.label) }.max { $0.label.count < $1.label.count }?.id ?? "«\(utterance)»"
                if id.hasPrefix("debug.") { continue }                                       // gone with their flags
                if id.hasPrefix("machiavelli.hand.card.") { id = "machiavelli.hand.card" }    // as many as are dealt
                if id.hasPrefix("roulette.cell.") { id = id.split(separator: ".").prefix(3).joined(separator: ".") }
                if id != order.last { order.append(id) }
            }
            bench.note("reading-order|\(name)|\(category)|\(order.joined(separator: " > "))")
            let due = expected.components(separatedBy: " > ")
            if limit < 40 { order = Array(order.prefix(due.count)) }      // a stretch of a longer table
            XCTAssertEqual(order, due, "\(name) at \(category): VoiceOver does not read the table in its order")
        }
    }

    private func decision() -> Bool {
        let call = bench.app.buttons["action.checkcall"]
        return call.exists && call.isEnabled
    }

    func testTexas() {
        walk("texas", casino: "riverwood", table: "riverwood.table.classic", expected: """
            settings.button > table.leave > opponent.1 > opponent.2 > opponent.3 > table.button > table.board > table.pot > \
            table.container > action.checkcall > action.fold > action.raise > hero.cards > hero.stack
            """, ready: decision)
    }
    func testOmaha() {
        walk("omaha", casino: "skypool", table: "skypool.table.marble", expected: """
            settings.button > table.leave > opponent.1 > opponent.2 > opponent.3 > «Pot Limit» > omahatable.button > \
            omahatable.board > omahatable.pot > omahatable.container > action.checkcall > action.fold > action.raise > \
            hero.cards > hero.stack
            """, ready: decision)
    }
    func testStud() {
        walk("stud", casino: "clocktower", table: "clocktower.table.stud", expected: """
            hero.cards > hero.board > settings.button > table.leave > opponent.1.board > opponent.1 > opponent.2.board > \
            opponent.2 > «POT LIMIT» > studtable.street > studtable.pot > studtable.stakes > studtable.container > \
            action.checkcall > action.fold > action.raise > «Tu» > hero.stack
            """, ready: decision)
    }
    func testDraw() {
        walk("draw", casino: "riverwood", table: "riverwood.table.draw", expected: """
            settings.button > table.leave > opponent.1 > opponent.2 > opponent.3 > drawtable.phase > drawtable.button > \
            drawtable.pot > drawtable.container > action.checkcall > action.fold > action.bet > action.raise > «Tu» > \
            hero.cards > hero.stack
            """, ready: decision)
    }
    func testMachiavelli() {
        walk("machiavelli", casino: "clocktower", table: "clocktower.table.machiavelli", expected: """
            settings.button > table.leave > opponent.1 > machiavelli.table.empty > machiavelli.action.piazza > \
            machiavelli.action.pass > machiavelli.action.draw > machiavelli.hand.header > machiavelli.hand.card
            """) {
            let piazza = bench.app.buttons["machiavelli.action.piazza"]
            return piazza.exists && bench.looksLit(piazza)
        }
    }
    func testBlackjack() {
        walk("blackjack", casino: "riverwood", table: "riverwood.table.blackjack", expected: """
            blackjack.dealer > blackjack.hand > action.hit > action.stand > action.double > action.split > \
            action.surrender > blackjack.hand.cards > blackjack.stakes > table.leave > settings.button
            """) {
            let confirm = bench.app.buttons["bet.confirm"], hit = bench.app.buttons["action.hit"]
            if confirm.exists, confirm.isHittable { bench.press(confirm, "confirm the wager") }
            return hit.exists && hit.isEnabled
        }
    }
    func testRoulette() {
        // The felt has a hundred and fifty cells: the first stretch, most frequent bets first,
        // says it all. It is shorter than the walk, so it is held to its beginning.
        walk("roulette", casino: "riverwood", table: "riverwood.table.roulette", limit: 22, expected: """
            roulette.felt > roulette.register.total > roulette.register.empty > roulette.confirm > roulette.leave > \
            settings.button > roulette.cell.red > roulette.cell.black > roulette.cell.even > roulette.cell.odd > \
            «Le metà Intestazione» > roulette.cell.low > roulette.cell.high
            """) {
            bench.element("roulette.felt").exists
        }
    }
}
