// RouletteBenchTests.swift
// =====================================================================
// Roulette on the bench (D-114). No cards, no opponents: a slip to compose, a
// wheel to wait for, a result to hear (D-101…D-105). The checks:
//
//  • every spin resolves and the next one can be staked — the wheel never hangs;
//  • the betting surface is a FIXED set of cells: placing a bet changes a value,
//    never the tree (D-103);
//  • the placed bet shows up in the register band;
//  • placing it leaves the cursor on the cell: the player adds fiches or goes on
//    exploring from there (D-127);
//  • focus goes to the felt on entry and, after Confirm, WHILE THE WHEEL TURNS — so the
//    cursor is never left on a button that has gone dead, and nothing is left to move
//    at the instant of the result (D-122);
//  • the result is heard whole: the next bet is placed after it, as a player would;
//  • a finger bounce on Confirm spins the wheel once.

import XCTest

@MainActor
final class RouletteBenchTests: BenchTestCase {

    override class var game: String { "roulette" }

    private var spins: Int {
        ProcessInfo.processInfo.environment["BENCH_SPINS"].flatMap(Int.init) ?? 3
    }

    private var felt: XCUIElement { bench.element("roulette.felt") }
    private var confirm: XCUIElement { bench.app.buttons["roulette.confirm"] }
    /// The red outside bet. Its identifier carries the eighteen numbers it covers.
    private var red: XCUIElement {
        bench.app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'roulette.cell.red.'")).firstMatch
    }

    /// Stakes the minimum on red and waits until the slip can be confirmed. The
    /// first press of a round only lands once the table is taking bets, so it is
    /// retried — at human pace — until Confirm lights up.
    private func stakeOnRed(spin: Int) -> Bool {
        guard bench.wait(60, { self.red.exists && self.red.isHittable }) else {
            XCTFail("spin \(spin): the red cell is not reachable"); return false
        }
        let deadline = Date().addingTimeInterval(90)
        while Date() < deadline {
            bench.press(red, "red (spin \(spin))")
            if bench.wait(4, { self.confirm.exists && self.confirm.isEnabled }) { return true }
        }
        XCTFail("spin \(spin): Confirm never became available — the table stopped taking bets")
        return false
    }

    /// D-127: a bet has just been placed on red. The cursor is still there: the app has not
    /// taken it to the total — which is never read — and the next swipe goes to the cell
    /// that follows red, the first in the order of reading.
    private func cursorStaysOnTheCell(since mark: TimeInterval) {
        guard bench.voiceOverOn else { return }
        bench.listenFor(2.5)                 // a landing takes 0.3 + 0.8 s to arrive
        let total = bench.element("roulette.register.total").label
        let black = bench.app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'roulette.cell.black.'")).firstMatch.label
        XCTAssertFalse(total.isEmpty || black.isEmpty, "the total or the black cell was not found: nothing was checked")
        let heard = bench.heard(since: mark)
        XCTAssertFalse(heard.contains { Bench.says($0, total) },
                       "placing a bet moved the cursor to the total: heard \(heard)")
        guard let next = bench.voiceOverNext() else { XCTFail("VoiceOver did not move on from the red cell"); return }
        XCTAssertTrue(Bench.says(next, black), "after the bet the cursor was not on red: the next swipe read «\(next)», expected «\(black)»")
        bench.note("after the bet VoiceOver said \(heard); the next swipe read «\(next)»")
    }

    /// Waits for the spin to resolve: the felt leaves its "spinning" reading.
    private func awaitResult(spin: Int) -> Bool {
        let spinning = felt.label
        guard bench.wait(60, { self.felt.label != spinning }) else {
            XCTFail("spin \(spin): the wheel never produced a result"); return false
        }
        bench.note("spin \(spin) result: \(felt.label)")
        return true
    }

    /// Waits until the table takes bets again, which it does once the result has been said:
    /// the felt reads as it did on sitting down. A player hears how the spin ended before
    /// touching the next bet — and a test that touched it sooner would cut the very line it
    /// is here to check.
    private func awaitBetting(_ opening: String, after spin: Int) -> Bool {
        guard bench.wait(30, { self.felt.label == opening }) else {
            XCTFail("spin \(spin): after the result the table never took bets again"); return false
        }
        return true
    }

    func testSessionAdvancesAndSpeaks() {
        start("session")
        bench.open(casino: "riverwood", table: "riverwood.table.roulette")
        guard bench.wait(30, { self.felt.exists }) else { XCTFail("the roulette table never appeared"); return }
        bench.expectFocus(on: felt, "the felt on entering the table", within: 10)
        let opening = felt.label

        for spin in 1...spins {
            let cellsBefore = spin == 1 ? bench.identifiers(startingWith: "roulette.cell.") : []
            let mark = bench.now
            guard stakeOnRed(spin: spin) else { return }

            if spin == 1 {
                cursorStaysOnTheCell(since: mark)
                XCTAssertFalse(cellsBefore.isEmpty, "the betting surface has no cells")
                XCTAssertEqual(bench.identifiers(startingWith: "roulette.cell."), cellsBefore,
                               "placing a bet restructured the betting surface's accessibility subtree")
                XCTAssertTrue(bench.app.descendants(matching: .any)
                    .matching(NSPredicate(format: "identifier BEGINSWITH 'roulette.symbol.red.'")).firstMatch.exists,
                    "the bet placed on the table is missing from the register band")
                bench.expectUniqueIdentifiers("roulette table")
                bench.audit("roulette table")
            }

            bench.press(confirm, "confirm the slip (spin \(spin))")
            XCTAssertTrue(bench.wait(10) { !self.confirm.isEnabled }, "spin \(spin): Confirm stayed live after confirming")
            // Well before the wheel stops (it turns for six seconds): the cursor must be home
            // while it turns, not be moved there by the result.
            bench.expectFocus(on: felt, "the felt while the wheel turns (spin \(spin))", within: 3)
            guard awaitResult(spin: spin), awaitBetting(opening, after: spin) else { return }
        }

        // Still alive: a fourth slip can be composed.
        guard stakeOnRed(spin: spins + 1) else { return }
        bench.leaveTable(to: "riverwood", button: "roulette.leave")
    }

    /// A finger bounce on Confirm spins once (D-106).
    func testDoublePressNeverActsTwice() {
        start("doublePress")
        bench.open(casino: "riverwood", table: "riverwood.table.roulette")
        guard bench.wait(30, { self.felt.exists }) else { XCTFail("the roulette table never appeared"); return }
        let opening = felt.label
        guard stakeOnRed(spin: 1) else { return }
        bench.pressTwiceQuickly(confirm, "confirm")
        guard awaitResult(spin: 1), awaitBetting(opening, after: 1) else { return }
        // The table goes on: the next slip can be composed.
        _ = stakeOnRed(spin: 2)
        bench.listenFor(1)
    }
}
