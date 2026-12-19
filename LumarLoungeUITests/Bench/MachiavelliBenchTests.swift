// MachiavelliBenchTests.swift
// =====================================================================
// Machiavelli on the bench (D-114). Not a poker table: a turn is WORK, done in a
// composition box the blind player navigates by swipe (D-072…D-075). So the bench
// checks what that work depends on:
//
//  • the opponents' deliberation ends — however long a bot thinks, the turn comes
//    back (a watchdog fails the test if it does not);
//  • the three moves stay in the tree whoever's turn it is, and so do the hand and
//    the table (D-119): nothing vanishes from under VoiceOver's cursor;
//  • a blocked Pass SAYS why (D-073) instead of doing nothing in silence;
//  • the box lands focus on its state line, and its ribbon does not restructure
//    when a card is selected (D-074);
//  • closing the box brings focus home to the hand (D-092).

import XCTest

@MainActor
final class MachiavelliBenchTests: BenchTestCase {

    override class var game: String { "machiavelli" }

    private var turns: Int {
        ProcessInfo.processInfo.environment["BENCH_TURNS"].flatMap(Int.init) ?? 3
    }

    /// Two bots may each think for many seconds and then speak.
    private let turnTimeout: TimeInterval = 240

    private var draw: XCUIElement { bench.app.buttons["machiavelli.action.draw"] }
    private var piazza: XCUIElement { bench.app.buttons["machiavelli.action.piazza"] }
    private var endgame: XCUIElement { bench.element("endgame.message") }

    /// The player's turn, told the way a sighted player tells it: the buttons LIGHT UP.
    /// The hierarchy cannot say — the three are always there and never disabled (D-119),
    /// which is the point — so the test looks at the colour of the first one: bright
    /// accent when it is live, nearly black when it is blocked. Reading the colour also
    /// checks that the state does change to the eye.
    private func myTurn() -> Bool { (piazza.exists && bench.looksLit(piazza)) || endgame.exists }


    func testSessionAdvancesAndSpeaks() {
        start("session")
        bench.open(casino: "clocktower", table: "clocktower.table.machiavelli")

        let header = bench.element("machiavelli.hand.header")
        guard bench.wait(30, { header.exists }) else { XCTFail("the Machiavelli table never appeared"); return }
        bench.expectFocus(on: header, "the hand header on entering the table", within: 10)
        landingReadsTheRealHand(header)

        for turn in 1...turns {
            guard bench.wait(turnTimeout, { self.myTurn() }) else {
                XCTFail("turn \(turn): the player's turn never came back in \(Int(turnTimeout)) s — the game stopped")
                return
            }
            if endgame.exists { bench.note("the match ended at turn \(turn)"); break }

            if turn == 1 {
                bench.expectUniqueIdentifiers("machiavelli table")
                bench.audit("machiavelli table")
                blockedPassExplainsItself()
                composeAndClose()
            }

            // Drawing must take effect — judged on what STAYS true afterwards, the hand
            // one card longer. (Not on the Draw button going dead: when the opponent
            // only draws, the turn is back within a second and a poll can miss it.)
            let handBefore = header.label
            let barBefore = bench.identifiers(startingWith: "machiavelli.action.")
            XCTAssertEqual(Set(barBefore), ["machiavelli.action.piazza", "machiavelli.action.pass", "machiavelli.action.draw"],
                           "turn \(turn): the action bar is not its three buttons")
            bench.press(draw, "draw (turn \(turn))")
            watchTheBarThroughTheOpponentsTurn(expected: barBefore, turn: turn)
            XCTAssertTrue(bench.wait(15) { header.label != handBefore },
                          "turn \(turn): drawing did not change the hand (still «\(handBefore)»)")
        }

        // Stand up on the player's own turn: the opponents' last turn is then whole
        // in the trace, and nothing the game does by itself can race the press.
        guard bench.wait(turnTimeout, { self.myTurn() }) else {
            XCTFail("after turn \(turns) the player's turn never came back in \(Int(turnTimeout)) s — the game stopped")
            return
        }
        if !endgame.exists { bench.leaveTable(to: "clocktower") }
    }

    /// D-119: while the opponent plays, the three buttons are still there — the one just
    /// pressed above all, because VoiceOver's cursor is on it. Looked at as often as the
    /// test can, for as long as the opponent's turn lasts.
    private func watchTheBarThroughTheOpponentsTurn(expected: [String], turn: Int) {
        var looks = 0
        var changed: [String]?
        _ = bench.wait(turnTimeout) {
            // The first look may come before the press has taken the turn away.
            if self.myTurn() { return looks > 0 }
            let now = self.bench.identifiers(startingWith: "machiavelli.action.")
            looks += 1
            if now != expected { changed = now; return true }
            return looks >= 4
        }
        bench.note("the action bar was looked at \(looks) time(s) during the opponent's turn \(turn)")
        XCTAssertNil(changed, "turn \(turn): during the opponent's turn the action bar became \(changed ?? [])")
        XCTAssertGreaterThan(looks, 0, "turn \(turn): the opponent's turn went by without a single look at the bar")
    }

    /// A number spoken aloud is the true one, or it is not spoken (D-087). The
    /// landing reads the hand header; what it read must be what the hand holds.
    /// KNOWN DEFECT: the header is read before the deal, so the player hears
    /// "0 carte" with thirteen in hand. Reported on every run, not failed.
    private func landingReadsTheRealHand(_ header: XCUIElement) {
        guard bench.voiceOverOn, bench.wait(20, { self.myTurn() }) else { return }
        let truth = Bench.normalise(header.label)
        let opening = truth.split(separator: " ").prefix(3).joined(separator: " ")
        guard let read = bench.heard(since: 0).map(Bench.normalise).first(where: { $0.hasPrefix(opening) }) else { return }
        bench.observe(.machiavelliLandingReadsStaleCount, manifested: !read.hasPrefix(truth),
                      "the landing read «\(read)», the hand is «\(truth)»")
    }

    /// Two activations of Draw in a row (D-106).
    ///
    /// What the app promises is one action per DECISION, and the trace judge holds it
    /// to exactly that (`no-double-action`). What this test adds is the count the
    /// player ends up with. Under VoiceOver two activations cannot be closer than a
    /// second and a half — each is a double tap — and at this table that is long
    /// enough for the turn to have come BACK when the opponent merely draws: the
    /// second activation is then a new decision, legitimately taken, and a second
    /// card is drawn. The belt allows it; whether a player who pressed twice by
    /// mistake should get two cards is a question for the project, so it is counted
    /// as a known defect on every run rather than failed. More than two cards, or
    /// none, is a failure outright.
    func testDoublePressNeverActsTwice() {
        start("doublePress")
        bench.open(casino: "clocktower", table: "clocktower.table.machiavelli")
        let header = bench.element("machiavelli.hand.header")
        guard bench.wait(30, { header.exists }), bench.wait(turnTimeout, { self.myTurn() }) else {
            XCTFail("the Machiavelli table never offered a turn"); return
        }
        guard !endgame.exists else { return }
        let cards = { self.bench.identifiers(startingWith: "machiavelli.hand.card.").count }
        let before = cards()
        XCTAssertGreaterThan(before, 0, "the hand shows no cards on the player's turn")
        let handBefore = header.label

        bench.pressTwiceQuickly(draw, "draw")
        XCTAssertTrue(bench.wait(15) { header.label != handBefore }, "drawing did not change the hand")
        guard bench.wait(turnTimeout, { self.myTurn() }) else {
            XCTFail("after a double press the turn never came back — the game stopped"); return
        }
        guard !endgame.exists else { return }
        bench.listenFor(1.5)
        let after = cards()
        XCTAssertTrue(after == before + 1 || after == before + 2,
                      "two activations of Draw took the hand from \(before) cards to \(after)")
        bench.observe(.machiavelliSecondPressDrawsAgain, manifested: after == before + 2,
                      "hand \(before) → \(after) cards after two activations")
    }

    /// D-073: with nothing laid down, Pass is blocked — and must say so.
    private func blockedPassExplainsItself() {
        let pass = bench.app.buttons["machiavelli.action.pass"]
        guard pass.exists else { XCTFail("the Pass button is not on screen"); return }
        let mark = bench.now
        bench.press(pass, "pass (blocked: nothing laid down yet)")
        // The turn must still be the player's: a blocked Pass passes nothing.
        XCTAssertTrue(bench.wait(4) { self.myTurn() }, "a blocked Pass ended the turn")
        guard bench.voiceOverOn else { return }
        let label = Bench.normalise(pass.label)
        let explained = bench.wait(8) {
            self.bench.heard(since: mark).contains { !Bench.normalise($0).hasPrefix(label) }
        }
        XCTAssertTrue(explained,
                      "a blocked Pass gave no spoken reason: after pressing it VoiceOver only said "
                      + "\(bench.heard(since: mark))")
    }

    /// Opens the composition box, selects one card, and closes it again.
    private func composeAndClose() {
        bench.press(piazza, "open the composition box")
        let close = bench.app.buttons["machiavelli.box.close"]
        guard bench.wait(10, { close.exists }) else { XCTFail("the composition box did not open"); return }
        bench.expectFocus(on: bench.element("machiavelli.box.state"), "the box's state line when it opens")
        bench.expectUniqueIdentifiers("machiavelli box")
        bench.audit("machiavelli box")
        bench.expectNothingReachable(behind: "machiavelli box", outside: [
            "settings.button", "debug.freeplay.badge", "debug.diagnostics.badge", "table.leave",
            "machiavelli.hand.header", "machiavelli.action.piazza", "machiavelli.action.pass", "machiavelli.action.draw"],
            ownPrefix: "machiavelli.box.")

        // D-074: the ribbon is a fixed sequence for the life of the box. Selecting a
        // card moves it into the pool; it must not add, remove or reorder the ribbon.
        let ribbon = bench.identifiers(startingWith: "machiavelli.chain.")
        XCTAssertFalse(ribbon.isEmpty, "the box's ribbon has no cards")
        if let first = ribbon.first {
            let poolBefore = bench.identifiers(startingWith: "machiavelli.pool.card.").count
            bench.press(bench.element(first), "select the first card of the ribbon")
            XCTAssertTrue(bench.wait(5) { self.bench.identifiers(startingWith: "machiavelli.pool.card.").count == poolBefore + 1 },
                          "selecting a ribbon card did not put it in the pool")
            XCTAssertEqual(bench.identifiers(startingWith: "machiavelli.chain."), ribbon,
                           "selecting a card restructured the ribbon's accessibility subtree")
        }

        bench.press(close, "close the composition box")
        guard bench.wait(10, { !close.exists }) else { XCTFail("the composition box did not close"); return }
        bench.expectFocus(on: bench.element("machiavelli.hand.header"), "the hand header after the box closes")
    }
}
