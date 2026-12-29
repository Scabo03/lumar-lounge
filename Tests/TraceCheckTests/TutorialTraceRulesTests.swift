// TutorialTraceRulesTests.swift
// =====================================================================
// The trace judge's rules for the tutorials (D-139, D-140, D-150), each proven both ways: on
// a trace that must trip it and on one that must not. A rule that cannot fail is not a check.

import XCTest
@testable import TraceCheck

/// A tutorial's trace, written record by record.
private struct Lesson {
    private(set) var records: [TraceRecord] = []
    private var seq = 0

    init(label: String = "run|tutorialtexas|lesson|vo=1|mode=0") {
        add(0, "session.begin", ["label": .string(label), "system": .string("27.0")])
        add(0.1, "nav.screen", ["screen": .string("table:riverwood.table.classic")])
    }

    mutating func add(_ t: Double, _ kind: String, _ fields: [String: TraceValue] = [:]) {
        seq += 1
        records.append(TraceRecord(seq: seq, t: t, kind: kind, fields: fields))
    }

    mutating func step(_ t: Double, _ id: String, _ kind: String = "premi") {
        add(t, "t.step", ["step": .string(id), "kind": .string(kind)])
    }
    /// A phrase asked for at `asked`, sounding as a clip from `start` to `end`.
    mutating func phrase(_ key: String, asked: Double? = nil, from start: Double, to end: Double, clip: Bool = true) {
        add(asked ?? start, "c.say", ["reason": .string("tutorial"), "prio": .string("high")])
        add(start, "t.phrase.start", ["key": .string(key), "clip": .string(clip ? "tut_rw_\(key)" : ""), "duration": .number(end - start)])
        add(end, "t.phrase.end", ["key": .string(key), "current": .bool(true)])
    }
    mutating func line(_ text: String, from start: Double, to end: Double, prio: String = "high") {
        add(start, "q.enqueue", ["text": .string(text), "prio": .string(prio), "voRunning": .bool(true)])
        add(start, "q.speak.start", ["text": .string(text), "prio": .string(prio), "voRunning": .bool(true)])
        add(end, "q.speak.end", ["text": .string(text), "prio": .string(prio), "spokenOK": .bool(true),
                                 "actualDur": .number(end - start), "estDur": .number(end - start)])
    }
    mutating func cursor(_ t: Double, on text: String, readFor: Double = 1.5, ours: Bool = false) {
        add(t, "focus.landed", ["text": .string(text), "ours": .bool(ours), "estDur": .number(readFor)])
    }
    mutating func repetition(_ t: Double, _ step: String, _ which: String) {
        add(t, "t.repeat", ["step": .string(step), "which": .string(which)])
    }

    var trace: Trace {
        Trace(label: records.first?.string("label") ?? "session", system: "27.0", records: records.sorted { $0.t < $1.t })
    }
}

final class TutorialTraceRulesTests: XCTestCase {

    private func failures(_ lesson: Lesson, _ rule: Rule, _ e: Expectations = Expectations()) -> [Finding] {
        TraceRules.check(lesson.trace, expectations: e).findings.filter { $0.rule == rule.rawValue && $0.severity == .failure }
    }
    private func warnings(_ lesson: Lesson, _ rule: Rule) -> [Finding] {
        TraceRules.check(lesson.trace, expectations: Expectations()).findings.filter { $0.rule == rule.rawValue && $0.severity == .warning }
    }

    // MARK: - nothing-over-the-croupier

    func testALineThatStartsOverAPhraseFails() {
        var s = Lesson()
        s.phrase("t18.main", from: 10, to: 18)
        s.line("giocatore 2 chiama", from: 13, to: 14.4)
        XCTAssertEqual(failures(s, .nothingOverTheCroupier).count, 1)
    }

    func testALandingTheAppAsksForOverAPhraseFails() {
        var s = Lesson()
        s.phrase("t39.main", from: 10, to: 16)
        s.add(12, "focus.screenChanged")
        XCTAssertEqual(failures(s, .nothingOverTheCroupier).count, 1)
    }

    func testLinesBeforeAndAfterAPhraseRaiseNothing() {
        var s = Lesson()
        s.line("le tue carte: re di picche, donna di picche", from: 5, to: 8)
        s.phrase("t15.main", from: 8.3, to: 14)
        s.line("giocatore 1 foulda", from: 14.2, to: 15.5)
        XCTAssertTrue(failures(s, .nothingOverTheCroupier).isEmpty)
    }

    func testThePlayerMovingTheCursorOverAPhraseIsReportedNotFailed() {
        var s = Lesson()
        s.phrase("t05.main", from: 10, to: 16)
        s.cursor(12, on: "Il Sasso, 1000 fiches")
        XCTAssertTrue(failures(s, .nothingOverTheCroupier).isEmpty)
        XCTAssertEqual(warnings(s, .nothingOverTheCroupier).count, 1)
    }

    func testWhatTheRightMoveSetsOffInsideTheFadeIsNotOverThePhrase() {
        // The player presses Raise in the middle of the phrase: it is hushed, and the box opens.
        var s = Lesson()
        s.phrase("t38.main", from: 10, to: 13.15)
        s.add(13.0, "focus.screenChanged")
        XCTAssertTrue(failures(s, .nothingOverTheCroupier).isEmpty)
    }

    func testAPhraseSaidByVoiceOverIsJudgedAsALine() {
        // No clip: the phrase is itself a line of the queue, and cannot be "over" itself.
        var s = Lesson()
        s.phrase("t01.main", from: 10, to: 16, clip: false)
        s.line("Benvenuto al Riverwood.", from: 10, to: 16)
        XCTAssertTrue(failures(s, .nothingOverTheCroupier).isEmpty)
    }

    // MARK: - phrase-waits-for-the-voice

    func testAPhraseThatBeginsOverALineFails() {
        var s = Lesson()
        s.line("giocatore 3 passa", from: 10, to: 12)
        s.phrase("t23.main", from: 11, to: 17)
        XCTAssertEqual(failures(s, .phraseWaitsForTheVoice).count, 1)
    }

    func testAPhraseThatBeginsWhileVoiceOverReadsTheElementFails() {
        var s = Lesson()
        s.cursor(10, on: "Pot di 0 fiches", readFor: 1.9)
        s.phrase("t12.main", from: 10.4, to: 16)
        XCTAssertEqual(failures(s, .phraseWaitsForTheVoice).count, 1)
    }

    func testAPhraseAfterTheLineAndAfterTheReadingRaisesNothing() {
        var s = Lesson()
        s.line("giocatore 3 passa", from: 8, to: 9.5)
        s.cursor(10, on: "Pot di 0 fiches", readFor: 1.9)
        s.phrase("t12.main", from: 12.0, to: 18)
        XCTAssertTrue(failures(s, .phraseWaitsForTheVoice).isEmpty)
    }

    func testAPhraseThatHasWaitedToTheCapStartsAnyway() {
        // A player who keeps swiping: after ten seconds the phrase starts over the reading.
        var s = Lesson()
        s.cursor(19.8, on: "Il Novizio, 1000 fiches", readFor: 2)
        s.phrase("t20.main", asked: 10, from: 20.1, to: 26)
        XCTAssertTrue(failures(s, .phraseWaitsForTheVoice).isEmpty)
    }

    // MARK: - repeat-waits-for-stillness

    func testARepetitionWhileThePlayerIsExploringFails() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.phrase("t18.main", from: 1, to: 8)
        for t in stride(from: 9.0, through: 19, by: 2) { s.cursor(t, on: "elemento", readFor: 1) }
        s.repetition(22, "T18", "first")
        XCTAssertEqual(failures(s, .repeatWaitsForStillness).count, 1)
    }

    func testARepetitionAfterStillnessRaisesNothing() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.phrase("t18.main", from: 1, to: 8)
        s.cursor(9, on: "col 40", readFor: 1)
        s.repetition(22.2, "T18", "first")
        s.repetition(44.5, "T18", "second")
        XCTAssertTrue(failures(s, .repeatWaitsForStillness).isEmpty)
    }

    func testARepetitionThatWasAskedForNeedsNoStillness() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.cursor(50, on: "fohld", readFor: 1)
        s.add(51, "t.refused", ["step": .string("T18"), "control": .string("action.fold")])
        s.repetition(51, "T18", "asked")
        XCTAssertTrue(failures(s, .repeatWaitsForStillness).isEmpty)
    }

    // MARK: - repeats-are-finite

    func testAThirdRepetitionFails() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.repetition(13, "T18", "first"); s.repetition(31, "T18", "second"); s.repetition(60, "T18", "second")
        XCTAssertEqual(failures(s, .repeatsAreFinite).count, 1)
    }

    func testASecondAskedRepetitionFails() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.repetition(50, "T18", "asked"); s.repetition(70, "T18", "asked")
        XCTAssertEqual(failures(s, .repeatsAreFinite).count, 1)
    }

    func testTwoRepetitionsAStepAndOneAskedForRaiseNothing() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.repetition(13, "T18", "first"); s.repetition(31, "T18", "second"); s.repetition(50, "T18", "asked")
        s.step(60, "T23")
        s.repetition(73, "T23", "first"); s.repetition(91, "T23", "second")
        XCTAssertTrue(failures(s, .repeatsAreFinite).isEmpty)
    }

    // MARK: - dimmed-never-acts

    func testADimmedControlThatActsFails() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.add(10, "t.refused", ["step": .string("T18"), "control": .string("action.fold")])
        s.add(10.05, "ui.action", ["name": .string("input"), "accepted": .bool(true)])
        XCTAssertEqual(failures(s, .dimmedNeverActs).count, 1)
    }

    func testADimmedControlThatClosesTheStepFails() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.add(10, "t.refused", ["step": .string("T18"), "control": .string("action.fold")])
        s.add(10.01, "t.advance", ["step": .string("T18"), "why": .string("press"), "last": .string("false")])
        XCTAssertEqual(failures(s, .dimmedNeverActs).count, 1)
    }

    func testADimmedControlFollowedLaterByTheRightOneRaisesNothing() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.add(10, "t.refused", ["step": .string("T18"), "control": .string("action.fold")])
        s.add(13, "ui.action", ["name": .string("input"), "accepted": .bool(true)])
        s.add(13, "t.advance", ["step": .string("T18"), "why": .string("press"), "last": .string("false")])
        XCTAssertTrue(failures(s, .dimmedNeverActs).isEmpty)
    }

    // MARK: - reason-answers-its-press

    func testAReasonHandedOverForAClosedStepFails() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.add(13, "t.advance", ["step": .string("T18"), "why": .string("press"), "last": .string("false")])
        s.add(14, "t.reason", ["step": .string("T18"), "text": .string("Non fouldare: restare è gratis.")])
        XCTAssertEqual(failures(s, .reasonAnswersItsPress).count, 1)
    }

    func testASecondReasonBehindOneNotYetSaidFails() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.add(10, "t.reason", ["step": .string("T18"), "text": .string("Non fouldare: restare è gratis.")])
        s.add(12, "t.reason", ["step": .string("T18"), "text": .string("Non rilanciare: non adesso.")])
        XCTAssertEqual(failures(s, .reasonAnswersItsPress).count, 1)
    }

    func testOneReasonAfterAnotherHasBeenSaidRaisesNothing() {
        var s = Lesson()
        s.step(0.5, "T18")
        s.add(10, "t.reason", ["step": .string("T18"), "text": .string("Non fouldare: restare è gratis.")])
        s.line("Non fouldare: restare è gratis.", from: 10, to: 13)
        s.add(15, "t.reason", ["step": .string("T18"), "text": .string("Non rilanciare: non adesso.")])
        s.line("Non rilanciare: non adesso.", from: 15, to: 18)
        s.add(19, "t.advance", ["step": .string("T18"), "why": .string("press"), "last": .string("false")])
        s.step(19, "T19")
        s.add(30, "t.reason", ["step": .string("T19"), "text": .string("Non fouldare: restare è gratis.")])
        XCTAssertTrue(failures(s, .reasonAnswersItsPress).isEmpty)
    }

    // MARK: - A tutorial that was meant to be played through

    func testALessonThatNeverReachesItsEndIsVacuous() {
        var s = Lesson()
        for index in 0..<12 { s.step(Double(index), "T\(index)") }
        let found = failures(s, .runIsNotVacuous, Expectations.from(BenchLabel("run|tutorialtexas|lesson|vo=1|mode=0")))
        XCTAssertTrue(found.contains { $0.message.contains("step(s) of the tutorial began") })
        XCTAssertTrue(found.contains { $0.message.contains("never reached its end") })
        XCTAssertTrue(found.contains { $0.message.contains("dimmed control(s) were pressed") })
    }

    func testAnIdleRunWithoutItsRepetitionsIsVacuous() {
        var s = Lesson(label: "run|tutorialtexas|idle|vo=1|mode=0")
        s.step(1, "T02", "scegli")
        s.repetition(14, "T02", "first")
        let found = failures(s, .runIsNotVacuous, Expectations.from(BenchLabel("run|tutorialtexas|idle|vo=1|mode=0")))
        XCTAssertTrue(found.contains { $0.message.contains("repeated himself 1 time(s)") })
        XCTAssertTrue(found.contains { $0.message.contains("never went silent") })
    }

    func testAnIdleRunWithBothRepetitionsAndTheSilenceIsNotVacuous() {
        var s = Lesson(label: "run|tutorialtexas|idle|vo=1|mode=0")
        s.step(1, "T02", "scegli")
        s.repetition(14, "T02", "first"); s.repetition(34, "T02", "second")
        s.add(40, "t.silent", ["step": .string("T02")])
        let found = failures(s, .runIsNotVacuous, Expectations.from(BenchLabel("run|tutorialtexas|idle|vo=1|mode=0")))
        XCTAssertTrue(found.isEmpty, "\(found.map(\.message))")
    }

    func testWaitingForThePlayerInATutorialIsNotAStall() {
        // The croupier has spoken and gone silent: a minute of nothing is the player's time.
        var s = Lesson()
        s.step(1, "T11", "trova")
        s.phrase("t11.main", from: 2, to: 6)
        s.add(6, "ui.suspend", ["kind": .string("tutorial"), "step": .string("T11")])
        s.phrase("t12.main", from: 80, to: 86)
        XCTAssertTrue(failures(s, .gameAdvances).isEmpty)
    }
}
