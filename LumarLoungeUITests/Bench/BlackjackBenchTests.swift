// BlackjackBenchTests.swift
// =====================================================================
// Blackjack on the bench (D-114). The fastest game of the house and the one
// whose rhythm was hunted longest on the phone (D-096…D-100, D-108…D-110), so
// its checks are the sharpest:
//
//  • every round reaches a decision and then the next wager — it never stops;
//  • the wager box lands focus on its value, and each deal lands focus on the
//    hand's TOTAL (the D-110 anchor), every round, not just the first;
//  • a finger bounce on Hit draws ONE card;
//  • the hand's total is the SAME element before and after the deal.
//
// The trace this leaves is judged host-side for the rest: no HIGH line lost, the
// box never opening over the round's own explanation, focus re-landed per deal.

import XCTest

@MainActor
final class BlackjackBenchTests: BenchTestCase {

    override class var game: String { "blackjack" }

    private var rounds: Int {
        ProcessInfo.processInfo.environment["BENCH_ROUNDS"].flatMap(Int.init) ?? 4
    }

    /// How many cards a hand's cards element reports ("Carte: asso, sei.").
    private func cardCount(_ label: String) -> Int {
        guard let colon = label.firstIndex(of: ":") else { return 0 }
        return label[label.index(after: colon)...].split(separator: ",").count
    }

    /// Waits for the wager box, confirms the wager, and returns once the hand is dealt.
    private func wager(round: Int, expectFocus: Bool = true) -> Bool {
        let confirm = bench.app.buttons["bet.confirm"]
        guard bench.waitUsable(confirm, 60) else {
            XCTFail("round \(round): the wager box never opened — the game stopped advancing")
            return false
        }
        if expectFocus { bench.expectFocus(on: bench.element("bet.value"), "the wager value (round \(round))") }
        bench.press(confirm, "confirm wager (round \(round))")
        guard bench.wait(15, { !confirm.exists }) else {
            XCTFail("round \(round): the wager box did not close after confirming")
            return false
        }
        return true
    }

    /// The hand's total element, whichever name the split state gives it.
    private var total: XCUIElement {
        let single = bench.element("blackjack.hand")
        return single.exists ? single : bench.element("blackjack.hand.0")
    }

    private func decisionIsOffered() -> Bool {
        let stand = bench.app.buttons["action.stand"]
        return stand.exists && stand.isEnabled
    }

    private func roundIsOver() -> Bool { bench.app.buttons["bet.confirm"].exists }

    func testSessionAdvancesAndSpeaks() {
        start("session")
        bench.open(casino: "riverwood", table: "riverwood.table.blackjack")

        // The total is a STABLE anchor: it exists before any card is dealt.
        XCTAssertTrue(bench.wait(30) { self.bench.element("blackjack.hand").exists },
                      "the hand's total element must exist before the first deal (D-110)")

        var audited = false
        for round in 1...rounds {
            guard wager(round: round) else { return }

            // D-110: each deal lands VoiceOver on the hand's total. Every round.
            bench.expectFocus(on: total, "the hand's total after the deal (round \(round))", within: 10)

            // Play the hand out. A natural, or a dealer blackjack, ends it at once.
            var moves = 0
            while moves < 12 {
                guard bench.wait(45, { self.decisionIsOffered() || self.roundIsOver() }) else {
                    XCTFail("round \(round): neither a decision nor the next wager arrived in 45 s — the game stopped")
                    return
                }
                if roundIsOver() { break }

                if !audited {
                    audited = true
                    bench.expectUniqueIdentifiers("blackjack table")
                    bench.audit("blackjack table")
                }

                let hit = bench.app.buttons["action.hit"]
                let stand = bench.app.buttons["action.stand"]
                let double = bench.app.buttons["action.double"]
                let split = bench.app.buttons["action.split"]
                // A different move each round, so the session exercises all of them
                // whenever the cards allow: split whenever offered, a double in the
                // second round, a hit before standing in the others.
                if split.exists, split.isEnabled, moves == 0 {
                    bench.press(split, "split")
                } else if round == 2, moves == 0, double.exists, double.isEnabled {
                    bench.press(double, "double")
                } else if round % 2 == 1, moves == 0, hit.isEnabled {
                    bench.press(hit, "hit")
                } else {
                    bench.press(stand, "stand")
                }
                moves += 1
                // A human does not press again within a bounce of their own press.
                bench.listenFor(0.6)
            }
        }

        // The session is still alive after the last round: the next wager is offered.
        XCTAssertTrue(bench.waitUsable(bench.app.buttons["bet.confirm"], 60),
                      "after \(rounds) rounds the next wager was never offered")
        bench.expectUniqueIdentifiers("blackjack wager box")
        bench.audit("blackjack wager box")
        bench.expectNothingReachable(behind: "blackjack wager box", outside: [
            "settings.button", "debug.freeplay.badge", "debug.diagnostics.badge", "table.leave",
            "blackjack.hand", "blackjack.stakes", "action.hit", "action.stand"], ownPrefix: "bet.")
        // Stand up in the middle of a round — and at a moment the app is WAITING for
        // the player, their own decision. Pressing "leave" while the game is moving
        // by itself races whatever the game opens next (a natural ends the round at
        // once and the wager box comes back over the table).
        for attempt in 1...3 {
            bench.press(bench.app.buttons["bet.confirm"], "confirm wager (to leave mid-round, deal \(attempt))")
            guard bench.wait(10, { !self.roundIsOver() }) else {
                XCTFail("the wager box did not close after confirming the last wager"); return
            }
            guard bench.wait(45, { self.decisionIsOffered() || self.roundIsOver() }) else {
                XCTFail("after the last wager neither a decision nor the next wager arrived in 45 s — the game stopped")
                return
            }
            if decisionIsOffered() { break }
            bench.note("the round ended at the deal: wagering again to leave mid-round")
        }
        bench.leaveTable(to: "riverwood")
    }

    /// The wager confirmed a third of a second after its box opens, over and over (D-122).
    ///
    /// The box's own landing is still on its way when the box closes and the deal asks for
    /// another, on the hand's total. If that second one is late, the total is read over the
    /// dealer's line. The line now waits for the landing that really arrives, so whatever
    /// the delay the order is: your total, then the dealer.
    ///
    /// The app confirms by itself (`-benchConfirmWagerAfter`), because a gesture of this
    /// test cannot be that quick: with VoiceOver on XCUITest waits for the app before each
    /// one, and the first version of this test pressed five and a half seconds late — it
    /// passed without ever meeting the race. The trace is the judge: no line cut by the
    /// app's landing, and confirmations that really were quick, or the run is vacuous.
    ///
    /// One thing this finger does not do is bring the cursor with it. After a round the
    /// dealer wins at once the cursor is still on the hand's total, so the next landing has
    /// nowhere to go and the total is not read. A player cannot get there: to press Confirm
    /// with VoiceOver the cursor has to be on it.
    func testAWagerConfirmedAtOnceNeverCutsTheDealer() {
        start("quickWager", extraArguments: ["-benchConfirmWagerAfter", "0.3"])
        bench.open(casino: "riverwood", table: "riverwood.table.blackjack")
        var decisions = 0
        for round in 1...8 where decisions < 4 {
            // A natural ends the round with no decision: the next box confirms itself too.
            guard bench.wait(45, { self.decisionIsOffered() }) else {
                XCTFail("round \(round): no decision in 45 s — the game stopped"); return
            }
            decisions += 1
            bench.note("decision \(decisions) after a wager confirmed at once")
            if decisions < 4 { bench.press(bench.app.buttons["action.stand"], "stand") }
        }
        bench.leaveTable(to: "riverwood")
    }

    /// A finger bounce on Hit draws ONE card (D-106).
    func testDoublePressNeverActsTwice() {
        start("doublePress")
        bench.open(casino: "riverwood", table: "riverwood.table.blackjack")

        var bounced = false
        for round in 1...6 where !bounced {
            guard wager(round: round, expectFocus: ProcessInfo.processInfo.environment["BENCH_WAGER_FOCUS"] == "1") else { return }
            guard bench.wait(45, { self.decisionIsOffered() || self.roundIsOver() }) else {
                XCTFail("round \(round): no decision and no next wager in 45 s"); return
            }
            if roundIsOver() { continue }     // a natural: nothing to press on

            let cards = bench.element("blackjack.hand.cards")
            guard bench.wait(10, { cards.exists }) else { XCTFail("the hand's cards are not on screen"); return }
            let before = cardCount(cards.label)
            XCTAssertEqual(before, 2, "a freshly dealt hand has two cards (read: «\(cards.label)»)")

            bench.pressTwiceQuickly(bench.app.buttons["action.hit"], "hit")
            bounced = true

            // Let everything the presses could have caused arrive, then count.
            _ = bench.wait(20) { self.decisionIsOffered() || self.roundIsOver() }
            bench.listenFor(1.5)
            let after = bench.element("blackjack.hand.cards")
            if after.exists {
                XCTAssertEqual(cardCount(after.label), before + 1,
                               "two presses in a bounce drew \(cardCount(after.label) - before) cards, not one (read: «\(after.label)»)")
            }
            // If the single card busted the hand the cards are still shown; if the
            // round is over the trace's accepted/refused count is the witness.
        }
        XCTAssertTrue(bounced, "six rounds went by without a single decision to press on")
        bench.listenFor(2)
    }
}
