// TraceRulesTests.swift
// =====================================================================
// Every rule of the trace judge is proven BOTH ways: on a synthetic trace that
// must trip it, and on one that must not. A rule that cannot fail is not a
// check, and a rule that fails on healthy play would be switched off within a
// week — so each gets a positive and a negative control (D-114).

import XCTest
@testable import TraceCheck

/// Builds a trace record by record, so a test reads like the timeline it describes.
private struct Script {
    private(set) var records: [TraceRecord] = []
    private var seq = 0

    init(label: String = "run|blackjack|session|vo=1|mode=0") {
        add(0, "session.begin", ["label": .string(label), "system": .string("27.0")])
    }

    @discardableResult
    mutating func add(_ t: Double, _ kind: String, _ fields: [String: TraceValue] = [:]) -> Script {
        seq += 1
        records.append(TraceRecord(seq: seq, t: t, kind: kind, fields: fields))
        return self
    }

    mutating func table(_ t: Double) { add(t, "nav.screen", ["screen": .string("table:riverwood.table.blackjack")]) }
    mutating func enqueue(_ t: Double, _ text: String, _ prio: String = "high") {
        add(t, "q.enqueue", ["text": .string(text), "prio": .string(prio), "voRunning": .bool(true)])
    }
    mutating func start(_ t: Double, _ text: String, _ prio: String = "high") {
        add(t, "q.speak.start", ["text": .string(text), "prio": .string(prio), "voRunning": .bool(true)])
    }
    mutating func end(_ t: Double, _ text: String, _ prio: String = "high", ok: Bool = true, dur: Double = 1.2) {
        add(t, "q.speak.end", ["text": .string(text), "prio": .string(prio), "spokenOK": .bool(ok),
                               "actualDur": .number(dur), "estDur": .number(1.3)])
    }
    /// A line that is enqueued, spoken and confirmed.
    mutating func spoken(_ t: Double, _ text: String, _ prio: String = "high", dur: Double = 1.2) {
        enqueue(t, text, prio); start(t, text, prio); end(t + dur, text, prio, dur: dur)
    }
    mutating func action(_ t: Double, _ name: String, accepted: Bool = true) {
        add(t, "ui.action", ["name": .string(name), "accepted": .bool(accepted)])
    }
    mutating func suspend(_ t: Double, _ kind: String, _ extra: [String: TraceValue] = [:]) {
        var fields = extra; fields["kind"] = .string(kind)
        add(t, "ui.suspend", fields)
    }
    mutating func present(_ t: Double, _ event: String, owes: Double = 0, voRunning: Bool = true) {
        add(t, "ui.present", ["event": .string(event), "channelOwes": .number(owes), "voRunning": .bool(voRunning)])
    }

    var trace: Trace { Trace(label: records.first?.string("label") ?? "session", system: "27.0", records: records) }
}

final class TraceRulesTests: XCTestCase {

    private func failures(_ script: Script, _ rule: Rule, _ e: Expectations = Expectations()) -> [Finding] {
        TraceRules.check(script.trace, expectations: e).findings.filter { $0.rule == rule.rawValue && $0.severity == .failure }
    }
    private func warnings(_ script: Script, _ rule: Rule, _ e: Expectations = Expectations()) -> [Finding] {
        TraceRules.check(script.trace, expectations: e).findings.filter { $0.rule == rule.rawValue && $0.severity == .warning }
    }

    // MARK: - A line already said is not said again (D-137)

    private func retry(_ s: inout Script, _ t: Double, _ text: String, airtime: Double) {
        s.add(t, "q.retry", ["text": .string(text), "prio": .string("high"), "airtime": .number(airtime)])
    }
    private func post(_ s: inout Script, _ t: Double, _ text: String, estimate: Double = 1.76) {
        s.add(t, "q.speak.start", ["text": .string(text), "prio": .string("high"), "voRunning": .bool(true), "estDur": .number(estimate)])
    }

    /// The chain of the phone's trace, as recorded: five posts of a line that was being said.
    func testARePostRefusedAtOnceIsTheLineCuttingItself() {
        var s = Script(label: "session")
        s.enqueue(240.33, "giocatore 1 chiama")
        for (t, airtime) in [(243.24, 0.01), (243.65, 0.0), (244.47, 0.01), (246.07, 0.01)] {
            post(&s, t, "giocatore 1 chiama"); retry(&s, t + airtime, "giocatore 1 chiama", airtime: airtime)
        }
        post(&s, 248.09, "giocatore 1 chiama"); s.end(249.81, "giocatore 1 chiama", dur: 1.72)
        let found = failures(s, .saidLineIsNotRepeated)
        XCTAssertEqual(found.count, 1, "one finding per line, not per re-post")
        XCTAssertTrue(found.first?.message.contains("posted 5 times") == true, "\(found)")
    }

    /// What D-108 is for: VoiceOver turned the line down, took its time to say so, and the
    /// re-post was heard. Nothing was said twice.
    func testARefusalThatTakesItsTimeAndIsCuredIsNotARepetition() {
        var s = Script(label: "session")
        s.enqueue(1, "Il banco: 18. Perdi 200.")
        post(&s, 1, "Il banco: 18. Perdi 200."); retry(&s, 1.09, "Il banco: 18. Perdi 200.", airtime: 0.09)
        post(&s, 1.49, "Il banco: 18. Perdi 200."); retry(&s, 1.54, "Il banco: 18. Perdi 200.", airtime: 0.05)
        post(&s, 2.34, "Il banco: 18. Perdi 200."); s.end(4.6, "Il banco: 18. Perdi 200.", dur: 2.3)
        XCTAssertTrue(failures(s, .saidLineIsNotRepeated).isEmpty)
    }

    /// A trace that says whose finish it was: a re-post on another line's is the defect, however
    /// few; one on the line's own is D-108 doing its work, however quick.
    func testARePostMustFollowTheLinesOwnFinish() {
        func run(named: String, of: String) -> Script {
            var s = Script(label: "session")
            s.enqueue(1, "a te la parola")
            post(&s, 1, "a te la parola")
            s.add(1.005, "q.finish", ["text": .string(named), "ok": .string("false"), "of": .string(of)])
            retry(&s, 1.005, "a te la parola", airtime: 0.005)
            post(&s, 1.405, "a te la parola")
            s.add(2.9, "q.finish", ["text": .string("a te la parola"), "ok": .string("true"), "of": .string("current")])
            s.end(2.9, "a te la parola", dur: 1.5)
            return s
        }
        XCTAssertEqual(failures(run(named: "445 fiches", of: "live"), .saidLineIsNotRepeated).count, 1)
        XCTAssertTrue(failures(run(named: "a te la parola", of: "current"), .saidLineIsNotRepeated).isEmpty)
        XCTAssertTrue(failures(run(named: "", of: "unknown"), .saidLineIsNotRepeated).isEmpty, "iOS did not say whose: D-108 stands")
    }

    /// Two long hearings are allowed, a third is not.
    func testAThirdHearingIsARepetitionAndASecondIsNot() {
        func run(cutAt airtimes: [Double]) -> Script {
            var s = Script(label: "session"); var t = 1.0
            s.enqueue(t, "dieci. Totale 19.")
            for airtime in airtimes { post(&s, t, "dieci. Totale 19."); retry(&s, t + airtime, "dieci. Totale 19.", airtime: airtime); t += airtime + 0.4 }
            post(&s, t, "dieci. Totale 19."); s.end(t + 2, "dieci. Totale 19.", dur: 2)
            return s
        }
        XCTAssertEqual(failures(run(cutAt: [1.5, 1.6]), .saidLineIsNotRepeated).count, 1)
        XCTAssertTrue(failures(run(cutAt: [1.5]), .saidLineIsNotRepeated).isEmpty)
        XCTAssertTrue(failures(run(cutAt: [0.4, 0.5]), .saidLineIsNotRepeated).isEmpty, "two short beginnings are not hearings")
    }

    /// The same words twice are two lines, not one said again.
    func testTheSameWordsForTwoEventsAreNotARepetition() {
        var s = Script(label: "session")
        s.spoken(1, "giocatore 1 chiama"); s.spoken(5, "giocatore 1 chiama")
        XCTAssertTrue(failures(s, .saidLineIsNotRepeated).isEmpty)
    }

    /// The burst scenario must contain a burst.
    func testARaiseBurstRunWithoutABurstIsVacuous() {
        var s = Script(label: "run|texas|raiseBurst|vo=1|mode=0")
        let e = Expectations.from(BenchLabel("run|texas|raiseBurst|vo=1|mode=0"))
        XCTAssertTrue(failures(s, .runIsNotVacuous, e).contains { $0.message.contains("burst") })
        for i in 0..<8 { s.add(1 + Double(i) * 0.6, "q.live", ["text": .string("\(i * 10) fiches")]) }
        XCTAssertFalse(failures(s, .runIsNotVacuous, e).contains { $0.message.contains("burst") })
    }

    // MARK: - A healthy round passes everything

    /// The shape of a real blackjack round with VoiceOver on, as recorded on the
    /// iOS 27 simulator. Nothing here may trip any rule.
    func testAHealthyRoundRaisesNothing() {
        var s = Script()
        s.table(5.0)
        s.suspend(5.1, "bet.enter", ["channelOwes": .number(0)])
        s.suspend(8.6, "bet.open", ["channelOwes": .number(0), "listening": .bool(true),
                                    "queueQuiet": .bool(true), "conductorIdle": .bool(true)])
        s.add(8.61, "focus.screenChanged")
        s.action(9.4, "confirmBet")
        s.present(9.45, "roundBegan(round: 1)")
        s.present(9.46, "dealt(handIndex: 0)")
        s.add(9.47, "focus.layoutChanged")
        s.spoken(13.1, "Banco: tre.")
        s.suspend(14.4, "turn")
        s.action(15.0, "hit")
        s.present(15.05, "playerActed(hit)")
        s.spoken(15.1, "tre. Totale 15.", dur: 1.8)
        s.suspend(16.95, "turn")
        s.action(18.5, "stand")
        s.spoken(18.6, "Il banco sballa con 23. Vinci 20.", dur: 2.9)

        var e = Expectations.from(BenchLabel("run|blackjack|session|vo=1|mode=0"))
        e.minAcceptedActions = 3
        let verdict = TraceRules.check(s.trace, expectations: e)
        XCTAssertTrue(verdict.failures.isEmpty, "healthy round failed: \(verdict.failures.map(\.message))")
        XCTAssertTrue(verdict.warnings.isEmpty, "healthy round warned: \(verdict.warnings.map(\.message))")
        XCTAssertEqual(verdict.metrics.linesSpoken["high"], 3)
        XCTAssertEqual(verdict.metrics.actionsAccepted, 3)
        XCTAssertEqual(verdict.metrics.focusLayoutChanged, 1)
    }

    // MARK: - high-line-delivered

    /// The D-108 defect exactly: the player's own result is reported finished at
    /// zero seconds, and nothing re-posts it.
    func testAHighLineThatDiesUnspokenFails() {
        var s = Script()
        s.enqueue(1.0, "Raddoppi. Totale 21."); s.start(1.0, "Raddoppi. Totale 21.")
        s.end(1.01, "Raddoppi. Totale 21.", ok: false, dur: 0.0)
        let found = failures(s, .highLineDelivered)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found[0].message.contains("Raddoppi"))
    }

    func testAHighLineRecoveredByARetryPasses() {
        var s = Script()
        s.enqueue(1.0, "Raddoppi. Totale 21."); s.start(1.0, "Raddoppi. Totale 21.")
        s.add(1.01, "q.retry", ["text": .string("Raddoppi. Totale 21."), "delay": .number(0.4), "reason": .string("unsuccessful")])
        s.start(1.45, "Raddoppi. Totale 21.")
        s.end(3.2, "Raddoppi. Totale 21.", dur: 1.75)
        XCTAssertTrue(failures(s, .highLineDelivered).isEmpty)
        XCTAssertTrue(failures(s, .retryRecovers).isEmpty)
        let metrics = TraceRules.check(s.trace).metrics
        XCTAssertEqual(metrics.retries, 1)
        XCTAssertEqual(metrics.linesRecoveredByRetry, 1)
        XCTAssertEqual(metrics.highLatencyMax, 0.45, accuracy: 0.001, "latency must include the drop the line survived")
    }

    func testAHighLineStuckInTheQueueFails() {
        var s = Script()
        s.enqueue(1.0, "Le tue carte: asso, re.")
        s.add(50.0, "a.play")     // the recording went on for 49 s and the line never started
        XCTAssertEqual(failures(s, .highLineDelivered).count, 1)
    }

    func testALineStillInFlightWhenTheRecordingStopsIsNotAFailure() {
        var s = Script()
        s.enqueue(1.0, "Le tue carte: asso, re."); s.start(1.0, "Le tue carte: asso, re.")
        s.add(2.0, "a.play")      // the test left the table a second later
        XCTAssertTrue(failures(s, .highLineDelivered).isEmpty)
    }

    /// Two identical lines (the dealer shows a three in two different rounds) are
    /// resolved in order: the first one dying must not be hidden by the second.
    func testIdenticalLinesAreMatchedInOrder() {
        var s = Script()
        s.enqueue(1.0, "Banco: tre."); s.start(1.0, "Banco: tre."); s.end(1.01, "Banco: tre.", ok: false, dur: 0)
        s.spoken(20.0, "Banco: tre.")
        XCTAssertEqual(failures(s, .highLineDelivered).count, 1)
        XCTAssertEqual(TraceRules.check(s.trace).metrics.linesSpoken["high"], 1)
    }

    /// A trace from before the queue recorded `spokenOK` (the August device
    /// traces): the ledger must find the dead line from the durations alone.
    func testALineThatFinishedImplausiblyFastIsDeadEvenIfTheQueueDidNotSaySo() {
        var s = Script()
        s.enqueue(1.0, "Dividi. Ora hai 4 mani."); s.start(1.0, "Dividi. Ora hai 4 mani.")
        s.add(1.02, "q.speak.end", ["text": .string("Dividi. Ora hai 4 mani."), "prio": .string("high"),
                                    "actualDur": .number(0.004), "estDur": .number(2.1)])   // no spokenOK at all
        XCTAssertEqual(failures(s, .highLineDelivered).count, 1)
    }

    /// With nobody listening a line "finishes" at once and that is correct: it must
    /// not be mistaken for a line VoiceOver dropped.
    func testAnInstantFinishWithVoiceOverOffIsNotADeadLine() {
        var s = Script()
        s.add(1.0, "q.enqueue", ["text": .string("Banco: tre."), "prio": .string("high"), "voRunning": .bool(false)])
        s.add(1.0, "q.speak.start", ["text": .string("Banco: tre."), "prio": .string("high"), "voRunning": .bool(false)])
        s.add(1.001, "q.speak.end", ["text": .string("Banco: tre."), "prio": .string("high"),
                                     "actualDur": .number(0.0005), "estDur": .number(1.27), "spokenOK": .bool(true)])
        XCTAssertTrue(failures(s, .highLineDelivered).isEmpty)
    }

    // MARK: - line-died-unspoken (lower priorities are reported, not failed)

    func testALineCutShortIsToldApartFromOneDiscardedAtZeroSeconds() {
        // Two ways of dying, two causes: spoken over after it began (a focus
        // re-landing), or never begun because VoiceOver was busy.
        var s = Script()
        s.enqueue(1.0, "lo Studente pesca dal tallone.", "medium"); s.start(1.0, "lo Studente pesca dal tallone.", "medium")
        s.end(2.12, "lo Studente pesca dal tallone.", "medium", ok: false, dur: 1.12)
        s.enqueue(5.0, "giocatore 1 chiama", "low"); s.start(5.0, "giocatore 1 chiama", "low")
        s.end(5.01, "giocatore 1 chiama", "low", ok: false, dur: 0.01)
        let found = warnings(s, .lineDiedUnspoken).map(\.message)
        XCTAssertEqual(found.count, 2)
        XCTAssertTrue(found[0].contains("cut short after 1.12 s"), found[0])
        XCTAssertTrue(found[1].contains("discarded at zero seconds"), found[1])
        let metrics = TraceRules.check(s.trace, expectations: Expectations()).metrics
        XCTAssertEqual(metrics.linesDiedUnspoken, ["medium": 1, "low": 1])
        XCTAssertEqual(metrics.linesCutShort, ["medium": 1])
    }

    func testACutLineNamesTheFocusLandingThatSpokeOverIt() {
        // The table's first line, posted as the entry landing starts to read.
        var s = Script()
        s.add(13.90, "focus.screenChanged")
        s.enqueue(14.02, "Hai in mano 13 carte.", "medium"); s.start(14.02, "Hai in mano 13 carte.", "medium")
        s.end(14.83, "Hai in mano 13 carte.", "medium", ok: false, dur: 0.81)
        // A line cut with nothing in the trace to explain it: the cursor moved by itself.
        s.enqueue(60.65, "lo Studente pesca dal tallone.", "medium"); s.start(60.65, "lo Studente pesca dal tallone.", "medium")
        s.end(61.77, "lo Studente pesca dal tallone.", "medium", ok: false, dur: 1.12)
        let found = warnings(s, .lineDiedUnspoken).map(\.message)
        XCTAssertEqual(found.count, 2)
        XCTAssertTrue(found[0].contains("by a screen-changed focus landing posted 0.12 s before it started"), found[0])
        XCTAssertTrue(found[1].contains("with no focus landing in the trace"), found[1])
    }

    func testAMediumLineDroppedByVoiceOverIsReportedAsAWarning() {
        var s = Script()
        s.enqueue(1.0, "Flop: asso, re, dieci.", "medium"); s.start(1.0, "Flop: asso, re, dieci.", "medium")
        s.end(1.02, "Flop: asso, re, dieci.", "medium", ok: false, dur: 0)
        XCTAssertEqual(warnings(s, .lineDiedUnspoken).count, 1)
        XCTAssertTrue(failures(s, .highLineDelivered).isEmpty, "a medium line is not a HIGH failure")
        XCTAssertTrue(TraceRules.check(s.trace, expectations: Expectations()).passed,
                      "a line the app does not re-post by design is reported, not failed")
    }

    // MARK: - retry-recovers

    func testARetryThatIsNeverPostedAgainFails() {
        var s = Script()
        s.enqueue(1.0, "Hai vinto."); s.start(1.0, "Hai vinto.")
        s.add(1.01, "q.retry", ["text": .string("Hai vinto."), "delay": .number(0.4)])
        s.add(60.0, "a.play")     // a minute later the line has still not been posted again
        XCTAssertEqual(failures(s, .retryRecovers).count, 1)
    }

    /// The August split burst: re-posted again and again into a flooded VoiceOver
    /// until the retries ran out.
    func testALineRePostedUntilTheRetriesRunOutFails() {
        var s = Script()
        s.enqueue(1.0, "In tutto: meno 1000."); s.start(1.0, "In tutto: meno 1000.")
        for attempt in 0..<4 {
            s.add(1.01 + Double(attempt), "q.retry", ["text": .string("In tutto: meno 1000."), "delay": .number(0.4)])
            s.start(1.5 + Double(attempt), "In tutto: meno 1000.")
        }
        s.end(5.6, "In tutto: meno 1000.", ok: false, dur: 0)
        XCTAssertEqual(failures(s, .retryRecovers).count, 1)
        XCTAssertEqual(failures(s, .highLineDelivered).count, 1)
    }

    /// Leaving the table abandons its queue. That is the player's choice, not a loss.
    func testLinesStillWaitingWhenThePlayerLeavesTheTableAreNotFailures() {
        var s = Script()
        s.table(1.0)
        s.enqueue(5.0, "Il Novizio: doppia coppia, otto e sei.")
        s.enqueue(5.1, "hai perso la sessione")
        s.add(9.0, "nav.screen", ["screen": .string("casino:riverwood")])
        s.add(400.0, "a.play")    // the recording went on in another game
        XCTAssertTrue(failures(s, .highLineDelivered).isEmpty)
    }

    func testALineStuckLongBeforeThePlayerLeftIsStillAFailure() {
        var s = Script()
        s.table(1.0)
        s.enqueue(5.0, "Le tue carte: asso, re.")
        s.add(95.0, "nav.screen", ["screen": .string("casino:riverwood")])
        XCTAssertEqual(failures(s, .highLineDelivered).count, 1)
    }

    // MARK: - high-never-dropped

    func testDroppingOrFlushingAHighLineFails() {
        var s = Script()
        s.add(1.0, "q.drop", ["text": .string("A"), "prio": .string("high"), "reason": .string("queueBacklog")])
        s.add(2.0, "c.drop", ["text": .string("B"), "prio": .string("high"), "reason": .string("channelBudget")])
        s.add(3.0, "q.flush", ["text": .string("C"), "prio": .string("high"), "kept": .bool(false)])
        s.add(4.0, "c.flush", ["text": .string("D"), "prio": .string("high"), "kept": .bool(false)])
        XCTAssertEqual(failures(s, .highNeverDropped).count, 4)
    }

    func testDroppingChatterAndKeepingHighOnAFlushIsFine() {
        var s = Script()
        s.add(1.0, "q.drop", ["text": .string("giocatore 2 passa"), "prio": .string("low"), "reason": .string("channelBudget")])
        s.add(2.0, "c.drop", ["text": .string("giocatore 3 chiama"), "prio": .string("medium"), "reason": .string("channelBudget")])
        s.add(3.0, "q.flush", ["text": .string("Le tue carte"), "prio": .string("high"), "kept": .bool(true)])
        XCTAssertTrue(failures(s, .highNeverDropped).isEmpty)
    }

    // MARK: - game-advances

    func testALongSilenceAfterThePlayerActedIsAStall() {
        var s = Script()
        s.table(1.0)
        s.suspend(2.0, "turn")
        s.action(3.0, "hit")
        s.present(48.0, "playerActed(hit)")      // 45 s of nothing after an accepted press
        let found = failures(s, .gameAdvances)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found[0].message.contains("45.00"))
    }

    func testThePlayerTakingTheirTimeIsNotAStall() {
        var s = Script()
        s.table(1.0)
        s.present(1.5, "dealt")
        s.suspend(2.0, "turn")
        s.action(80.0, "stand")                  // the player thought for 78 s: their right
        s.present(80.1, "handSettled")
        XCTAssertTrue(failures(s, .gameAdvances).isEmpty)
    }

    func testTimeSpentInALobbyIsNotAStall() {
        var s = Script()
        s.add(1.0, "nav.screen", ["screen": .string("casino:riverwood")])
        s.add(120.0, "nav.screen", ["screen": .string("table:riverwood.table.blackjack")])
        s.present(121.0, "roundBegan")
        XCTAssertTrue(failures(s, .gameAdvances).isEmpty)
    }

    // MARK: - modal-opens-on-quiet-channel

    func testAWagerBoxOpeningOverSpeechFails() {
        var s = Script()
        s.suspend(5.0, "bet.open", ["channelOwes": .number(2.4), "listening": .bool(true),
                                    "queueQuiet": .bool(false), "conductorIdle": .bool(true)])
        XCTAssertEqual(failures(s, .modalOpensOnQuietChannel).count, 1)
    }

    func testAWagerBoxForASightedPlayerIsNotHeldToTheEar() {
        var s = Script()
        s.suspend(5.0, "bet.open", ["channelOwes": .number(2.4), "listening": .bool(false)])
        XCTAssertTrue(failures(s, .modalOpensOnQuietChannel).isEmpty)
    }

    // MARK: - focus-follows-deal

    /// The D-109 regression: the claim never fired, so no deal re-landed focus.
    func testADealWithoutAFocusLandingFails() {
        var s = Script()
        s.present(1.0, "dealt(handIndex: 0)")
        s.present(30.0, "dealt(handIndex: 0)")
        s.add(30.02, "focus.layoutChanged")
        var e = Expectations(); e.checksDealFocus = true
        let found = failures(s, .focusFollowsDeal, e)
        XCTAssertEqual(found.count, 1, "only the first deal lacked its landing")
        XCTAssertEqual(found[0].t, 1.0)
    }

    func testTheDealFocusRuleOnlyAppliesToBlackjack() {
        var s = Script(label: "run|texas|session|vo=1|mode=0")
        s.present(1.0, "dealt(handIndex: 0)")
        XCTAssertTrue(TraceRules.check(s.trace).findings.filter { $0.rule == Rule.focusFollowsDeal.rawValue }.isEmpty)
    }

    // MARK: - no-double-action / no-swallowed-press

    func testTwoActionsInsideABounceFail() {
        var s = Script()
        s.suspend(1.0, "turn")
        s.action(2.00, "hit")
        s.action(2.12, "hit")                    // 120 ms later, no new prompt between
        XCTAssertEqual(failures(s, .noDoubleAction).count, 1)
    }

    func testAQuickAnswerToANewPromptIsNotADoubleAction() {
        var s = Script()
        s.suspend(1.0, "turn"); s.action(2.00, "hit")
        s.suspend(2.10, "turn"); s.action(2.20, "stand")   // a fresh decision was offered in between
        XCTAssertTrue(failures(s, .noDoubleAction).isEmpty)
    }

    func testARefusedPressInAnOrdinarySessionFails() {
        var s = Script()
        s.action(2.0, "hit", accepted: false)
        XCTAssertEqual(failures(s, .noSwallowedPress).count, 1)
    }

    func testARefusedPressIsExpectedWhenTheRunPressesTwiceOnPurpose() {
        var s = Script(label: "run|blackjack|doublePress|vo=1|mode=0")
        s.suspend(1.0, "turn"); s.action(2.0, "hit"); s.action(2.1, "hit", accepted: false)
        let verdict = TraceRules.check(s.trace)
        XCTAssertTrue(verdict.findings.filter { $0.rule == Rule.noSwallowedPress.rawValue }.isEmpty)
        XCTAssertTrue(verdict.findings.filter { $0.rule == Rule.noDoubleAction.rawValue }.isEmpty,
                      "the second press was refused, so only one action was accepted")
        XCTAssertEqual(verdict.metrics.actionsRefused, 1)
    }

    // MARK: - focus-never-cuts-high-line

    /// The D-096 defect: the next wager box lands focus in the middle of the line
    /// that explains the round.
    func testAScreenChangedInsideAHighLineFails() {
        var s = Script()
        s.enqueue(10.0, "Il banco: 19. Perdi 20."); s.start(10.0, "Il banco: 19. Perdi 20.")
        s.add(11.0, "focus.screenChanged")
        s.end(12.8, "Il banco: 19. Perdi 20.", dur: 2.8)
        XCTAssertEqual(failures(s, .focusNeverCutsHighLine).count, 1)
    }

    func testAScreenChangedThePlayerAskedForMayInterrupt() {
        var s = Script()
        s.enqueue(10.0, "Il banco: 19. Perdi 20."); s.start(10.0, "Il banco: 19. Perdi 20.")
        s.add(11.0, "nav.screen", ["screen": .string("casino:riverwood")])
        s.add(11.02, "focus.screenChanged")
        s.end(12.8, "Il banco: 19. Perdi 20.", dur: 2.8)
        XCTAssertTrue(failures(s, .focusNeverCutsHighLine).isEmpty)
    }

    /// The box of Piazza is opened by the player, like the raise box: in a tutorial with no
    /// clips the keeper's "press Piazza" is a line, and pressing Piazza during it is the very
    /// thing it asks for (D-160).
    func testTheBoxOfPiazzaIsAScreenThePlayerAskedFor() {
        var s = Script(label: "run|tutorialmachiavelli|lesson|vo=0|mode=1")
        s.enqueue(10.0, "Per calare, premi Piazza."); s.start(10.0, "Per calare, premi Piazza.")
        s.suspend(11.0, "piazzaBox")
        s.add(11.02, "focus.screenChanged")
        s.end(12.8, "Per calare, premi Piazza.", dur: 2.8)
        XCTAssertTrue(failures(s, .focusNeverCutsHighLine).isEmpty)
        // …and a box the APP opens by itself still may not: the exchange box of the Draw.
        var own = Script(label: "run|draw|session|vo=0|mode=1")
        own.enqueue(10.0, "Fase di scambio."); own.start(10.0, "Fase di scambio.")
        own.suspend(11.0, "drawBox")
        own.add(11.02, "focus.screenChanged")
        own.end(12.8, "Fase di scambio.", dur: 2.8)
        XCTAssertEqual(failures(own, .focusNeverCutsHighLine).count, 1)
    }

    func testAScreenChangedAfterTheLineIsFine() {
        var s = Script()
        s.spoken(10.0, "Il banco: 19. Perdi 20.", dur: 2.8)
        s.add(16.4, "focus.screenChanged")
        XCTAssertTrue(failures(s, .focusNeverCutsHighLine).isEmpty)
    }

    // MARK: - events-wait-for-the-ear

    /// One event over the tail of a line: the bounded wait doing its job. Reported.
    func testAnEventPresentedOverOutstandingSpeechIsReported() {
        var s = Script()
        s.enqueue(4.0, "Il banco: 19. Perdi 20."); s.start(4.0, "Il banco: 19. Perdi 20.")
        s.present(5.0, "handBegan")                       // 1.8 s of the line still to come
        s.end(6.8, "Il banco: 19. Perdi 20.", dur: 2.8)
        XCTAssertEqual(warnings(s, .eventsWaitForTheEar).count, 1)
        XCTAssertTrue(failures(s, .eventsWaitForTheEar).isEmpty)
    }

    /// The app's own estimate counts a whole line until it ends; the rule must use
    /// what was REALLY left. 80 ms before a line's end is not "over speech".
    func testAnEventAtTheVeryEndOfALineIsNotOverSpeech() {
        var s = Script()
        s.enqueue(4.0, "Banco: cinque."); s.start(4.0, "Banco: cinque.")
        s.present(5.45, "handTurnBegan", owes: 2.96)      // the app's estimate says 2.96 s
        s.end(5.53, "Banco: cinque.", dur: 1.53)
        XCTAssertTrue(warnings(s, .eventsWaitForTheEar).isEmpty)
    }

    /// The August defect: with iOS VoiceOver on and the app's mode off, the game
    /// never waited at all. When it is the rule, it is a failure.
    func testTheGameNotWaitingForTheEarAtAllFails() {
        var s = Script()
        for hand in 0..<6 {
            let base = Double(hand) * 10
            s.enqueue(base, "riga \(hand)"); s.start(base, "riga \(hand)")
            s.present(base + 0.5, "playerActed")          // 5.5 s still outstanding, every time
            s.end(base + 6.0, "riga \(hand)", dur: 6.0)
        }
        XCTAssertEqual(failures(s, .eventsWaitForTheEar).count, 1)
    }

    func testASightedPlayerIsNeverPaced() {
        var s = Script()
        s.enqueue(4.0, "Il banco: 19. Perdi 20."); s.start(4.0, "Il banco: 19. Perdi 20.")
        s.present(5.0, "handBegan", voRunning: false)
        s.end(6.8, "Il banco: 19. Perdi 20.", dur: 2.8)
        XCTAssertTrue(warnings(s, .eventsWaitForTheEar).isEmpty)
    }

    func testThePlayerActingOverSpeechIsNotTheGameFailingToWait() {
        // The turn is open while a line is still being said, and the player presses:
        // the event that presents THEIR action is theirs, not the game running ahead.
        var s = Script()
        s.enqueue(10.0, "lo Studente rilancia a cento.", "medium"); s.start(10.0, "lo Studente rilancia a cento.", "medium")
        s.action(11.0, "call")
        s.present(11.05, "playerActed(seatID: 0, action: call)")
        s.end(12.6, "lo Studente rilancia a cento.", "medium", dur: 2.6)
        XCTAssertTrue(warnings(s, .eventsWaitForTheEar).isEmpty)
        // The same event with no press before it IS the game running ahead.
        var t = Script()
        t.enqueue(10.0, "lo Studente rilancia a cento.", "medium"); t.start(10.0, "lo Studente rilancia a cento.", "medium")
        t.present(11.05, "playerActed(seatID: 2, action: call)")
        t.end(12.6, "lo Studente rilancia a cento.", "medium", dur: 2.6)
        XCTAssertEqual(warnings(t, .eventsWaitForTheEar).count, 1)
    }

    // MARK: - lone-line-dropped-by-budget

    /// Since D-117 the budget never drops the only line owed: one that does is a
    /// regression, and fails the run.
    func testALineDroppedWithNothingElseToSayFails() {
        // Machiavelli, as recorded before the fix: the opponent's meld is dropped on
        // arrival, the channel empty, because its own estimate is above the budget.
        var s = Script()
        s.add(5.818, "c.say", ["reason": .string("opp-meld"), "prio": .string("medium"), "channelOwes": .number(0)])
        s.add(5.818, "c.drop", ["reason": .string("opp-meld"), "prio": .string("medium"), "budget": .number(6),
                                 "channelOwes": .number(0),
                                 "text": .string("lo Studente cala scala di picche dal due al quattro.")])
        let found = failures(s, .loneLineDropped)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found[0].message.contains("scala di picche"), found[0].message)
    }

    /// The same defect with another line still being said: the dropped one was the only
    /// one WAITING, so nothing was made room for. `backlog` tells it apart.
    func testALineDroppedWhileAnotherFinishesIsStillALoneDrop() {
        var s = Script()
        s.add(40.0, "c.drop", ["reason": .string("pot"), "prio": .string("medium"), "budget": .number(6),
                                "channelOwes": .number(1.7), "backlog": .number(0),
                                "text": .string("ha vinto il Professore con doppia coppia, assi e re, kicker dieci")])
        XCTAssertEqual(failures(s, .loneLineDropped).count, 1)
    }

    func testALineShedUnderRealBacklogIsNotALoneDrop() {
        // The budget doing its job: something else is still waiting after the drop.
        var s = Script()
        s.add(40.0, "c.drop", ["reason": .string("opp-action"), "prio": .string("low"), "budget": .number(6),
                                "channelOwes": .number(7.1), "backlog": .number(5.4),
                                "text": .string("giocatore 2 chiama")])
        XCTAssertTrue(failures(s, .loneLineDropped).isEmpty)
    }

    // MARK: - run-is-not-vacuous

    func testAnEmptyRunDoesNotPassBySayingNothing() {
        let s = Script()
        let verdict = TraceRules.check(s.trace, expectations: .from(BenchLabel("run|blackjack|session|vo=1|mode=0")))
        XCTAssertFalse(verdict.passed)
        XCTAssertEqual(verdict.failures.filter { $0.rule == Rule.runIsNotVacuous.rawValue }.count, 4,
                       "the missing actions, the unused channel, the missing speech and the missing HIGH line must each be named")
    }

    /// An opponent's move at Machiavelli is HIGH since D-120: the turn comes back only once
    /// it has been said. A session in which every one of them died is a failure there too —
    /// it used to be merely reported, because the table narrated at MEDIUM only.
    func testAMachiavelliSessionThatLostEveryOpponentMoveFails() {
        func session(ok: Bool) -> Verdict {
            var s = Script()
            s.add(0.0, "session.begin", ["label": .string("run|machiavelli|session|vo=1|mode=0")])
            for t in [10.0, 20.0, 30.0] {
                let card = "Hai pescato: \(Int(t)) di picche."       // the player's own, first (D-126)
                s.action(t, "submit")
                s.present(t + 0.1, "privateDraw(seatID: 0, card: …)")
                s.add(t + 0.1, "c.say", ["reason": .string("own-draw"), "prio": .string("high"), "synthesis": .string(card)])
                s.spoken(t + 0.1, card)
                s.enqueue(t + 1.5, "lo Studente pesca dal tallone."); s.start(t + 1.5, "lo Studente pesca dal tallone.")
                s.end(t + 2.6, "lo Studente pesca dal tallone.", ok: ok, dur: 1.1)
            }
            return TraceRules.check(s.trace, expectations: .from(BenchLabel("run|machiavelli|session|vo=1|mode=0")))
        }
        XCTAssertTrue(session(ok: true).passed, "\(session(ok: true).failures.map(\.message))")
        XCTAssertFalse(session(ok: false).passed)
    }

    // MARK: - clip-waits-for-the-landing (D-128)

    /// A table's entry: the landing on the stack, and the croupier's first clip at `clipAt`.
    private func entry(clipAt: Double, movedAt: Double? = nil) -> Script {
        var s = Script(label: "run|texas|session|vo=1|mode=0")
        s.add(13.69, "focus.screenChanged")
        s.add(14.46, "focus.landed", ["text": .string("il tuo stack: 1000 fiches"), "ours": .bool(true), "estDur": .number(2.25)])
        if let movedAt { s.add(movedAt, "focus.landed", ["text": .string("Fold"), "ours": .bool(false), "estDur": .number(0.78)]) }
        s.add(clipAt, "c.lead.start", ["id": .string("vo_it_hand_start"), "reason": .string("hand-start")])
        return s
    }

    /// As every poker table did until December 2026: the clip a tenth of a second after the
    /// landing is asked for, then VoiceOver reading the stack on top of it.
    func testAClipThatStartsBeforeTheLandingArrivesFails() {
        let found = failures(entry(clipAt: 13.80), .clipWaitsForTheLanding)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found[0].message.contains("vo_it_hand_start"), found[0].message)
    }

    func testAClipThatStartsWhileTheElementIsBeingReadFails() {
        XCTAssertEqual(failures(entry(clipAt: 15.5), .clipWaitsForTheLanding).count, 1)
    }

    func testAClipAfterTheReadingRaisesNothing() {
        XCTAssertTrue(failures(entry(clipAt: 17.3), .clipWaitsForTheLanding).isEmpty)
    }

    /// The player swiped away from what was being read: the reading ended there.
    func testAClipAfterThePlayerHasMovedOnRaisesNothing() {
        XCTAssertTrue(failures(entry(clipAt: 16.0, movedAt: 15.1), .clipWaitsForTheLanding).isEmpty)
    }

    // MARK: - colour-never-over-a-promised-line (D-133)

    private func colourClip(_ s: inout Script, _ id: String, from: Double, to: Double) {
        s.add(from, "c.lead.start", ["id": .string(id), "cat": .string("botVoice"), "reason": .string("bot-colour")])
        s.add(to, "c.lead.end", ["id": .string(id), "elapsed": .number(to - from)])
    }

    /// The player's own cards are being said and an opponent grunts over them.
    func testAColourOverAPromisedLineBeingSaidFails() {
        var s = Script(label: "run|texas|session|vo=1|mode=0")
        s.add(10.0, "c.say", ["prio": .string("high"), "synthesis": .string("le tue carte: asso e re"), "reason": .string("hero-cards")])
        s.enqueue(10.0, "le tue carte: asso e re"); s.start(10.0, "le tue carte: asso e re")
        colourClip(&s, "vob_rock_grunt_01", from: 10.5, to: 11.0)
        s.end(12.0, "le tue carte: asso e re", dur: 2.0)
        let found = failures(s, .colourNeverOverAPromisedLine)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found[0].message.contains("being said"), found[0].message)
    }

    /// The promised line was handed to the channel first, and waited while the colour played.
    func testAColourInFrontOfAWaitingPromisedLineFails() {
        var s = Script(label: "run|texas|session|vo=1|mode=0")
        s.add(20.0, "c.say", ["prio": .string("high"), "synthesis": .string("giocatore 3 rilancia a 80"), "reason": .string("opp-action")])
        colourClip(&s, "vob_aggressor_chuckle_01", from: 20.1, to: 21.4)
        s.enqueue(21.4, "giocatore 3 rilancia a 80"); s.start(21.4, "giocatore 3 rilancia a 80")
        s.end(23.0, "giocatore 3 rilancia a 80", dur: 1.6)
        let found = failures(s, .colourNeverOverAPromisedLine)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found[0].message.contains("waiting"), found[0].message)
    }

    /// The croupier's "your turn" is a promised clip with no line: the colour may not play over it.
    func testAColourOverThePromisedTurnClipFails() {
        var s = Script(label: "run|texas|session|vo=1|mode=0")
        s.add(30.0, "c.say", ["prio": .string("high"), "lead": .string("vo_it_your_turn"), "synthesis": .string(""), "reason": .string("your-turn")])
        s.add(30.0, "c.lead.start", ["id": .string("vo_it_your_turn"), "cat": .string("croupier")])
        colourClip(&s, "vob_sky_aggressor_tsk_01", from: 31.0, to: 31.4)
        s.add(33.0, "c.lead.end", ["id": .string("vo_it_your_turn"), "elapsed": .number(3.0)])
        XCTAssertEqual(failures(s, .colourNeverOverAPromisedLine).count, 1)
    }

    /// The healthy shapes: the colour at the start of a bot's thinking pause, before an
    /// ordinary attribution; the reaction after the pot conclusion, before the next hand.
    func testColourBetweenLinesRaisesNothing() {
        var s = Script(label: "run|texas|session|vo=1|mode=0")
        colourClip(&s, "vob_rock_grunt_02", from: 40.0, to: 40.53)
        s.add(40.55, "c.say", ["prio": .string("low"), "synthesis": .string("giocatore 2 chiama"), "reason": .string("opp-action")])
        s.spoken(40.55, "giocatore 2 chiama", "low", dur: 1.4)
        s.add(45.0, "c.say", ["prio": .string("high"), "synthesis": .string("hai vinto il piatto"), "reason": .string("pot")])
        s.spoken(45.0, "hai vinto il piatto", dur: 1.5)
        colourClip(&s, "vob_aggressor_chuckle_01", from: 46.6, to: 47.9)
        s.add(48.0, "c.say", ["prio": .string("high"), "synthesis": .string("le tue carte: nove e fante"), "reason": .string("hero-cards")])
        s.spoken(48.0, "le tue carte: nove e fante", dur: 3.0)
        XCTAssertTrue(failures(s, .colourNeverOverAPromisedLine).isEmpty)
    }

    /// A promised croupier clip whose file is not in the bundle never plays: it is not
    /// waiting for anything, and the colour after it is not in front of it. (The Draw's
    /// `vo_it_pass_and_out` on the bench, December 2026.)
    func testAPromisedClipWithoutItsFileWaitsForNothing() {
        var s = Script(label: "run|draw|session|vo=1|mode=0")
        s.add(40.0, "c.say", ["prio": .string("high"), "lead": .string("vo_it_pass_and_out"), "synthesis": .string(""), "reason": .string("passed-in")])
        colourClip(&s, "vob_rock_hmm_01", from: 90.0, to: 90.7)
        XCTAssertTrue(failures(s, .colourNeverOverAPromisedLine).isEmpty)
    }

    /// A run launched to play the colour that played none proves nothing.
    func testAColourRunWithoutColourFails() {
        var s = Script(label: "run|texas|colour|vo=1|mode=0")
        let e = Expectations.from(BenchLabel("run|texas|colour|vo=1|mode=0"))
        s.spoken(10, "le tue carte: asso e re")
        XCTAssertEqual(failures(s, .colourNeverOverAPromisedLine, e).count, 1)
        colourClip(&s, "vob_rock_grunt_01", from: 13.0, to: 13.5)
        XCTAssertTrue(failures(s, .colourNeverOverAPromisedLine, e).isEmpty)
    }

    // MARK: - landing-never-cuts-a-line

    /// The roulette result as the bench recorded it: the felt is claimed at the instant of
    /// the result, the cursor arrives 0.77 s later and cuts the line, the queue re-posts it.
    func testTheAppsOwnLandingCuttingALineFails() {
        var s = Script(label: "run|roulette|session|vo=1|mode=0")
        s.add(48.69, "focus.layoutChanged")
        s.enqueue(48.70, "Esce il 12, rosso."); s.start(48.70, "Esce il 12, rosso.")
        s.add(49.46, "focus.landed", ["text": .string("Esce il 12, rosso."), "ours": .bool(true)])
        s.add(49.47, "q.retry", ["text": .string("Esce il 12, rosso."), "prio": .string("high"), "airtime": .number(0.77)])
        let found = failures(s, .landingNeverCutsALine)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found[0].message.contains("re-posted"), found[0].message)
    }

    /// A lesser line dies of the same cause without being re-posted: it counts all the more.
    func testALesserLineCutByTheAppsLandingFailsToo() {
        var s = Script(label: "run|draw|session|vo=1|mode=0")
        s.enqueue(13.74, "tutti versano l'ante", "medium"); s.start(13.74, "tutti versano l'ante", "medium")
        s.add(14.50, "focus.landed", ["text": .string("il tuo stack: 2000 fiches"), "ours": .bool(true)])
        s.end(14.50, "tutti versano l'ante", "medium", ok: false, dur: 0.76)
        XCTAssertEqual(failures(s, .landingNeverCutsALine).count, 1)
    }

    /// The order the fix puts them in: the landing is read, then the line is said.
    func testALineSaidAfterTheLandingHasBeenReadRaisesNothing() {
        var s = Script(label: "run|draw|session|vo=1|mode=0")
        s.add(13.69, "focus.screenChanged")
        s.enqueue(13.74, "tutti versano l'ante", "medium")
        s.add(14.46, "focus.landed", ["text": .string("il tuo stack: 2000 fiches"), "ours": .bool(true)])
        s.start(17.3, "tutti versano l'ante", "medium"); s.end(18.9, "tutti versano l'ante", "medium", dur: 1.6)
        XCTAssertTrue(failures(s, .landingNeverCutsALine).isEmpty)
    }

    /// The PLAYER may talk over the app: they swiped away, or they opened the raise box.
    func testALineCutByThePlayerIsNotTheAppTalkingOverItself() {
        var swiped = Script(label: "run|stud|session|vo=1|mode=0")
        swiped.enqueue(40.0, "A te la parola."); swiped.start(40.0, "A te la parola.")
        swiped.add(40.38, "focus.landed", ["text": .string("Cek"), "ours": .bool(false)])
        swiped.add(40.38, "q.retry", ["text": .string("A te la parola."), "prio": .string("high"), "airtime": .number(0.38)])
        XCTAssertTrue(failures(swiped, .landingNeverCutsALine).isEmpty)

        var opened = Script(label: "run|stud|session|vo=1|mode=0")
        opened.enqueue(40.0, "A te la parola."); opened.start(40.0, "A te la parola.")
        opened.suspend(40.1, "raiseBox"); opened.add(40.1, "focus.screenChanged")
        opened.add(40.87, "focus.landed", ["text": .string("Reis, 60 fiches"), "ours": .bool(true)])
        opened.add(40.88, "q.retry", ["text": .string("A te la parola."), "prio": .string("high"), "airtime": .number(0.88)])
        XCTAssertTrue(failures(opened, .landingNeverCutsALine).isEmpty)

        var piazza = Script(label: "run|machiavelli|session|vo=1|mode=0")
        piazza.enqueue(40.0, "A te la mossa."); piazza.start(40.0, "A te la mossa.")
        piazza.suspend(40.1, "piazzaBox"); piazza.add(40.1, "focus.screenChanged")
        piazza.add(40.87, "focus.landed", ["text": .string("Nessuna carta selezionata"), "ours": .bool(true)])
        piazza.add(40.88, "q.retry", ["text": .string("A te la mossa."), "prio": .string("high"), "airtime": .number(0.88)])
        XCTAssertTrue(failures(piazza, .landingNeverCutsALine).isEmpty)
    }

    /// A trace from before D-122 has no arrivals in it: the rule cannot judge it and says so
    /// by saying nothing, instead of guessing.
    func testAnOlderTraceWithoutArrivalsIsLeftAlone() {
        var s = Script(label: "run|roulette|session|vo=1|mode=0")
        s.add(48.69, "focus.layoutChanged")
        s.enqueue(48.70, "Esce il 12, rosso."); s.start(48.70, "Esce il 12, rosso.")
        s.add(49.47, "q.retry", ["text": .string("Esce il 12, rosso."), "prio": .string("high"), "airtime": .number(0.77)])
        XCTAssertTrue(failures(s, .landingNeverCutsALine).isEmpty)
    }

    /// A Machiavelli session in which the app never used the spoken channel at all is an
    /// empty run, and fails for that and nothing else.
    func testAMachiavelliSessionThatNeverUsedTheSpokenChannelFails() {
        var s = Script()
        s.add(0.0, "session.begin", ["label": .string("run|machiavelli|session|vo=1|mode=0")])
        s.action(10, "submit"); s.action(20, "submit")
        let verdict = TraceRules.check(s.trace, expectations: .from(BenchLabel("run|machiavelli|session|vo=1|mode=0")))
        XCTAssertEqual(Set(verdict.failures.map(\.rule)), [Rule.runIsNotVacuous.rawValue])
    }

    /// The quick-wager scenario exists for the first half second after the box opens. Its
    /// first version pressed five seconds late and passed: now a run that was not quick is
    /// vacuous, and says so.
    func testAQuickWagerRunThatWasNotQuickIsVacuous() {
        func run(confirmedAfter delay: Double) -> Verdict {
            var s = Script(label: "run|blackjack|quickWager|vo=1|mode=0")
            for t in [10.0, 40.0, 70.0] {
                s.suspend(t, "bet.open"); s.action(t + delay, "confirmBet")
                s.add(t + delay + 0.05, "focus.layoutChanged")
                s.spoken(t + delay + 4, "Banco: \(Int(t)).")
            }
            return TraceRules.check(s.trace)
        }
        XCTAssertTrue(run(confirmedAfter: 0.31).passed, "\(run(confirmedAfter: 0.31).failures.map(\.message))")
        XCTAssertEqual(run(confirmedAfter: 5.5).failures.map(\.rule), [Rule.runIsNotVacuous.rawValue])
    }

    /// A session that spoke, but got no HIGH line through, is a failure at any table.
    func testAtAPokerTableASessionWithNoHighLineSpokenStillFails() {
        var s = Script()
        s.add(0.0, "session.begin", ["label": .string("run|texas|session|vo=1|mode=0")])
        s.action(10, "call"); s.action(20, "call")
        s.spoken(11, "giocatore 1 chiama", "low")
        let verdict = TraceRules.check(s.trace, expectations: .from(BenchLabel("run|texas|session|vo=1|mode=0")))
        XCTAssertTrue(verdict.failures.contains { $0.rule == Rule.runIsNotVacuous.rawValue && $0.message.contains("HIGH") })
    }

    func testTimestampsGoingBackwardsAreRejected() {
        var s = Script()
        s.add(5.0, "a.play"); s.add(4.0, "a.play")
        XCTAssertEqual(failures(s, .runIsNotVacuous).count, 1)
    }

    // MARK: - Machiavelli: the card, the reply, the turn (D-126)

    /// A turn as it must be heard. Each part can be moved or left out to break it.
    private func machiavelliTurn(cardSaid: Bool = true, cardPrio: String = "high",
                                 replyClipAt: Double = 12.6, turnAt: Double = 18.0) -> Script {
        var s = Script(label: "run|machiavelli|session|vo=1|mode=0")
        let card = "Hai pescato: donna di cuori.", reply = "lo Studente cala tris di assi."
        s.table(5)
        s.suspend(8, "turn")
        s.action(10, "submit"); s.action(10.4, "submit", accepted: false)
        s.present(10.5, "playerDrew(seatID: 0, stockCount: 77)")
        s.present(10.51, "privateDraw(seatID: 0, card: Q♥)")
        if cardSaid {
            s.add(10.52, "c.say", ["reason": .string("own-draw"), "prio": .string(cardPrio), "synthesis": .string(card)])
            s.spoken(10.53, card, cardPrio, dur: 2.0)              // heard until 12.53
        }
        s.present(12.55, "turnEnded(seatID: 0)")
        s.add(min(12.56, replyClipAt - 0.01), "c.say", ["reason": .string("opp-meld"), "prio": .string("high"), "synthesis": .string(reply)])
        s.add(replyClipAt, "c.lead.start", ["reason": .string("opp-meld"), "id": .string("vo_it_clock_meld")])
        s.spoken(15.0, reply, dur: 2.5)                            // heard until 17.5
        s.add(min(17.6, turnAt - 0.01), "c.say", ["reason": .string("your-turn"), "prio": .string("high"), "fallback": .string("A te la mossa.")])
        s.add(turnAt, "c.lead.start", ["reason": .string("your-turn"), "id": .string("vo_it_clock_your_turn")])
        return s
    }

    func testTheCardThenTheReplyThenTheTurnIsTheRightOrder() {
        XCTAssertEqual(failures(machiavelliTurn(), .drawnCardComesFirst), [])
    }

    /// What the table did before D-126: the hand grew in silence.
    func testADrawnCardThatIsNeverAnnouncedFails() {
        XCTAssertEqual(failures(machiavelliTurn(cardSaid: false), .drawnCardComesFirst).count, 1)
    }

    func testADrawnCardThatCouldBeLostFails() {
        XCTAssertEqual(failures(machiavelliTurn(cardPrio: "medium"), .drawnCardComesFirst).count, 1)
    }

    func testAnOpponentHeardOverTheDrawnCardFails() {
        let found = failures(machiavelliTurn(replyClipAt: 11.2), .drawnCardComesFirst)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found.first?.message.contains("lo Studente") ?? false)
    }

    func testATurnThatComesBackOverTheReplyFails() {
        let found = failures(machiavelliTurn(turnAt: 16.0), .drawnCardComesFirst)
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(found.first?.message.contains("the turn came back") ?? false)
    }

    /// From one draw to the next there can be more than one turn: the player lays and passes,
    /// and what the opponent does THEN did not lead to the turn the draw closed. The tutorial
    /// is the plain case (D-160): one draw, and four more moves of the Studente after it.
    func testAnOpponentsMoveInALaterTurnIsNotWhatLedToTheFirstOne() {
        var s = machiavelliTurn()
        let later = "lo Studente cala poker di nove."
        s.suspend(18.5, "turn")
        s.action(40, "submit")                                     // the player has laid, and passes: no draw
        s.present(40.5, "tableChanged(seatID: 0)")
        s.present(41.0, "tableChanged(seatID: 1)")
        s.add(41.01, "c.say", ["reason": .string("opp-meld"), "prio": .string("high"), "synthesis": .string(later)])
        s.spoken(41.1, later, dur: 2.5)                            // heard until 43.6: long after the first turn came back
        s.add(43.7, "c.say", ["reason": .string("your-turn"), "prio": .string("high"), "fallback": .string("A te la mossa.")])
        s.add(43.8, "c.lead.start", ["reason": .string("your-turn"), "id": .string("vo_it_clock_your_turn")])
        XCTAssertEqual(failures(s, .drawnCardComesFirst), [])
    }

    /// Standing up while the card is being said is the player's choice, not a fault.
    func testATableLeftWhileTheCardIsBeingSaidIsNotJudged() {
        var s = Script(label: "run|machiavelli|session|vo=1|mode=0")
        s.table(5)
        s.present(10.51, "privateDraw(seatID: 0, card: Q♥)")
        s.add(10.52, "c.say", ["reason": .string("own-draw"), "prio": .string("high"), "synthesis": .string("Hai pescato: donna di cuori.")])
        s.enqueue(10.53, "Hai pescato: donna di cuori."); s.start(10.53, "Hai pescato: donna di cuori.")
        s.add(11.0, "nav.screen", ["screen": .string("casino:clocktower")])
        XCTAssertEqual(failures(s, .drawnCardComesFirst), [])
    }

    // MARK: - Reading the file

    func testParsesTheRecordersJSONLinesAndSurvivesATornLastLine() {
        let text = """
        {"k":"session.begin","seq":1,"t":0.001,"label":"r1|blackjack|session|vo=1|mode=0","system":"27.0","voiceOverRunning":true}
        {"k":"q.enqueue","seq":2,"t":1.5,"text":"Banco: tre.","prio":"high","pending":0,"speaking":false,"voRunning":true}
        {"k":"q.speak.end","seq":3,"t":2.7,"text":"Banco: tre.","prio":"high","actualDur":1.2,"estDur":1.27,"spokenOK":true}
        {"k":"q.speak.st
        """
        let (trace, malformed) = Trace.parse(text)
        XCTAssertEqual(malformed, 1)
        XCTAssertEqual(trace.records.count, 3)
        XCTAssertEqual(trace.system, "27.0")
        XCTAssertEqual(BenchLabel(trace.label)?.game, "blackjack")
        XCTAssertEqual(trace.records[1].bool("voRunning"), true, "true must stay a boolean, not become 1")
        XCTAssertEqual(trace.records[1].number("pending"), 0, "0 must stay a number, not become false")
        XCTAssertEqual(trace.records[2].number("actualDur"), 1.2)
    }

    func testABenchLabelRoundTripsAndAPlainSessionLabelIsNotOne() {
        let label = BenchLabel(runID: "20261211-1", game: "stud", scenario: "session", voiceOver: true, appMode: false)
        XCTAssertEqual(BenchLabel(label.text), label)
        XCTAssertNil(BenchLabel("session"), "a real play session has no bench label and gets the defaults")
    }
}
