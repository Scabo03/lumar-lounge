// TutorialMachineTests.swift
// =====================================================================
// The stepping of a tutorial, without a voice and without a clock (D-150;
// docs/tutorial/meccanismo.md, §6 and §13.1): each kind of step, the two repetitions and
// the silence after them, the stillness that starts again when the cursor moves, the dimmed
// control that never acts, the phrase that gives way, and the game held while a step runs.

import XCTest
@testable import UI
import GameEngine

final class TutorialMachineTests: XCTestCase {

    // A small script with one step of every kind.
    private func script() -> TutorialScript {
        var s = TutorialScriptBuilder(game: .texas, actionControls: [.checkCall, .fold, .raise],
                                      defaultWaiting: "parlano-gli-altri")
        s.add("T00", .choice(yes: .raise, no: .checkCall, .lesson), dims: .own([.fold]))
        s.add("T01", .spoken, dims: .state("carte-non-date"))
        s.add("T02", .choice(yes: .raise, no: .checkCall, .subtitles), dims: .own([.fold]))
        s.add("T03", .cursor(on: "table.pot"), dims: .state("carte-non-date"))
        s.add("T04", .spoken, start: .after(.turn), dims: .from("T05", [.fold, .raise]))
        s.add("T05", .press(.checkCall), dims: .own([.fold, .raise]))
        s.add("T06", .spoken, start: .before(.street), dims: .state("aspetta-le-carte"))
        s.add("T07", .press(.raise), start: .after(.turn), dims: .own([.checkCall, .fold]))
        s.add("T08", .value(.amount(110)), start: .after(.boxOpened),
              dims: .box(nil, always: [.raiseAllIn], confirm: .raiseConfirm, split: true))
        s.add("T09", .press(.raiseConfirm), dims: .box("T08", always: [.raiseAllIn], confirm: .raiseConfirm, split: true),
              requires: .amount(110))
        s.add("T10", .press(.leave), dims: .state("lezione-finita"))
        return s.build()
    }

    /// Starts a machine and brings it to step `id`, pressing what each step asks for.
    private func machine(at id: String, yields: Bool = true, voiceOver: Bool = true) -> TutorialMachine {
        var m = TutorialMachine(script: script(), yieldsToCursor: yields, voiceOver: voiceOver)
        var now = 0.0
        _ = m.start(at: now)
        func said(_ m: inout TutorialMachine) {
            m.phraseStarted(serial: m.phraseSerial, duration: 5, isClip: true, at: now)
            now += 5
            _ = m.phraseEnded(serial: m.phraseSerial, at: now)
        }
        while let step = m.step, step.id != id {
            switch step.id {
            case "T00", "T02": _ = m.activated(.raise, at: now)
            case "T01": said(&m); now += 3; _ = m.tick(at: now)
            case "T03": _ = m.cursorArrived(on: "table.pot", readFor: 1, ours: false, at: now)
            case "T04": _ = m.presented(.turn, at: now); said(&m); now += 3; _ = m.tick(at: now)
            case "T05": _ = m.activated(.checkCall, at: now)
            case "T06": _ = m.permits(.street, at: now); said(&m); now += 3; _ = m.tick(at: now)
            case "T07": _ = m.presented(.turn, at: now); _ = m.activated(.raise, at: now)
            case "T08": _ = m.presented(.boxOpened, at: now); _ = m.valueChanged(.amount(110), at: now)
            case "T09": _ = m.activated(.raiseConfirm, at: now)
            default: XCTFail("no way past \(step.id)"); return m
            }
            now += 1
        }
        return m
    }

    private func says(_ effects: [TutorialEffect]) -> [String] {
        effects.compactMap { if case let .say(key, _, _) = $0 { return key } else { return nil } }
    }

    // MARK: - A step that only says

    func testAStepThatSaysGoesOnAfterItsPhraseAndItsBreath() {
        var m = machine(at: "T01")
        XCTAssertEqual(m.phase, .due(.main))
        m.phraseStarted(serial: m.phraseSerial, duration: 6, isClip: true, at: 10)
        XCTAssertEqual(m.phase, .speaking(.main))
        XCTAssertEqual(m.phraseEnded(serial: m.phraseSerial, at: 16), [])
        XCTAssertEqual(m.phase, .breathing(until: 18))
        XCTAssertEqual(m.tick(at: 17.9), [], "the breath is not over")
        XCTAssertEqual(says(m.tick(at: 18)), ["tutorial.texas.t02.main"])
        XCTAssertEqual(m.step?.id, "T02")
    }

    func testTheEndOfAnOlderPhraseIsNobodys() {
        var m = machine(at: "T01")
        let old = m.phraseSerial
        _ = m.activated(.raise, at: 1)                      // nothing asks for it here: no effect
        XCTAssertEqual(m.phraseEnded(serial: old - 1, at: 2), [])
        XCTAssertEqual(m.phase, .due(.main))
    }

    // MARK: - Press

    func testTheRightControlClosesTheStep() {
        var m = machine(at: "T05")
        XCTAssertEqual(m.verdict(for: .checkCall), .expected(consumed: false))
        let effects = m.activated(.checkCall, at: 20)
        XCTAssertTrue(effects.contains(.hush(fade: 0.15)), "it was pressed before the phrase began: the phrase is taken back")
        XCTAssertEqual(m.step?.id, "T06")
        XCTAssertEqual(m.phase, .waiting)
    }

    func testADimmedControlNeverActsAndGivesItsReason() {
        var m = machine(at: "T05")
        XCTAssertEqual(m.verdict(for: .fold), .refused(reasonKey: "tutorial.texas.t05.fold"))
        let effects = m.refused(.fold, at: 20)
        XCTAssertTrue(effects.contains(.refuse(.fold, reasonKey: "tutorial.texas.t05.fold")))
        XCTAssertEqual(m.step?.id, "T05", "the step has not moved")
        XCTAssertEqual(m.activated(.fold, at: 21), [], "and a dimmed control cannot close it")
        XCTAssertEqual(m.step?.id, "T05")
    }

    func testTheRightMoveCountsInTheMiddleOfThePhrase() {
        var m = machine(at: "T05")
        m.phraseStarted(serial: m.phraseSerial, duration: 8, isClip: true, at: 30)
        let serial = m.phraseSerial
        let effects = m.activated(.checkCall, at: 32)
        XCTAssertEqual(effects.first, .hush(fade: 0.15))
        XCTAssertNotEqual(m.phraseSerial, serial, "the hushed phrase's end will be ignored")
        XCTAssertEqual(m.step?.id, "T06")
    }

    func testTheRightMoveCountsInThePhraseThatLeadsUpToIt() {
        // T04 only says, and T05 asks for Check or Call: pressing it during T04 closes both.
        var m = machine(at: "T04")
        _ = m.presented(.turn, at: 40)
        XCTAssertEqual(m.step?.id, "T04")
        XCTAssertEqual(m.verdict(for: .checkCall), .expected(consumed: false))
        XCTAssertEqual(m.verdict(for: .fold), .refused(reasonKey: "tutorial.texas.t05.fold"),
                       "the reasons are already those of the request")
        _ = m.activated(.checkCall, at: 41)
        XCTAssertEqual(m.step?.id, "T06")
    }

    func testAControlTheScriptDoesNotNameIsFree() {
        let m = machine(at: "T05")
        XCTAssertEqual(m.verdict(for: .raisePlus), .free)
        XCTAssertEqual(m.verdict(for: .leave), .free, "leaving is always allowed")
    }

    // MARK: - While the game goes on by itself

    func testWhileAStepWaitsEveryActionControlSaysTheStateOfTheTable() {
        let m = machine(at: "T07")
        XCTAssertEqual(m.phase, .waiting)
        for control in [TutorialControl.checkCall, .fold, .raise] {
            XCTAssertEqual(m.verdict(for: control), .refused(reasonKey: "tutorial.texas.label.parlano-gli-altri"))
        }
    }

    func testTheGameIsHeldWhileAStepRunsAndFlowsWhileItWaits() {
        var m = machine(at: "T04")
        XCTAssertTrue(m.permits(.acted, at: 1).allowed, "waiting for the turn: the opponents act")
        XCTAssertTrue(m.permits(.turn, at: 1).allowed)
        _ = m.presented(.turn, at: 2)
        XCTAssertFalse(m.permits(.acted, at: 3).allowed, "a step is in progress: nothing is presented")
        XCTAssertFalse(m.permits(.street, at: 3).allowed)
    }

    func testAStepBeforeAMomentIsSaidFirstAndHoldsIt() {
        var m = machine(at: "T06")
        XCTAssertEqual(m.phase, .waiting)
        XCTAssertTrue(m.permits(.acted, at: 1).allowed, "the opponents' answers are not what it waits for")
        let asked = m.permits(.street, at: 2)
        XCTAssertFalse(asked.allowed, "the flop is held")
        XCTAssertEqual(says(asked.effects), ["tutorial.texas.t06.main"], "and the step begins")
        XCTAssertFalse(m.permits(.street, at: 3).allowed)
    }

    func testAMomentThatIsNotAwaitedStartsNothing() {
        var m = machine(at: "T07")
        XCTAssertEqual(m.presented(.acted, at: 1), [])
        XCTAssertEqual(m.phase, .waiting)
        XCTAssertEqual(says(m.presented(.turn, at: 2)), ["tutorial.texas.t07.main"])
    }

    // MARK: - Repetitions

    /// Brings T05 to the end of its main phrase at time 100.
    private func listeningAtT05() -> TutorialMachine {
        var m = machine(at: "T05")
        m.phraseStarted(serial: m.phraseSerial, duration: 5, isClip: true, at: 95)
        _ = m.phraseEnded(serial: m.phraseSerial, at: 100)
        XCTAssertEqual(m.phase, .listening)
        return m
    }

    private func sayToTheEnd(_ m: inout TutorialMachine, from start: TimeInterval, lasting: TimeInterval = 4) {
        m.phraseStarted(serial: m.phraseSerial, duration: lasting, isClip: true, at: start)
        _ = m.phraseEnded(serial: m.phraseSerial, at: start + lasting)
    }

    func testTwoRepetitionsThenSilence() {
        var m = listeningAtT05()
        XCTAssertEqual(m.tick(at: 111.9), [], "twelve seconds of stillness have not passed")
        XCTAssertEqual(says(m.tick(at: 112)), ["tutorial.texas.t05.rep1"])
        sayToTheEnd(&m, from: 112)                                    // ends at 116
        XCTAssertEqual(m.tick(at: 133.9), [], "eighteen more have not passed")
        XCTAssertEqual(says(m.tick(at: 134)), ["tutorial.texas.t05.rep2"])
        sayToTheEnd(&m, from: 134)                                    // ends at 138
        XCTAssertEqual(m.repeatsSaid, 2)
        let silent = m.tick(at: 139)
        XCTAssertEqual(silent, [.trace("t.silent", ["step": "T05"])])
        for later in stride(from: 140.0, through: 400, by: 20) {
            XCTAssertEqual(m.tick(at: later), [], "after the second repetition the croupier is silent")
        }
        // …and the table is not frozen: the right control still closes the step.
        _ = m.activated(.checkCall, at: 401)
        XCTAssertEqual(m.step?.id, "T06")
    }

    func testStillnessStartsAgainEveryTimeTheCursorMoves() {
        var m = listeningAtT05()
        for second in stride(from: 105.0, through: 160, by: 5) {
            _ = m.cursorArrived(on: "opponent.1", readFor: 1.5, ours: false, at: second)
            XCTAssertEqual(says(m.tick(at: second + 4.9)), [], "whoever is exploring is never interrupted")
        }
        // The count starts when VoiceOver has finished reading the last element (161.5).
        XCTAssertEqual(says(m.tick(at: 173.4)), [])
        XCTAssertEqual(says(m.tick(at: 173.5)), ["tutorial.texas.t05.rep1"])
    }

    func testAfterTheSilenceADimmedControlMakesTheCroupierSayWhereOnce() {
        var m = listeningAtT05()
        _ = m.tick(at: 112); sayToTheEnd(&m, from: 112)
        _ = m.tick(at: 134); sayToTheEnd(&m, from: 134)
        _ = m.tick(at: 139)
        let first = m.refused(.fold, at: 150)
        XCTAssertTrue(first.contains(.refuse(.fold, reasonKey: "tutorial.texas.t05.fold")))
        XCTAssertEqual(says(first), ["tutorial.texas.t05.rep2"], "the reason, then where the right one is")
        sayToTheEnd(&m, from: 151)
        let second = m.refused(.fold, at: 170)
        XCTAssertEqual(says(second), [], "once: a repetition that was asked for is not an endless one")
        XCTAssertTrue(second.contains(.refuse(.fold, reasonKey: "tutorial.texas.t05.fold")), "the reason is always given")
        XCTAssertEqual(says(m.tick(at: 400)), [])
    }

    func testBeforeTheSilenceADimmedControlOnlyRestartsTheCount() {
        var m = listeningAtT05()
        XCTAssertEqual(says(m.refused(.fold, at: 110)), [])
        XCTAssertEqual(says(m.tick(at: 121.9)), [], "the stillness started again at the press")
        XCTAssertEqual(says(m.tick(at: 122)), ["tutorial.texas.t05.rep1"])
    }

    // MARK: - Find

    func testAFindStepGoesOnWhenTheCursorArrives() {
        var m = machine(at: "T03")
        sayToTheEnd(&m, from: 0)
        XCTAssertEqual(m.cursorArrived(on: "hero.cards", readFor: 2, ours: false, at: 5).filter { if case .trace = $0 { return false } else { return true } }, [])
        XCTAssertEqual(m.step?.id, "T03", "not on the wrong element")
        _ = m.cursorArrived(on: "table.pot", readFor: 1, ours: false, at: 8)
        XCTAssertEqual(m.step?.id, "T04", "and not before it gets there")
    }

    func testAFindStepWhoseElementIsAlreadyUnderTheCursorGoesOnAtTheEndOfItsPhrase() {
        var m = machine(at: "T02")
        _ = m.cursorArrived(on: "table.pot", readFor: 1, ours: false, at: 0)
        _ = m.activated(.raise, at: 1)
        XCTAssertEqual(m.step?.id, "T03")
        m.phraseStarted(serial: m.phraseSerial, duration: 4, isClip: true, at: 2)
        XCTAssertEqual(m.step?.id, "T03", "the phrase is said all the same")
        _ = m.phraseEnded(serial: m.phraseSerial, at: 6)
        XCTAssertEqual(m.step?.id, "T04")
    }

    func testWithoutVoiceOverAFindStepShowsAndGoesOnByItself() {
        var m = machine(at: "T03", voiceOver: false)
        sayToTheEnd(&m, from: 0)                                      // ends at 4
        XCTAssertEqual(m.tick(at: 7.9), [])
        _ = m.tick(at: 8)
        XCTAssertEqual(m.step?.id, "T04")
    }

    // MARK: - Adjust, and a control that needs a value

    func testAnAdjustStepClosesWhenTheBoxHoldsTheValue() {
        var m = machine(at: "T08")
        _ = m.valueChanged(.amount(80), at: 0)
        _ = m.presented(.boxOpened, at: 0)
        XCTAssertEqual(m.verdict(for: .raiseConfirm), .refused(reasonKey: "tutorial.texas.t08.confirm.low"))
        _ = m.valueChanged(.amount(150), at: 2)
        XCTAssertEqual(m.verdict(for: .raiseConfirm), .refused(reasonKey: "tutorial.texas.t08.confirm.high"))
        XCTAssertEqual(m.verdict(for: .raiseAllIn), .refused(reasonKey: "tutorial.texas.t08.allin"))
        XCTAssertEqual(m.verdict(for: .raisePlus), .free)
        _ = m.valueChanged(.amount(110), at: 4)
        XCTAssertEqual(m.step?.id, "T09")
        XCTAssertEqual(m.verdict(for: .raiseConfirm), .expected(consumed: false))
    }

    func testAnAdjustStepAlreadyAtItsValueIsNotSaid() {
        var m = machine(at: "T08")
        _ = m.valueChanged(.amount(110), at: 0)
        let effects = m.presented(.boxOpened, at: 1)
        XCTAssertEqual(m.step?.id, "T09")
        XCTAssertEqual(says(effects), ["tutorial.texas.t09.main"], "T08's own phrase is skipped")
    }

    func testAConfirmButtonIsTheRightOneOnlyOnTheValueTheStepAsksFor() {
        var m = machine(at: "T09")
        XCTAssertEqual(m.verdict(for: .raiseConfirm), .expected(consumed: false))
        _ = m.valueChanged(.amount(135), at: 1)
        XCTAssertEqual(m.verdict(for: .raiseConfirm), .refused(reasonKey: "tutorial.texas.t08.confirm.high"),
                       "the player changed the amount: the button is dimmed again")
        XCTAssertEqual(m.activated(.raiseConfirm, at: 2), [])
        _ = m.valueChanged(.amount(110), at: 3)
        _ = m.activated(.raiseConfirm, at: 4)
        XCTAssertEqual(m.step?.id, "T10")
    }

    // MARK: - Choices

    func testTheSubtitlesAreOnOnlyIfChosen() {
        var yes = machine(at: "T02")
        XCTAssertEqual(yes.verdict(for: .raise), .expected(consumed: true), "a choice is the tutorial's own press")
        XCTAssertTrue(yes.activated(.raise, at: 0).contains(.subtitles(true)))
        XCTAssertTrue(yes.subtitles)

        var no = machine(at: "T02")
        XCTAssertTrue(no.activated(.checkCall, at: 0).contains(.subtitles(false)))
        XCTAssertFalse(no.subtitles)
        XCTAssertEqual(no.step?.id, "T03", "without them the tutorial goes on all the same")
    }

    func testTurningTheLessonDownEndsTheTutorial() {
        var m = TutorialMachine(script: script())
        _ = m.start(at: 0)
        let effects = m.activated(.checkCall, at: 1)
        XCTAssertTrue(effects.contains(.lessonDeclined))
        XCTAssertTrue(m.isOver)
        XCTAssertTrue(m.declined)
        XCTAssertTrue(m.permits(.turn, at: 2).allowed, "the real game is not held by a tutorial that is over")
    }

    func testOpenedFromTheListTheTutorialSkipsTheOffer() {
        var m = TutorialMachine(script: script(), startAt: TutorialScript.firstStepFromTheList)
        XCTAssertEqual(says(m.start(at: 0)), ["tutorial.texas.t01.main"])
    }

    // MARK: - The last step

    func testTheTutorialCountsAsDoneWhenItsLastStepBegins() {
        var m = machine(at: "T09")
        let effects = m.activated(.raiseConfirm, at: 0)
        XCTAssertTrue(effects.contains(.reachedLastStep))
        XCTAssertEqual(m.verdict(for: .leave), .expected(consumed: false))
        _ = m.activated(.leave, at: 1)
        XCTAssertTrue(m.isOver)
    }

    // MARK: - The phrase gives way to the cursor (D-147, choice 1)

    private func speakingAtT05(yields: Bool = true, isClip: Bool = true) -> TutorialMachine {
        var m = machine(at: "T05", yields: yields)
        m.phraseStarted(serial: m.phraseSerial, duration: 10, isClip: isClip, at: 200)
        return m
    }

    func testAPhraseGivesWayWhenThePlayerMovesAndStartsAgainWhenTheyStop() {
        var m = speakingAtT05()
        let moved = m.cursorArrived(on: "opponent.2", readFor: 2, ours: false, at: 203)
        XCTAssertEqual(moved.first, .hush(fade: 0.15))
        XCTAssertEqual(m.phase, .yielded(.main))
        XCTAssertEqual(says(m.tick(at: 206.4)), [], "VoiceOver finishes at 205; a second and a half of stillness after that")
        XCTAssertEqual(says(m.tick(at: 206.5)), ["tutorial.texas.t05.main"], "from the beginning")
    }

    // MARK: - The croupier does not talk over a reason (D-150)

    func testAReasonHushesThePhraseAndThePhraseStartsAgainAfterIt() {
        var m = speakingAtT05()
        let serial = m.phraseSerial
        let effects = m.refused(.fold, reasonLasts: 4, at: 202)
        XCTAssertEqual(effects.first, .hush(fade: 0.15), "the reason is the answer to a press: it comes at once")
        XCTAssertTrue(effects.contains(.refuse(.fold, reasonKey: "tutorial.texas.t05.fold")))
        XCTAssertEqual(m.phase, .yielded(.main))
        XCTAssertNotEqual(m.phraseSerial, serial, "the end of the hushed phrase is nobody's")
        XCTAssertEqual(says(m.tick(at: 207.4)), [], "the reason lasts until 206; a second and a half after that")
        XCTAssertEqual(says(m.tick(at: 207.5)), ["tutorial.texas.t05.main"], "from the beginning")
    }

    func testAReasonHushesThePhraseEvenWhereItDoesNotGiveWayToTheCursor() {
        // The trial switch is about a cursor that moves; a press is a question, and is answered.
        var m = speakingAtT05(yields: false)
        XCTAssertEqual(m.refused(.fold, reasonLasts: 4, at: 202).first, .hush(fade: 0.15))
        XCTAssertEqual(m.phase, .yielded(.main))
    }

    func testAReasonTakesBackAPhraseThatHasNotStartedYet() {
        var m = machine(at: "T05")
        XCTAssertEqual(m.phase, .due(.main))
        let serial = m.phraseSerial
        let effects = m.refused(.fold, reasonLasts: 4, at: 100)
        XCTAssertFalse(effects.contains(.hush(fade: 0.15)), "nothing is sounding yet")
        XCTAssertNotEqual(m.phraseSerial, serial, "whoever holds the phrase takes it back")
        XCTAssertEqual(m.phase, .yielded(.main))
        XCTAssertEqual(says(m.tick(at: 105.4)), [])
        XCTAssertEqual(says(m.tick(at: 105.5)), ["tutorial.texas.t05.main"])
    }

    func testAReasonCannotHushAPhraseVoiceOverIsSaying() {
        var m = speakingAtT05(isClip: false)
        let effects = m.refused(.fold, reasonLasts: 4, at: 202)
        XCTAssertFalse(effects.contains(.hush(fade: 0.15)))
        XCTAssertEqual(m.phase, .speaking(.main), "the reason follows it on the same voice")
    }

    func testTheReasonIsSaidAfterTheElementTheCursorIsOn() {
        // The touch that precedes the press makes VoiceOver read the button: the reason comes
        // after that reading, and the phrase after the reason.
        var m = speakingAtT05()
        _ = m.cursorArrived(on: "action.fold", readFor: 6, ours: false, at: 201)      // read until 207
        _ = m.refused(.fold, reasonLasts: 4, at: 201.4)                               // said until 211
        XCTAssertEqual(says(m.tick(at: 212.4)), [])
        XCTAssertEqual(says(m.tick(at: 212.5)), ["tutorial.texas.t05.main"])
    }

    func testStillnessStartsWhenTheReasonHasBeenSaid() {
        var m = listeningAtT05()
        _ = m.refused(.fold, reasonLasts: 5, at: 110)                                 // said until 115
        XCTAssertEqual(says(m.tick(at: 126.9)), [])
        XCTAssertEqual(says(m.tick(at: 127)), ["tutorial.texas.t05.rep1"])
    }

    func testAPhraseGivesWayTwiceAtMostThenGoesThrough() {
        var m = speakingAtT05()
        var now = 203.0
        for _ in 0..<2 {
            XCTAssertEqual(m.cursorArrived(on: "opponent.2", readFor: 1, ours: false, at: now).first, .hush(fade: 0.15))
            now += 3
            _ = m.tick(at: now)
            m.phraseStarted(serial: m.phraseSerial, duration: 10, isClip: true, at: now)
            now += 2
        }
        XCTAssertEqual(m.cursorArrived(on: "opponent.3", readFor: 1, ours: false, at: now), [],
                       "the third time it goes on to the end")
        XCTAssertEqual(m.phase, .speaking(.main))
    }

    func testAPhraseInItsLastSecondDoesNotGiveWay() {
        var m = speakingAtT05()
        XCTAssertEqual(m.cursorArrived(on: "opponent.2", readFor: 1, ours: false, at: 209.2), [])
        XCTAssertEqual(m.phase, .speaking(.main))
    }

    func testWithTheSwitchOffThePhraseGoesOn() {
        var m = speakingAtT05(yields: false)
        XCTAssertEqual(m.cursorArrived(on: "opponent.2", readFor: 1, ours: false, at: 203), [])
        XCTAssertEqual(m.phase, .speaking(.main))
    }

    func testALandingTheAppAskedForIsNotThePlayerMoving() {
        var m = speakingAtT05()
        XCTAssertEqual(m.cursorArrived(on: "hero.cards", readFor: 1, ours: true, at: 203), [])
    }

    func testAPhraseSaidByVoiceOverIsNotHushed() {
        // With no clip the phrase is a line of VoiceOver: the cursor cuts it by itself, and the
        // queue re-posts it (D-108). The machine does not restart it too.
        var m = speakingAtT05(isClip: false)
        XCTAssertEqual(m.cursorArrived(on: "opponent.2", readFor: 1, ours: false, at: 203), [])
    }
}
