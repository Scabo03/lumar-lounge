// BettingTable.swift
// =====================================================================
// The shared walk through a poker table for the bench (D-114): Texas Hold'em,
// Omaha, Seven-Card Stud and Five-Card Draw differ in their rules, not in what
// a blind player needs from the interface, so they are held to the same checks.
//
//  • the table lands focus on the player's stack on entry (D-057);
//  • every decision arrives — a watchdog fails the test the moment the game stops;
//  • the raise box lands focus on its amount, and closing it brings focus home to
//    the player's cards (D-092);
//  • the draw box keeps its subtree and the cursor still while cards are selected
//    (D-046), and closing it brings focus home too;
//  • the table is audited and its identifiers are unique.

import XCTest

@MainActor
struct BettingTable {
    let bench: Bench
    let casino: String
    let table: String
    /// Whether Raise opens the amount box. At Five-Card Draw the betting is limit:
    /// Raise is a fixed amount and acts at once (D-044).
    var hasRaiseBox = true
    /// Longest wait for the next decision before the game is declared stopped.
    var decisionTimeout: TimeInterval = 150
    /// How many decisions to play when `BENCH_DECISIONS` does not say: the colour scenario
    /// plays more hands, so the bots reach the moments that have a sound (D-133).
    var defaultDecisions = 6

    private var app: XCUIApplication { bench.app }
    private var checkCall: XCUIElement { app.buttons["action.checkcall"] }
    private var raise: XCUIElement { app.buttons["action.raise"] }
    private var drawConfirm: XCUIElement { app.buttons["draw.confirm"] }
    private var endgame: XCUIElement { bench.element("endgame.message") }

    /// What is on the table BEHIND any box: a box that is open must hide all of it.
    static let behindABox = ["settings.button", "debug.freeplay.badge", "debug.diagnostics.badge",
                             "table.leave", "hero.stack", "action.checkcall", "action.fold", "action.raise"]

    private var decisions: Int {
        ProcessInfo.processInfo.environment["BENCH_DECISIONS"].flatMap(Int.init) ?? defaultDecisions
    }

    private func somethingToDo() -> Bool {
        (checkCall.exists && checkCall.isEnabled) || drawConfirm.exists || endgame.exists
    }

    /// Sits down and checks the entry landing.
    func sitDown() -> Bool {
        bench.open(casino: casino, table: table)
        let stack = bench.element("hero.stack")
        guard bench.wait(30, { stack.exists }) else {
            XCTFail("\(table): the table never appeared"); return false
        }
        // The STACK, the declared landing (D-057), and not the cards beside it: the
        // cards' element used to replace a placeholder at the first deal and could take
        // the cursor as it appeared. It is one stable element now (D-121).
        bench.expectFocus(on: stack, "the player's stack on entering the table", within: 10)
        return true
    }

    /// Plays `decisions` decisions, raising once through the box.
    /// - Parameter raiseOn: which decision opens the raise box (0 = never).
    func play(raiseOn: Int = 2) {
        guard sitDown() else { return }
        var audited = false
        var raised = false
        var drew = false

        for decision in 1...decisions {
            guard bench.wait(decisionTimeout, { self.somethingToDo() }) else {
                XCTFail("\(table): decision \(decision) never arrived in \(Int(decisionTimeout)) s — the game stopped advancing")
                return
            }
            if endgame.exists {
                bench.note("the session ended at decision \(decision)")
                bench.expectFocus(on: endgame, "the end-of-session message")
                bench.press(app.buttons["endgame.button"], "return to the casino")
                XCTAssertTrue(bench.wait(20) { self.bench.element("\(self.casino).title").exists },
                              "the end-of-session button did not return to the \(casino) lobby")
                return
            }
            if drawConfirm.exists {
                exchange(checkStability: !drew)
                drew = true
                continue
            }

            if !audited {
                audited = true
                bench.expectUniqueIdentifiers("\(table) table")
                bench.audit("\(table) table")
            }

            if decision >= raiseOn, raiseOn > 0, !raised, raise.exists, raise.isEnabled {
                raised = true
                if hasRaiseBox { raiseThroughTheBox() } else { bench.press(raise, "raise (fixed amount, decision \(decision))") }
            } else {
                bench.press(checkCall, "check/call (decision \(decision))")
            }
            bench.listenFor(0.6)     // a human does not press again within a bounce
        }

        standUp()
    }

    /// Leaves the table at a moment the app is WAITING for the player: their own
    /// turn. While the game moves by itself it can open something under the finger —
    /// at Five-Card Draw the exchange box opens on its own when the drawing round
    /// begins, and a press aimed at "leave" a moment earlier lands on the box instead
    /// (seen once in the stability runs). A press made on the player's own turn
    /// cannot race anything.
    private func standUp() {
        for _ in 1...3 {
            guard bench.wait(decisionTimeout, { self.somethingToDo() }) else {
                XCTFail("\(table): the game stopped advancing before the player could stand up")
                return
            }
            if endgame.exists {
                bench.note("the session ended before the player stood up")
                bench.press(app.buttons["endgame.button"], "return to the casino")
                XCTAssertTrue(bench.wait(20) { self.bench.element("\(self.casino).title").exists },
                              "the end-of-session button did not return to the \(casino) lobby")
                return
            }
            if drawConfirm.exists { exchange(checkStability: false); continue }
            break
        }
        bench.leaveTable(to: casino)
    }

    /// Opens the raise box, nudges the amount, confirms, and checks both landings.
    private func raiseThroughTheBox() {
        bench.press(raise, "raise (opens the box)")
        let confirm = app.buttons["raise.confirm"]
        guard bench.wait(10, { confirm.exists }) else {
            XCTFail("\(table): the raise box did not open"); return
        }
        bench.expectFocus(on: bench.element("raise.value"), "the raise amount when the box opens")
        bench.expectUniqueIdentifiers("\(table) raise box")
        bench.audit("\(table) raise box")
        bench.expectNothingReachable(behind: "\(table) raise box", outside: Self.behindABox, ownPrefix: "raise.")

        let plus = app.buttons["raise.plus"]
        calibrateTheBounce(plus: plus)
        if plus.exists, plus.isEnabled { bench.press(plus, "raise +") }
        bench.listenFor(0.8)
        bench.press(confirm, "confirm raise")
        guard bench.wait(10, { !confirm.exists }) else {
            XCTFail("\(table): the raise box did not close after confirming"); return
        }
        // D-092: the button just pressed no longer exists; focus must come home.
        bench.expectFocus(onAnyOf: [bench.element("hero.cards"), bench.element("hero.stack")],
                          "the player's zone after the raise box closes")
    }

    /// Opens the raise box `times` times and lets the app's own fast finger press and confirm
    /// (`-benchRaiseBurst`, D-137); every other decision is a check or a call.
    func raiseInBursts(_ times: Int) {
        guard sitDown() else { return }
        let confirm = app.buttons["raise.confirm"]
        var done = 0
        for decision in 1...(times * 4) where done < times {
            guard bench.wait(decisionTimeout, { self.somethingToDo() }) else {
                XCTFail("\(table): decision \(decision) never arrived — the game stopped advancing"); return
            }
            if endgame.exists { break }
            if raise.exists, raise.isEnabled {
                bench.press(raise, "raise (burst \(done + 1))")
                guard bench.wait(10, { confirm.exists }) else { XCTFail("the raise box did not open"); return }
                guard bench.wait(30, { !confirm.exists }) else { XCTFail("the burst never confirmed the raise"); return }
                done += 1
            } else {
                bench.press(checkCall, "check/call (decision \(decision))")
            }
            bench.listenFor(0.6)
        }
        XCTAssertGreaterThan(done, 0, "no raise was made: the scenario proved nothing")
        standUp()
    }

    /// CALIBRATION of the bounce gesture, where VoiceOver is off. The double-press
    /// tests are only worth something if `pressTwiceQuickly` really delivers two
    /// touches — and on the controls they press, a second touch that changes nothing
    /// looks exactly like a second touch that never arrived. So here it is made on a
    /// control that stays LIVE, the "+" of the raise box, where a bounce must act
    /// twice: two single steps down afterwards have to bring the amount back.
    private func calibrateTheBounce(plus: XCUIElement) {
        let minus = app.buttons["raise.minus"]
        let value = bench.element("raise.value")
        guard !bench.voiceOverOn, plus.exists, plus.isEnabled, minus.exists, value.exists else { return }
        // The amount is the element's accessibility VALUE; its label is the box's name.
        let amount = { (value.value as? String) ?? value.label }
        let reference = amount()
        bench.pressTwiceQuickly(plus, "raise + (calibration)")
        guard bench.wait(3, { amount() != reference }) else {
            XCTFail("the bounce gesture did nothing on a live control"); return
        }
        bench.listenFor(0.6)
        let afterBounce = amount()
        for step in 1...2 {
            let before = amount()
            bench.press(minus, "raise − (calibration, step \(step))")
            _ = bench.wait(3, { amount() != before })
        }
        XCTAssertEqual(amount(), reference,
                       "the bounce gesture did not act twice on a live control (\(reference) → \(afterBounce) → \(amount()) after two steps down): the double-press tests would prove nothing")
        bench.note("bounce calibrated on a live control: \(reference) → \(afterBounce) → \(amount())")
    }

    /// The Five-Card Draw exchange box.
    private func exchange(checkStability: Bool) {
        bench.expectFocus(on: bench.element("draw.box.title"), "the exchange box title when it opens")
        let first = app.buttons["draw.card.0"]
        guard bench.wait(10, { first.exists }) else { XCTFail("the exchange box has no cards"); return }

        if checkStability {
            bench.expectUniqueIdentifiers("draw exchange box")
            bench.audit("draw exchange box")
            bench.expectNothingReachable(behind: "draw exchange box", outside: Self.behindABox, ownPrefix: "draw.")

            // D-046: selecting a card changes its LABEL and nothing else. The set and
            // order of the box's elements must be identical before and after.
            let before = bench.identifiers(startingWith: "draw.")
            let labelBefore = first.label
            bench.press(first, "select card 0 for the discard")
            XCTAssertTrue(bench.wait(5) { first.label != labelBefore },
                          "selecting a card did not change its spoken state (was «\(labelBefore)»)")
            XCTAssertEqual(bench.identifiers(startingWith: "draw."), before,
                           "selecting a card restructured the exchange box's accessibility subtree")
            // And the cursor has not moved off the card: the next swipe reaches card 1.
            if let next = bench.voiceOverNext() {
                let second = app.buttons["draw.card.1"].label
                XCTAssertTrue(Bench.says(next, second),
                              "after selecting card 0 the next element is not card 1: heard «\(next)», expected «\(second)»")
            }
            bench.press(first, "deselect card 0")
            XCTAssertTrue(bench.wait(5) { first.label == labelBefore }, "deselecting did not restore the card's state")
            XCTAssertEqual(bench.identifiers(startingWith: "draw."), before,
                           "deselecting a card restructured the exchange box's accessibility subtree")
        }

        bench.press(drawConfirm, "confirm the exchange (stand pat)")
        guard bench.wait(10, { !self.drawConfirm.exists }) else {
            XCTFail("the exchange box did not close after confirming"); return
        }
        bench.expectFocus(onAnyOf: [bench.element("hero.cards"), bench.element("hero.stack")],
                          "the player's zone after the exchange box closes")
    }

    /// A finger bounce on check/call: the trace must show a single accepted action.
    func bounceOnACall() {
        guard sitDown() else { return }
        guard bench.wait(decisionTimeout, { self.checkCall.exists && self.checkCall.isEnabled }) else {
            XCTFail("\(table): no decision arrived to press on"); return
        }
        bench.pressTwiceQuickly(checkCall, "check/call")
        // The hand must go on normally after the bounce.
        XCTAssertTrue(bench.wait(decisionTimeout) { self.somethingToDo() },
                      "\(table): after a double press the game never reached another decision")
        bench.listenFor(2)
    }
}
