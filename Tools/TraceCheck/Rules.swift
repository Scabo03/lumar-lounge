// Rules.swift
// =====================================================================
// The invariants of the spoken channel, the consumer loop and the focus
// landing, stated as checks over a diagnostic trace (D-114).
//
// Until now these could only be judged by the player's ear on the phone. Each
// rule below turns one of those judgements into something a machine can decide
// from the record of what actually happened — with real timestamps, not with an
// assumption about what the code would do.
//
// The rules are PURE functions of a trace. They know nothing about how the
// trace was produced, so the same rules judge a simulator run, a phone run, and
// a trace recorded while the player was simply playing.

import Foundation

public enum Severity: String, Sendable, Comparable {
    case info, warning, failure
    private var rank: Int { self == .info ? 0 : (self == .warning ? 1 : 2) }
    public static func < (a: Severity, b: Severity) -> Bool { a.rank < b.rank }
}

public struct Finding: Sendable, Equatable {
    public let severity: Severity
    /// Stable rule identifier (see `Rule`).
    public let rule: String
    public let message: String
    /// Trace time the finding refers to, when it has one.
    public let t: Double?

    public init(_ severity: Severity, _ rule: Rule, _ message: String, t: Double? = nil) {
        self.severity = severity; self.rule = rule.rawValue; self.message = message; self.t = t
    }
}

/// The rule identifiers. The raw value is what reports and tests cite.
public enum Rule: String, Sendable, CaseIterable {
    /// A HIGH line — the player's own cards, turn or result — was enqueued and
    /// never actually spoken (D-085, D-108).
    case highLineDelivered = "high-line-delivered"
    /// A line VoiceOver dropped "died at zero seconds": it was reported finished
    /// without being spoken (D-108).
    case lineDiedUnspoken = "line-died-unspoken"
    /// A re-posted line was posted again and did arrive (D-108).
    case retryRecovers = "retry-recovers"
    /// Nothing HIGH is ever dropped or flushed, by any stage (D-085, D-106).
    case highNeverDropped = "high-never-dropped"
    /// The game never stops on its own: outside the player's own thinking time
    /// there is no long silence in the record (D-106).
    case gameAdvances = "game-advances"
    /// A box the APP opens (the blackjack wager) opens on a quiet channel, so its
    /// focus landing cannot cut the line that explains the round (D-096, D-098).
    case modalOpensOnQuietChannel = "modal-opens-on-quiet-channel"
    /// At blackjack every deal re-lands VoiceOver focus (D-110).
    case focusFollowsDeal = "focus-follows-deal"
    /// Two presses inside a finger bounce never both act (D-106).
    case noDoubleAction = "no-double-action"
    /// In an ordinary session no legitimate press is refused (D-106).
    case noSwallowedPress = "no-swallowed-press"
    /// A `.screenChanged` posted by the app never lands on top of a HIGH line that
    /// is still being spoken (D-096).
    case focusNeverCutsHighLine = "focus-never-cuts-high-line"
    /// While someone is listening the next event is not presented over narration
    /// still owed for the previous one (D-108).
    case eventsWaitForTheEar = "events-wait-for-the-ear"
    /// The trace is a real run and not an empty one that passes by saying nothing.
    case runIsNotVacuous = "run-is-not-vacuous"
    /// The budget sheds backlog; it must not silence a line that had nothing ahead of it.
    case loneLineDropped = "lone-line-dropped-by-budget"
    /// The app never talks over itself: no line is cut because the app moved VoiceOver's
    /// cursor while it was being said (D-122).
    case landingNeverCutsALine = "landing-never-cuts-a-line"
    /// Nor does the croupier talk over it: no clip starts while VoiceOver is still to read,
    /// or is reading, the element the app has put under its cursor (D-128).
    case clipWaitsForTheLanding = "clip-waits-for-the-landing"
    /// At Machiavelli the card the player drew is heard first, then what the opponents did,
    /// then the turn coming back (D-120, D-126).
    case drawnCardComesFirst = "drawn-card-comes-first"
    /// An opponent's colour sound never shares the channel with a promised line: from the
    /// moment a HIGH line is handed to the channel until it has been said, no colour plays
    /// (D-133).
    case colourNeverOverAPromisedLine = "colour-never-over-a-promised-line"
    /// A line that has been said is not said again: no re-post on somebody else's finish,
    /// and no third hearing (D-137).
    case saidLineIsNotRepeated = "said-line-is-not-repeated"
    /// In a tutorial nothing talks over the croupier: while one of his phrases is sounding no
    /// line of the queue starts and the app asks for no landing of the cursor (D-140).
    case nothingOverTheCroupier = "nothing-over-the-croupier"
    /// A phrase of the croupier does not begin while a line is being said, or while VoiceOver
    /// is still reading the element its cursor has just arrived on — unless it had waited
    /// as long as anything is ever made to wait (D-140).
    case phraseWaitsForTheVoice = "phrase-waits-for-the-voice"
    /// A repetition comes only after stillness: not while the player is moving the cursor
    /// from element to element (D-139).
    case repeatWaitsForStillness = "repeat-waits-for-stillness"
    /// Two repetitions a step, then silence: the croupier never nags (D-139).
    case repeatsAreFinite = "repeats-are-finite"
    /// A dimmed control never acts: after it is pressed nothing is accepted and no step
    /// closes (D-139).
    case dimmedNeverActs = "dimmed-never-acts"
    /// The reason a dimmed control gives answers the press it follows: one reason at a time
    /// is on its way to the player's ear, and none is handed over for a step that is already
    /// closed (D-150).
    case reasonAnswersItsPress = "reason-answers-its-press"
}

/// What a run is expected to contain. A rule that needs a threshold takes it
/// from here, so a test can state its expectations and the defaults stay honest
/// for a trace nobody labelled.
public struct Expectations: Sendable, Equatable {
    /// Longest silence tolerated while the app — not the player — holds the
    /// initiative. Above a Machiavelli bot's longest deliberation plus its line.
    public var stallLimit: Double = 30
    /// Seconds of speech the channel may still owe when an app-opened box appears.
    public var quietTolerance: Double = 0.30
    /// Seconds within which a deal must be followed by a focus re-landing.
    public var focusLandingWindow: Double = 0.6
    /// The finger-bounce window of the input belt (`InputReadiness.defaultSettle`).
    public var bounceWindow: Double = 0.35
    /// Seconds of speech still outstanding tolerated when the next event is presented.
    public var presentOverSpeechTolerance: Double = 1.0
    /// Share of presented events allowed to land over outstanding speech before it
    /// counts as the game not waiting for the ear at all.
    public var presentOverSpeechShare: Double = 0.20
    /// A line still unresolved this long after being enqueued is stuck.
    public var deliveryDeadline: Double = 30
    /// Minimum accepted player actions for the run to count as a real session.
    public var minAcceptedActions: Int = 0
    /// Minimum HIGH lines that must have been spoken.
    public var minHighLinesSpoken: Int = 0
    /// Minimum lines of ANY priority that must have been spoken.
    public var minLinesSpoken: Int = 0
    /// Minimum lines the app must have handed to the queue: the channel was used.
    public var minLinesEnqueued: Int = 0
    /// The run presses twice on purpose, so refusals are expected, not a defect.
    public var expectsRefusals: Bool = false
    /// The run plays blackjack, so `focusFollowsDeal` applies.
    public var checksDealFocus: Bool = false
    /// Minimum blackjack wagers confirmed within half a second of their box opening.
    public var minQuickWagers: Int = 0
    /// Minimum cards the player must have drawn at Machiavelli.
    public var minOwnDraws: Int = 0
    /// Minimum opponents' colour sounds that must have played: the run was launched to
    /// put the colour on the channel (`-benchColour always`, D-133).
    public var minColourClips: Int = 0
    /// Minimum live values the raise box must have said: the run was launched to put a line
    /// behind a burst of them (`-benchRaiseBurst`, D-137).
    public var minLiveValues: Int = 0
    /// Minimum steps of a tutorial that must have begun (D-150).
    public var minTutorialSteps: Int = 0
    /// The run must have gone through a whole tutorial, to its last step.
    public var tutorialIsFinished: Bool = false
    /// Minimum unasked repetitions the croupier must have made, and whether he must then
    /// have gone silent: the run was launched to leave him waiting.
    public var minRepeats: Int = 0
    public var expectsSilence: Bool = false
    /// Minimum dimmed controls that must have been pressed and refused.
    public var minRefusedControls: Int = 0
    /// Stillness, in seconds, before the first and before the second repetition — a little
    /// under the tutorial's own twelve and eighteen, to leave the clock some slack.
    public var firstRepeatStillness: Double = 11.0
    public var secondRepeatStillness: Double = 17.0
    /// How long anything is ever made to wait for the voice (`AnnouncementQueue.longestHold`).
    public var longestHold: Double = 10.0

    public init() {}

    /// The expectations a bench label implies.
    public static func from(_ label: BenchLabel?) -> Expectations {
        var e = Expectations()
        guard let label else { return e }
        e.checksDealFocus = label.game == "blackjack"
        // Every Machiavelli scenario draws: without a draw the order rule has nothing to judge.
        if label.game == "machiavelli" { e.minOwnDraws = 1 }
        switch label.scenario {
        case "colour":
            // A session in which every colour moment sounds (D-133): the same promises as a
            // session, and at least one colour, or the rule had nothing to judge.
            e.minAcceptedActions = 2
            e.minLinesEnqueued = 1
            e.minLinesSpoken = 1
            e.minHighLinesSpoken = 1
            e.minColourClips = 1
        case "session":
            e.minAcceptedActions = 2
            e.minLinesEnqueued = 1
            // A threshold may only rest on what the app PROMISES. It promises that a
            // HIGH line arrives (it is re-posted until it does, D-108); it promises
            // nothing for the lower priorities, which VoiceOver may drop and the app
            // lets go — that loss is REPORTED (see `line-died-unspoken`), not turned into
            // a verdict that would flip from run to run. Every table must get a HIGH line
            // through: at Machiavelli too, since an opponent's move is one (D-120).
            e.minLinesSpoken = 1
            e.minHighLinesSpoken = 1
        case "raiseBurst":
            // The scenario exists for the line posted while iOS still owes the finish of the
            // last amount (D-137): the promises of a session, and at least one whole burst.
            e.minAcceptedActions = 1
            e.minLinesEnqueued = 1
            e.minHighLinesSpoken = 1
            e.minLiveValues = 8
        case "doublePress":
            e.expectsRefusals = true
            e.minAcceptedActions = 1
        case "quickWager":
            // The scenario exists for the race of the first half second (D-122). A run whose
            // confirmations came later proves nothing, however green.
            e.minQuickWagers = 3
            e.minHighLinesSpoken = 3
        case "lesson":
            // A whole tutorial, from the offer to the exit (D-150): every step begun, the last
            // one reached, the dimmed controls pressed on the way and refused, and the table
            // heard — its own lines are all promised there.
            e.minTutorialSteps = 40
            e.tutorialIsFinished = true
            e.minAcceptedActions = 3
            e.minRefusedControls = 6
            e.expectsRefusals = true
            e.minHighLinesSpoken = 3
        case "idle":
            // The run leaves the croupier waiting: both repetitions, then silence.
            e.minTutorialSteps = 1
            e.minRepeats = 2
            e.expectsSilence = true
            e.stallLimit = 60
        case "explore":
            // The run keeps the cursor moving: the rule about stillness has something to judge.
            e.minTutorialSteps = 1
        default:
            break
        }
        // Roulette has one committing action per spin and no card of the player's
        // own to announce; its result line is the HIGH line.
        return e
    }
}

public struct Verdict: Sendable {
    public let label: String
    public let findings: [Finding]
    public let metrics: Metrics

    public var failures: [Finding] { findings.filter { $0.severity == .failure } }
    public var warnings: [Finding] { findings.filter { $0.severity == .warning } }
    public var passed: Bool { failures.isEmpty }
}

public enum TraceRules {

    /// The `ui.suspend` kinds during which the PLAYER holds the initiative: the app
    /// is waiting for a decision, so silence there is not a stall.
    static let humanSuspensions: Set<String> = ["turn", "bet.open", "drawBox", "raiseBox", "piazzaBox", "betSlip", "tutorial"]

    /// The boxes the PLAYER opens with a press of their own — the raise box of the poker
    /// tables, the box of Piazza at the Machiavelli. The landing such a box causes is theirs:
    /// they chose to move on, whatever was being said (D-160 for the second).
    static let boxesThePlayerOpens: Set<String> = ["raiseBox", "piazzaBox"]

    public static func check(_ trace: Trace, expectations: Expectations? = nil) -> Verdict {
        let label = BenchLabel(trace.label)
        let e = expectations ?? Expectations.from(label)
        var findings: [Finding] = []
        let lines = LineLedger(trace.records)

        findings += highLineDelivered(lines, trace: trace, e)
        findings += lineDiedUnspoken(lines, trace.records)
        findings += retryRecovers(lines, trace: trace, e)
        findings += highNeverDropped(trace.records)
        findings += gameAdvances(trace.records, e)
        findings += modalOpensOnQuietChannel(trace.records, e)
        if e.checksDealFocus { findings += focusFollowsDeal(trace.records, e) }
        findings += noDoubleAction(trace.records, e)
        if !e.expectsRefusals { findings += noSwallowedPress(trace.records) }
        findings += focusNeverCutsHighLine(lines, trace.records)
        findings += eventsWaitForTheEar(lines, trace.records, e)
        findings += runIsNotVacuous(trace, lines, e)
        findings += loneLineDropped(trace.records)
        findings += landingNeverCutsALine(trace.records)
        findings += clipWaitsForTheLanding(trace.records)
        findings += drawnCardComesFirst(lines, trace.records)
        findings += colourNeverOverAPromisedLine(lines, trace.records, e)
        findings += saidLineIsNotRepeated(trace.records)
        findings += nothingOverTheCroupier(trace.records)
        findings += phraseWaitsForTheVoice(trace.records, e)
        findings += repeatWaitsForStillness(trace.records, e)
        findings += repeatsAreFinite(trace.records)
        findings += dimmedNeverActs(trace.records)
        findings += reasonAnswersItsPress(trace.records)

        return Verdict(label: trace.label, findings: findings, metrics: Metrics(trace: trace, lines: lines))
    }

    // MARK: - The spoken channel

    static func highLineDelivered(_ ledger: LineLedger, trace: Trace, _ e: Expectations) -> [Finding] {
        let end = trace.records.last?.t ?? 0
        var out: [Finding] = []
        for line in ledger.lines where line.priority == "high" {
            switch line.fate {
            case .spoken:
                continue
            case .diedUnspoken:
                out.append(Finding(.failure, .highLineDelivered,
                    "HIGH line never spoken, retries exhausted (\(line.retries) retries): «\(line.text)»", t: line.enqueuedAt))
            case .dropped(let reason):
                out.append(Finding(.failure, .highLineDelivered,
                    "HIGH line dropped (\(reason)): «\(line.text)»", t: line.enqueuedAt))
            case .open:
                // Still in flight when the recording stopped. Only a failure if it
                // had been waiting longer than any honest narration takes.
                if end - line.enqueuedAt > e.deliveryDeadline {
                    out.append(Finding(.failure, .highLineDelivered,
                        "HIGH line stuck for \(fmt(end - line.enqueuedAt)) s without being spoken: «\(line.text)»", t: line.enqueuedAt))
                }
            case .abandoned(let at):
                // The player left the table with the line still waiting. That is
                // their right — unless it had already been stuck far too long.
                if at - line.enqueuedAt > e.deliveryDeadline {
                    out.append(Finding(.failure, .highLineDelivered,
                        "HIGH line waited \(fmt(at - line.enqueuedAt)) s unspoken before the player left the table: «\(line.text)»", t: line.enqueuedAt))
                }
            }
        }
        return out
    }

    /// Lines VoiceOver reported finished without speaking. For a HIGH line this is
    /// already a failure above; here the lower priorities are REPORTED, because the
    /// app does not re-post them by design (D-108) and the player still lost them.
    static func lineDiedUnspoken(_ ledger: LineLedger, _ records: [TraceRecord] = []) -> [Finding] {
        let landings = records.filter { $0.kind == "focus.screenChanged" || $0.kind == "focus.layoutChanged" }
        let arrivals = records.filter { $0.kind == "focus.landed" }
        return ledger.lines.compactMap { line in
            guard line.priority != "high", case .diedUnspoken = line.fate else { return nil }
            var how: String
            if line.wasCutShort, let airtime = line.diedAfter {
                // Begun, then spoken over: the player heard its opening words only.
                let whole = line.estimatedDuration.map { " of about \(fmt($0)) s" } ?? ""
                how = "cut short after \(fmt(airtime)) s\(whole)"
                // WHAT spoke over it. A focus landing the app posted just before, or
                // during, the line reads an element and takes the voice. If the trace
                // holds none, VoiceOver moved by itself: the element under its cursor
                // went away (a subtree that is not stable).
                if let start = line.startedAt, let end = line.endedAt,
                   let landing = landings.last(where: { $0.t >= start - 1.0 && $0.t <= end }) {
                    let kind = landing.kind == "focus.screenChanged" ? "screen-changed" : "layout-changed"
                    how += landing.t <= start
                        ? " by a \(kind) focus landing posted \(fmt(start - landing.t)) s before it started"
                        : " by a \(kind) focus landing posted \(fmt(landing.t - start)) s into it"
                } else if let end = line.endedAt, let arrival = arrivals.first(where: { abs($0.t - end) <= 0.2 }) {
                    // Recorded since D-122: where the cursor went. The app did not ask for it.
                    how += " when the cursor moved to «\(String((arrival.string("text") ?? "").prefix(40)))», which the app had not asked for"
                } else {
                    how += " with no focus landing in the trace (VoiceOver moved on its own)"
                }
            } else {
                // Never begun: iOS discarded the post because VoiceOver was busy.
                how = "discarded at zero seconds"
            }
            return Finding(.warning, .lineDiedUnspoken,
                "\(line.priority.uppercased()) line \(how) and not re-posted: «\(line.text)»", t: line.enqueuedAt)
        }
    }

    /// "The lines that matter are re-posted and really do arrive" (D-108). A line
    /// VoiceOver dropped must end in one of two ways: spoken, or — if it is not
    /// HIGH — given up on purpose. What it must never do is vanish: be scheduled
    /// for a re-post that does not happen, or be re-posted until the retries run out.
    static func retryRecovers(_ ledger: LineLedger, trace: Trace, _ e: Expectations) -> [Finding] {
        let end = trace.records.last?.t ?? 0
        var out: [Finding] = []
        for line in ledger.lines where line.retries > 0 {
            switch line.fate {
            case .spoken, .dropped, .abandoned:
                continue
            case .diedUnspoken:
                out.append(Finding(.failure, .retryRecovers,
                    "re-posted \(line.retries) time(s) and still never spoken: «\(line.text)»", t: line.enqueuedAt))
            case .open:
                let since = line.lastRetryAt ?? line.enqueuedAt
                if end - since > e.deliveryDeadline {
                    out.append(Finding(.failure, .retryRecovers,
                        "scheduled for a re-post \(fmt(end - since)) s before the recording ended and never posted again: «\(line.text)»", t: since))
                }
            }
        }
        return out
    }

    static func highNeverDropped(_ records: [TraceRecord]) -> [Finding] {
        records.compactMap { record in
            guard record.string("prio") == "high" else { return nil }
            switch record.kind {
            case "q.drop", "c.drop":
                return Finding(.failure, .highNeverDropped,
                    "\(record.kind): a HIGH line was dropped (\(record.string("reason") ?? "?")): «\(record.string("text") ?? "")»", t: record.t)
            case "q.flush", "c.flush":
                guard record.bool("kept") == false else { return nil }
                return Finding(.failure, .highNeverDropped,
                    "\(record.kind): a HIGH line was flushed: «\(record.string("text") ?? "")»", t: record.t)
            default:
                return nil
            }
        }
    }

    // MARK: - The game keeps moving

    static func gameAdvances(_ records: [TraceRecord], _ e: Expectations) -> [Finding] {
        // Only records the GAME produces count as signs of life, and only while a
        // table is on screen: the time a player spends in a lobby is not a stall.
        let alive: Set<String> = ["ui.present", "ui.suspend", "ui.action", "q.speak.start", "q.speak.end",
                                  "c.lead.start", "c.lead.end", "c.say", "q.enqueue", "q.retry", "a.play",
                                  "t.step", "t.phrase.start", "t.phrase.end", "t.repeat", "t.refused"]
        var out: [Finding] = []
        var atTable = false
        var waitingOnPlayer = false
        var last: TraceRecord?

        for record in records {
            if record.kind == "nav.screen" {
                atTable = (record.string("screen") ?? "").hasPrefix("table:")
                waitingOnPlayer = false
                last = atTable ? record : nil
                continue
            }
            guard atTable, alive.contains(record.kind) else { continue }

            if let previous = last, !waitingOnPlayer, record.t - previous.t > e.stallLimit {
                out.append(Finding(.failure, .gameAdvances,
                    "the game produced nothing for \(fmt(record.t - previous.t)) s after \(previous.kind) "
                    + "(\(describe(previous))) while the player was not being asked to act", t: previous.t))
            }

            if record.kind == "ui.suspend", let kind = record.string("kind"), humanSuspensions.contains(kind) {
                waitingOnPlayer = true
            } else if record.kind == "ui.action", record.bool("accepted") == true {
                waitingOnPlayer = false
            } else if record.kind == "ui.present" {
                // Something was presented: whatever was waiting on the player has
                // been resolved (they acted, or left the table).
                waitingOnPlayer = false
            }
            last = record
        }
        return out
    }

    static func modalOpensOnQuietChannel(_ records: [TraceRecord], _ e: Expectations) -> [Finding] {
        records.compactMap { record in
            guard record.kind == "ui.suspend", record.string("kind") == "bet.open",
                  record.bool("listening") == true else { return nil }
            let owes = record.number("channelOwes") ?? 0
            let quiet = (record.bool("queueQuiet") ?? true) && (record.bool("conductorIdle") ?? true)
            guard owes > e.quietTolerance || !quiet else { return nil }
            return Finding(.failure, .modalOpensOnQuietChannel,
                "the wager box opened while the channel still owed \(fmt(owes)) s of speech "
                + "(queueQuiet=\(record.bool("queueQuiet") ?? true), conductorIdle=\(record.bool("conductorIdle") ?? true))", t: record.t)
        }
    }

    static func focusFollowsDeal(_ records: [TraceRecord], _ e: Expectations) -> [Finding] {
        var out: [Finding] = []
        for (index, record) in records.enumerated()
        where record.kind == "ui.present" && (record.string("event") ?? "").hasPrefix("dealt") {
            let landed = records[(index + 1)...]
                .prefix { $0.t - record.t <= e.focusLandingWindow }
                .contains { $0.kind == "focus.layoutChanged" }
            if !landed {
                out.append(Finding(.failure, .focusFollowsDeal,
                    "a hand was dealt and VoiceOver focus was not re-landed within \(fmt(e.focusLandingWindow)) s", t: record.t))
            }
        }
        return out
    }

    // MARK: - Input

    static func noDoubleAction(_ records: [TraceRecord], _ e: Expectations) -> [Finding] {
        var out: [Finding] = []
        var previous: TraceRecord?
        for record in records {
            // A fresh decision offered to the player closes the bounce question: the
            // next press, however soon, answers a NEW prompt.
            if record.kind == "ui.suspend" { previous = nil; continue }
            guard record.kind == "ui.action", record.bool("accepted") == true else { continue }
            if let previous, record.t - previous.t < e.bounceWindow {
                out.append(Finding(.failure, .noDoubleAction,
                    "two actions accepted \(fmt((record.t - previous.t) * 1000)) ms apart with no new prompt between them "
                    + "(\(previous.string("name") ?? "?") then \(record.string("name") ?? "?"))", t: record.t))
            }
            previous = record
        }
        return out
    }

    static func noSwallowedPress(_ records: [TraceRecord]) -> [Finding] {
        records.compactMap { record in
            guard record.kind == "ui.action", record.bool("accepted") == false else { return nil }
            return Finding(.failure, .noSwallowedPress,
                "a press was refused in an ordinary session (\(record.string("name") ?? "?"); "
                + "shown=\(record.bool("shown").map(String.init) ?? "n/a"), settled=\(record.bool("settled").map(String.init) ?? "n/a"))", t: record.t)
        }
    }

    // MARK: - Focus and rhythm

    static func focusNeverCutsHighLine(_ ledger: LineLedger, _ records: [TraceRecord]) -> [Finding] {
        var out: [Finding] = []
        for record in records where record.kind == "focus.screenChanged" {
            // A screen the PLAYER asked for (navigating, or opening the raise box or the
            // box of Piazza) may interrupt: they chose to move on. Only an interruption the app
            // caused on its own is a defect.
            let playerCaused = records.contains {
                abs($0.t - record.t) <= 0.5 &&
                ($0.kind == "nav.screen" || ($0.kind == "ui.suspend" && boxesThePlayerOpens.contains($0.string("kind") ?? "")))
            }
            guard !playerCaused else { continue }
            for span in ledger.spokenSpans where span.priority == "high" {
                // Strictly inside the line: a landing at the very end cuts nothing.
                if record.t > span.start + 0.05, record.t < span.end - 0.15 {
                    out.append(Finding(.failure, .focusNeverCutsHighLine,
                        "a screen-changed focus landing fired \(fmt(record.t - span.start)) s into a HIGH line "
                        + "that needed \(fmt(span.end - span.start)) s: «\(span.text)»", t: record.t))
                }
            }
        }
        return out
    }

    /// A focus landing reads an element aloud, and the instant VoiceOver's cursor arrives
    /// it cuts whatever announcement is in progress (D-122: measured, 0.77 s after the app
    /// asks). When it is the APP that moved the cursor, the app has talked over itself.
    ///
    /// Any priority counts. A HIGH line cut this way is re-posted and does arrive, which is
    /// why `high-line-delivered` cannot see it: the player hears its first words, then
    /// something else, then the whole line again.
    ///
    /// A landing the PLAYER caused — they entered a screen, they opened the raise box — may
    /// cut what was being said: they chose to move on. Traces recorded before D-122 carry
    /// no arrivals, so this rule has nothing to say about them.
    static func landingNeverCutsALine(_ records: [TraceRecord]) -> [Finding] {
        let arrivals = records.filter { $0.kind == "focus.landed" && $0.bool("ours") == true }
        guard !arrivals.isEmpty else { return [] }
        return records.compactMap { record in
            let cut = record.kind == "q.retry" || (record.kind == "q.speak.end" && record.bool("spokenOK") == false)
            guard cut, let arrival = arrivals.first(where: { abs($0.t - record.t) <= 0.2 }) else { return nil }
            let playerCaused = records.contains {
                $0.t <= arrival.t && arrival.t - $0.t <= 1.8 &&
                ($0.kind == "nav.screen" || ($0.kind == "ui.suspend" && boxesThePlayerOpens.contains($0.string("kind") ?? "")))
            }
            guard !playerCaused else { return nil }
            let priority = (record.string("prio") ?? "?").uppercased()
            return Finding(.failure, .landingNeverCutsALine,
                "\(priority) line cut by the app's own focus landing on «\(String((arrival.string("text") ?? "").prefix(40)))»"
                + (record.kind == "q.retry" ? " (re-posted)" : "") + ": «\(record.string("text") ?? "")»", t: record.t)
        }
    }

    /// A clip that starts between the moment the app asks for a landing and the moment
    /// VoiceOver has finished reading it is a second voice over the first (D-128). Nothing is
    /// cut — a clip cannot be — which is why no other rule sees it.
    ///
    /// The reading is taken at its bare estimate, without the margin the app gives it. If the
    /// player moved the cursor meanwhile the reading was theirs to end. A landing that never
    /// arrives within the app's own patience is not one.
    static func clipWaitsForTheLanding(_ records: [TraceRecord]) -> [Finding] {
        clipsOverLandings(records).map {
            Finding(.failure, .clipWaitsForTheLanding,
                "the clip \($0.clip) started \(fmt($0.overlap)) s before VoiceOver had finished reading "
                + "«\(String($0.read.prefix(40)))», where the app had put its cursor", t: $0.t)
        }
    }

    /// Every clip that started over an app-asked landing, and by how much.
    static func clipsOverLandings(_ records: [TraceRecord]) -> [(t: Double, clip: String, reason: String, read: String, overlap: Double)] {
        let asks = records.filter { $0.kind == "focus.screenChanged" || $0.kind == "focus.layoutChanged" }.map(\.t)
        let arrivals = records.filter { $0.kind == "focus.landed" }
        return records.filter { $0.kind == "c.lead.start" }.compactMap { clip in
            guard let asked = asks.last(where: { $0 <= clip.t }),
                  let landing = arrivals.first(where: { $0.t >= asked && $0.bool("ours") == true }),
                  landing.t - asked <= 4.0 else { return nil }
            let end = landing.t + (landing.number("estDur") ?? 0)
            let movedOn = arrivals.contains { $0.t > landing.t && $0.t <= clip.t }
            guard clip.t < end - 0.05, !movedOn else { return nil }
            return (clip.t, clip.string("id") ?? "?", clip.string("reason") ?? "", landing.string("text") ?? "", end - clip.t)
        }
    }

    /// THE ORDER OF A MACHIAVELLI TURN, AS HEARD (D-120, D-126): the card the player has just
    /// drawn, then what the opponents did, then "your move". Judged on the voice itself —
    /// when each line or clip really started and ended — not on the order in which the app
    /// handed them over.
    ///
    /// A turn the player walked away from, or that the recording cuts short, is judged only
    /// as far as it goes. And only the turn the draw closes is judged: the opponents' moves up
    /// to the first "your move" after it.
    static func drawnCardComesFirst(_ ledger: LineLedger, _ records: [TraceRecord]) -> [Finding] {
        let draws = records.indices.filter {
            records[$0].kind == "ui.present" && (records[$0].string("event") ?? "").hasPrefix("privateDraw(")
        }
        var out: [Finding] = []
        for (n, start) in draws.enumerated() {
            let next = n + 1 < draws.count ? draws[n + 1] : records.endIndex
            let turn = records[start..<next].prefix { $0.kind != "nav.screen" }
            let at = records[start].t

            // Said by the event that shows it, and before any other event is shown.
            let shownAlone = turn.dropFirst().prefix { $0.kind != "ui.present" }
            guard let card = shownAlone.first(where: { $0.kind == "c.say" && $0.string("reason") == "own-draw" }) else {
                out.append(Finding(.failure, .drawnCardComesFirst, "the player drew a card and it was never announced", t: at))
                continue
            }
            let text = card.string("synthesis") ?? ""
            if card.string("prio") != "high" {
                out.append(Finding(.failure, .drawnCardComesFirst,
                    "the player's own card was announced as \((card.string("prio") ?? "?").uppercased()), not HIGH: «\(text)»", t: card.t))
            }
            guard let line = ledger.lines.first(where: { $0.text == text && $0.enqueuedAt >= card.t }),
                  line.fate == .spoken, let cardHeard = line.endedAt else { continue }   // never heard: another rule's business

            // When something handed over in this turn was first HEARD: its clip, or its line.
            func firstHeard(_ said: TraceRecord) -> Double? {
                let words = [said.string("synthesis"), said.string("fallback")].compactMap { $0 }.filter { !$0.isEmpty }
                return turn.first {
                    guard $0.t >= said.t else { return false }
                    if $0.kind == "c.lead.start" { return $0.string("reason") == said.string("reason") }
                    return $0.kind == "q.speak.start" && words.contains($0.string("text") ?? "")
                }?.t
            }
            // What LED TO the turn that comes back is what was handed over before it. From one
            // draw to the next there can be several turns — the player lays and passes, and
            // no draw opens the next one — and what an opponent does in a later turn has
            // nothing to do with this card (D-160: in the tutorial the player draws once, and
            // the opponent moves four more times before the game is over).
            let back = turn.first(where: { $0.kind == "c.say" && $0.string("reason") == "your-turn" })
            let until = back?.t ?? .infinity
            let replies = turn.filter {
                $0.kind == "c.say" && ($0.string("reason") ?? "").hasPrefix("opp-") && $0.t <= until
            }
            for reply in replies {
                guard let heard = firstHeard(reply), heard < cardHeard - 0.05 else { continue }
                out.append(Finding(.failure, .drawnCardComesFirst,
                    "an opponent's move was heard \(fmt(cardHeard - heard)) s before the player's own card had been said: "
                    + "«\(reply.string("synthesis") ?? "")» over «\(text)»", t: heard))
            }
            guard let back, let turnHeard = firstHeard(back) else { continue }
            let spoken = replies.compactMap { reply in
                ledger.lines.first { $0.text == reply.string("synthesis") && $0.enqueuedAt >= reply.t && $0.fate == .spoken }?.endedAt
            }
            if let last = ([cardHeard] + spoken).max(), turnHeard < last - 0.05 {
                out.append(Finding(.failure, .drawnCardComesFirst,
                    "the turn came back \(fmt(last - turnHeard)) s before everything that led to it had been said", t: turnHeard))
            }
        }
        return out
    }

    /// While someone is listening, the consumer waits for the spoken channel before
    /// presenting the next event (D-108): otherwise the next hand is dealt over the
    /// result of the previous one. The measure is the speech REALLY outstanding at
    /// the instant of each presentation, rebuilt from the lines' own start and end —
    /// not the app's estimate, which counts the whole of a line until it finishes.
    ///
    /// The wait is deliberately bounded (D-056, D-085), so an occasional event over
    /// a line's tail is the safeguard doing its job and is only reported. It becomes
    /// a failure when it is the RULE rather than the exception — which is what the
    /// August device traces looked like before the fix: three events in four.
    static func eventsWaitForTheEar(_ ledger: LineLedger, _ records: [TraceRecord], _ e: Expectations) -> [Finding] {
        let presents = records.filter {
            $0.kind == "ui.present" && (($0.bool("voRunning") ?? false) || ($0.bool("modeOn") ?? false))
        }
        guard !presents.isEmpty else { return [] }

        func outstanding(at t: Double) -> Double {
            var total = 0.0
            for line in ledger.lines where line.fate == .spoken {
                guard line.enqueuedAt <= t, let start = line.startedAt, let end = line.endedAt, end > t else { continue }
                // In flight: what is left of it. Still queued: all of it.
                total += start <= t ? end - t : end - start
            }
            return total
        }

        // The PLAYER may act over speech: that is their choice, and the event that
        // presents their own action follows the press at once, whatever is still
        // being said. Only an event the game presents on its own initiative counts.
        let presses = records.filter { $0.kind == "ui.action" && $0.bool("accepted") == true }.map(\.t)
        func followsAPress(_ t: Double) -> Bool { presses.contains { $0 <= t && t - $0 <= 0.6 } }

        var over: [(record: TraceRecord, owed: Double)] = []
        for record in presents where !followsAPress(record.t) {
            let owed = outstanding(at: record.t)
            if owed > e.presentOverSpeechTolerance { over.append((record, owed)) }
        }
        guard !over.isEmpty else { return [] }

        let share = Double(over.count) / Double(presents.count)
        if over.count > 3, share > e.presentOverSpeechShare {
            let worst = over.max { $0.owed < $1.owed }!
            return [Finding(.failure, .eventsWaitForTheEar,
                "\(over.count) of \(presents.count) events (\(Int(share * 100))%) were presented while speech was still "
                + "outstanding — the game is not waiting for the ear. Worst: \(fmt(worst.owed)) s owed at "
                + "\(String((worst.record.string("event") ?? "").prefix(50)))", t: worst.record.t)]
        }
        return over.map {
            Finding(.warning, .eventsWaitForTheEar,
                "an event was presented with \(fmt($0.owed)) s of speech still outstanding "
                + "(\(String(($0.record.string("event") ?? "").prefix(60))))", t: $0.record.t)
        }
    }

    // MARK: - The opponents' colour

    /// THE COLOUR NEVER STANDS IN FRONT OF WHAT MATTERS (D-133). An opponent's colour sound
    /// (a grunt, a "tsk", a chuckle) is atmosphere. A HIGH line is a promise: the player's
    /// own cards, turn, result, the answer to their move. From the moment such a line is
    /// handed to the channel — to the conductor, or straight to the queue — until it has
    /// been said, no colour clip may play: neither over it, nor while it waits behind.
    ///
    /// Judged on the voice itself: when each clip really started and ended, and when each
    /// promised line was handed over and finished.
    static func colourNeverOverAPromisedLine(_ ledger: LineLedger, _ records: [TraceRecord],
                                             _ e: Expectations) -> [Finding] {
        let clips = colourClips(records)
        var out: [Finding] = []
        if clips.count < e.minColourClips {
            out.append(Finding(.failure, .colourNeverOverAPromisedLine,
                "the run was launched to play the opponents' colour and played \(clips.count) clip(s); "
                + "it expected at least \(e.minColourClips)"))
        }
        let promised = promisedSpans(ledger, records)
        let tolerance = 0.05
        for clip in clips {
            for span in promised where span.start < clip.end - tolerance && span.end > clip.start + tolerance {
                let how = span.spokenFrom.map { $0 < clip.end - tolerance && span.end > clip.start ? "being said" : "waiting" } ?? "waiting"
                out.append(Finding(.failure, .colourNeverOverAPromisedLine,
                    "the colour \(clip.id) played from \(fmt(clip.start)) to \(fmt(clip.end)) s while a promised line was "
                    + "\(how): «\(String(span.text.prefix(40)))» (handed over at \(fmt(span.start)) s)", t: clip.start))
            }
        }
        return out
    }

    /// Every colour clip the conductor played: start and end.
    static func colourClips(_ records: [TraceRecord]) -> [(id: String, start: Double, end: Double)] {
        var open: [String: Double] = [:]
        var out: [(id: String, start: Double, end: Double)] = []
        for record in records {
            if record.kind == "c.lead.start", record.string("cat") == "botVoice", let id = record.string("id") {
                open[id] = record.t
            } else if record.kind == "c.lead.end", let id = record.string("id"), let start = open.removeValue(forKey: id) {
                out.append((id, start, record.t))
            }
        }
        let last = records.last?.t ?? 0
        out += open.map { ($0.key, $0.value, last) }      // still playing when the recording stopped
        return out.sorted { $0.start < $1.start }
    }

    /// Every promised (HIGH) item, from the moment it was handed to the channel until it was
    /// said: the lines the queue spoke, reaching back to the conductor's `c.say` when they
    /// passed through it, and the croupier's HIGH clips that carry no line ("your turn").
    static func promisedSpans(_ ledger: LineLedger, _ records: [TraceRecord])
        -> [(text: String, start: Double, spokenFrom: Double?, end: Double)] {
        let last = records.last?.t ?? 0
        let says = records.filter { $0.kind == "c.say" && $0.string("prio") == "high" }
        var out: [(text: String, start: Double, spokenFrom: Double?, end: Double)] = []
        for line in ledger.lines where line.priority == "high" {
            let handed = says.last { ($0.string("synthesis") == line.text || $0.string("fallback") == line.text)
                && $0.t <= line.enqueuedAt + 0.001 }?.t ?? line.enqueuedAt
            out.append((line.text, handed, line.startedAt, line.endedAt ?? last))
        }
        let allSays = records.filter { $0.kind == "c.say" }
        for say in says where (say.string("synthesis") ?? "").isEmpty {
            guard let lead = say.string("lead"), !lead.isEmpty else { continue }
            // The clip that said it: the first start of that file after the say, and before the
            // next request for the same file. None → the file is not in the bundle: the item
            // spoke its fallback (a line of the ledger, judged above) or nothing at all, and
            // it is not waiting for anything.
            let again = allSays.first { $0.t > say.t && $0.string("lead") == lead }?.t ?? .infinity
            guard let started = records.first(where: { $0.kind == "c.lead.start" && $0.string("id") == lead
                                                        && $0.t >= say.t && $0.t < again }) else { continue }
            let ended = records.first { $0.kind == "c.lead.end" && $0.string("id") == lead && $0.t >= started.t }
            out.append((lead, say.t, started.t, ended?.t ?? last))
        }
        return out
    }

    // MARK: - Said once (D-137)

    /// Under this many seconds a refusal is not VoiceOver turning a line down: it is the finish
    /// of the line posted BEFORE, cut by this one. On the phone the two populations are apart —
    /// true refusals take from 12 to 400 ms, these under 12.
    static let someoneElsesFinish = 0.012

    /// A line VoiceOver was saying is never posted again on top of itself. Two ways to tell:
    ///
    /// - The trace says whose finish it was (`q.finish`, since D-137): a re-post must follow a
    ///   finish that names the re-posted line. One that names another line is the defect.
    /// - An older trace does not, but the chain has a shape of its own: a re-post refused within
    ///   12 ms is the finish of the post before it, which was therefore being SAID.
    ///
    /// And in any trace, a line on air for half its length twice has been heard: a third post
    /// is a repetition. Judged per line, one finding each, with how many times it was posted.
    static func saidLineIsNotRepeated(_ records: [TraceRecord]) -> [Finding] {
        struct Run { var posts = 0; var longHearings = 0; var wasRefused = false; var began = 0.0; var estimate = 0.0; var why: String? }
        let namesFinishes = records.contains { $0.kind == "q.finish" }
        var runs: [String: Run] = [:]
        var lastFinish: TraceRecord?
        var out: [Finding] = []
        for record in records {
            guard let text = record.string("text") else { continue }
            switch record.kind {
            case "q.finish":
                lastFinish = record
            case "q.speak.start":
                var run = runs[text] ?? Run()
                if run.posts == 0 { run.began = record.t }
                run.posts += 1
                run.estimate = record.number("estDur") ?? 0
                if run.longHearings >= 2 { run.why = run.why ?? "after two hearings of at least half of it" }
                runs[text] = run
            case "q.retry":
                guard var run = runs[text] else { continue }
                let airtime = record.number("airtime") ?? 0
                if run.estimate > 0, airtime >= 0.5 * run.estimate { run.longHearings += 1 }
                if namesFinishes {
                    if let finish = lastFinish, finish.string("of") != "unknown", let named = finish.string("text"), named != text {
                        run.why = run.why ?? "on the finish of «\(String(named.prefix(40)))»"
                    }
                } else if run.wasRefused, airtime < someoneElsesFinish {
                    run.why = run.why ?? "on its own previous post's finish, \(Int(airtime * 1000)) ms after the re-post that cut it"
                }
                run.wasRefused = true
                runs[text] = run
            case "q.speak.end":
                if let run = runs.removeValue(forKey: text), let why = run.why {
                    out.append(Finding(.failure, .saidLineIsNotRepeated,
                        "posted \(run.posts) times, again \(why): «\(text)»", t: run.began))
                }
            default:
                continue
            }
        }
        // Still being repeated when the recording stopped, or the table was left.
        for (text, run) in runs.sorted(by: { $0.value.began < $1.value.began }) {
            guard let why = run.why else { continue }
            out.append(Finding(.failure, .saidLineIsNotRepeated,
                "posted \(run.posts) times, again \(why): «\(text)»", t: run.began))
        }
        return out
    }

    // MARK: - The budget

    /// The channel budget exists to shed BACKLOG (D-085): under a burst, low then
    /// medium lines give way so the important ones stay timely. A line dropped while
    /// nothing else was waiting was not shed to make room for anything — it was simply
    /// never said, for being long.
    ///
    /// That is what used to happen to any lower-priority line whose own estimate
    /// (croupier clip + synthesis) exceeded the budget: "ha vinto lo Studente con doppia
    /// coppia, otto e sette, kicker fante" was dropped the instant it was said. Since
    /// D-117 the budget never drops the only line owed, so one here is a regression and
    /// FAILS. Recorded since D-117, `backlog` is what still waited after the drop; an
    /// older trace has only `channelOwes`, which then says the same thing.
    static func loneLineDropped(_ records: [TraceRecord]) -> [Finding] {
        records.compactMap { record in
            guard record.kind == "c.drop",
                  let left = record.number("backlog") ?? record.number("channelOwes"), left < 0.05 else { return nil }
            let priority = (record.string("prio") ?? "?").uppercased()
            return Finding(.failure, .loneLineDropped,
                "\(priority) line dropped by the channel budget with nothing else waiting — never announced: «\(record.string("text") ?? "")»",
                t: record.t)
        }
    }

    // MARK: - The tutorials (D-139, D-140, D-150)

    /// A phrase of the croupier that sounded as a CLIP: when it started, when it ended, and
    /// which it was. A phrase with no file is a line of VoiceOver, and the queue's own rules
    /// judge it.
    static func croupierPhrases(_ records: [TraceRecord]) -> [(key: String, start: Double, end: Double)] {
        var open: [String: Double] = [:]
        var out: [(key: String, start: Double, end: Double)] = []
        for record in records {
            guard let key = record.string("key") else { continue }
            if record.kind == "t.phrase.start", !(record.string("clip") ?? "").isEmpty {
                open[key] = record.t
            } else if record.kind == "t.phrase.end", let start = open.removeValue(forKey: key) {
                out.append((key, start, record.t))
            }
        }
        return out
    }

    /// NOTHING OVER THE CROUPIER (D-140). While one of his phrases is sounding, no line of the
    /// queue starts and the app asks for no landing. The last instants of a phrase are left
    /// out: the player who makes the right move in the middle of it hushes it, and what
    /// their move sets off — a box that opens — falls inside the fade.
    ///
    /// Where the PLAYER moves the cursor is their own choice, and VoiceOver reads what they
    /// land on: that is reported, not failed.
    static func nothingOverTheCroupier(_ records: [TraceRecord]) -> [Finding] {
        let fadeTail = 0.35
        var out: [Finding] = []
        for phrase in croupierPhrases(records) {
            for record in records where record.t > phrase.start + 0.02 && record.t < phrase.end - fadeTail {
                switch record.kind {
                case "q.speak.start":
                    out.append(Finding(.failure, .nothingOverTheCroupier,
                        "the line «\(String((record.string("text") ?? "").prefix(50)))» started while the croupier was saying \(phrase.key)",
                        t: record.t))
                case "focus.screenChanged", "focus.layoutChanged":
                    out.append(Finding(.failure, .nothingOverTheCroupier,
                        "the app moved VoiceOver's cursor (\(record.kind)) while the croupier was saying \(phrase.key)", t: record.t))
                case "focus.landed" where record.bool("ours") != true:
                    out.append(Finding(.warning, .nothingOverTheCroupier,
                        "the player moved the cursor onto «\(String((record.string("text") ?? "").prefix(40)))» while the croupier was saying \(phrase.key)",
                        t: record.t))
                default:
                    break
                }
            }
        }
        return out
    }

    /// THE PHRASE WAITS FOR THE VOICE (D-140). A phrase does not begin while a line of the
    /// queue is being said, nor while VoiceOver is still reading the element its cursor has
    /// just arrived on — the app's landing or the player's own. The one way out is the cap:
    /// a phrase that has waited as long as anything is made to wait starts anyway.
    static func phraseWaitsForTheVoice(_ records: [TraceRecord], _ e: Expectations) -> [Finding] {
        var out: [Finding] = []
        // When each phrase was asked for: the conductor's own record of it.
        let asked = records.filter { $0.kind == "c.say" && $0.string("reason") == "tutorial" }.map(\.t)
        var speaking: [(text: String, start: Double, end: Double)] = []
        var started: [String: Double] = [:]
        for record in records {
            guard let text = record.string("text") else { continue }
            if record.kind == "q.speak.start" { started[text] = record.t }
            if record.kind == "q.speak.end", let start = started.removeValue(forKey: text) { speaking.append((text, start, record.t)) }
        }
        let readings = records.filter { $0.kind == "focus.landed" }.map { (t: $0.t, until: $0.t + ($0.number("estDur") ?? 0), text: $0.string("text") ?? "") }

        for record in records where record.kind == "t.phrase.start" && !(record.string("clip") ?? "").isEmpty {
            let waited = asked.last { $0 <= record.t }.map { record.t - $0 } ?? 0
            if waited >= e.longestHold - 0.5 { continue }           // the cap: it starts anyway
            let key = record.string("key") ?? ""
            if let line = speaking.first(where: { $0.start < record.t - 0.02 && record.t < $0.end - 0.05 }) {
                out.append(Finding(.failure, .phraseWaitsForTheVoice,
                    "the croupier began \(key) while «\(String(line.text.prefix(50)))» was still being said", t: record.t))
            }
            if let reading = readings.last(where: { $0.t <= record.t }), record.t < reading.until - 0.05 {
                out.append(Finding(.failure, .phraseWaitsForTheVoice,
                    "the croupier began \(key) \(fmt(reading.until - record.t)) s before VoiceOver had read «\(String(reading.text.prefix(40)))»",
                    t: record.t))
            }
        }
        return out
    }

    /// A REPETITION WAITS FOR STILLNESS (D-139). The croupier repeats himself to someone who
    /// has stopped, never to someone who is exploring: an unasked repetition does not start
    /// unless the cursor has been still for the whole of its wait.
    static func repeatWaitsForStillness(_ records: [TraceRecord], _ e: Expectations) -> [Finding] {
        var out: [Finding] = []
        for record in records where record.kind == "t.repeat" {
            let which = record.string("which") ?? ""
            guard which == "first" || which == "second" else { continue }       // an asked one follows a press
            let needed = which == "first" ? e.firstRepeatStillness : e.secondRepeatStillness
            guard let moved = records.last(where: { $0.kind == "focus.landed" && $0.t <= record.t }) else { continue }
            let still = record.t - (moved.t + (moved.number("estDur") ?? 0))
            if still < needed {
                out.append(Finding(.failure, .repeatWaitsForStillness,
                    "the \(which) repetition of step \(record.string("step") ?? "?") came \(fmt(still)) s after the cursor stopped; "
                    + "it waits for \(fmt(needed)) s of stillness", t: record.t))
            }
        }
        return out
    }

    /// REPETITIONS ARE FINITE (D-139): two unasked ones a step at most, and one asked for.
    static func repeatsAreFinite(_ records: [TraceRecord]) -> [Finding] {
        var unasked: [String: Int] = [:]
        var askedFor: [String: Int] = [:]
        var out: [Finding] = []
        for record in records where record.kind == "t.repeat" {
            let step = record.string("step") ?? "?"
            if record.string("which") == "asked" {
                askedFor[step, default: 0] += 1
                if askedFor[step] == 2 {
                    out.append(Finding(.failure, .repeatsAreFinite,
                        "step \(step): the croupier repeated himself on request a second time", t: record.t))
                }
            } else {
                unasked[step, default: 0] += 1
                if unasked[step] == 3 {
                    out.append(Finding(.failure, .repeatsAreFinite,
                        "step \(step): a third repetition — after the second the croupier is silent", t: record.t))
                }
            }
        }
        return out
    }

    /// A DIMMED CONTROL NEVER ACTS (D-139). It gives its reason and that is all: in the
    /// instants after it is pressed the game accepts no action and no step closes.
    static func dimmedNeverActs(_ records: [TraceRecord]) -> [Finding] {
        let window = 0.25
        var out: [Finding] = []
        for refusal in records where refusal.kind == "t.refused" {
            let control = refusal.string("control") ?? "?"
            for record in records where record.t >= refusal.t && record.t <= refusal.t + window {
                if record.kind == "ui.action", record.bool("accepted") == true {
                    out.append(Finding(.failure, .dimmedNeverActs,
                        "\(control) is dimmed at step \(refusal.string("step") ?? "?"), and pressing it was accepted as an action", t: record.t))
                }
                if record.kind == "t.advance", record.string("why") == "press" {
                    out.append(Finding(.failure, .dimmedNeverActs,
                        "\(control) is dimmed at step \(refusal.string("step") ?? "?"), and pressing it closed the step", t: record.t))
                }
            }
        }
        return out
    }

    /// THE REASON ANSWERS ITS PRESS (D-150). A dimmed control says why it does not act, and
    /// that is the answer to something the player has just done. So only ONE reason at a time
    /// is on its way to the ear — a second press replaces what was waiting, it does not queue
    /// behind it — and no reason is handed to VoiceOver for a step that is already closed.
    /// Before this rule a player who tried three dimmed buttons heard three reasons in a row,
    /// the last of them two steps later.
    ///
    /// Judged on what is HANDED over (`t.reason`), which the app decides, not on when
    /// VoiceOver gets round to saying it, which it does not.
    static func reasonAnswersItsPress(_ records: [TraceRecord]) -> [Finding] {
        var out: [Finding] = []
        var closed: Set<String> = []
        var inFlight: (text: String, t: Double)?
        for record in records {
            switch record.kind {
            case "t.advance":
                if let step = record.string("step") { closed.insert(step) }
            case "q.speak.end", "q.drop":
                if let flying = inFlight, record.string("text") == flying.text { inFlight = nil }
            case "nav.screen":
                inFlight = nil; closed = []
            case "t.reason":
                let step = record.string("step") ?? ""
                let text = record.string("text") ?? ""
                if closed.contains(step) {
                    out.append(Finding(.failure, .reasonAnswersItsPress,
                        "a reason of step \(step) was handed to VoiceOver after the step had closed: «\(String(text.prefix(50)))»",
                        t: record.t))
                }
                if let flying = inFlight {
                    out.append(Finding(.failure, .reasonAnswersItsPress,
                        "a second reason was handed to VoiceOver \(fmt(record.t - flying.t)) s after one that had not been said yet: "
                        + "«\(String(text.prefix(50)))»", t: record.t))
                }
                inFlight = (text, record.t)
            default:
                break
            }
        }
        return out
    }

    // MARK: - Not vacuous

    static func runIsNotVacuous(_ trace: Trace, _ ledger: LineLedger, _ e: Expectations) -> [Finding] {
        var out: [Finding] = []
        if !trace.records.contains(where: { $0.kind == "session.begin" }) {
            out.append(Finding(.failure, .runIsNotVacuous, "the trace has no header record"))
        }
        if zip(trace.records, trace.records.dropFirst()).contains(where: { $1.t + 0.000_001 < $0.t }) {
            out.append(Finding(.failure, .runIsNotVacuous, "timestamps go backwards: the trace is not in order"))
        }
        let accepted = trace.records.filter { $0.kind == "ui.action" && $0.bool("accepted") == true }.count
        if accepted < e.minAcceptedActions {
            out.append(Finding(.failure, .runIsNotVacuous,
                "only \(accepted) player action(s) were accepted; the run expected at least \(e.minAcceptedActions)"))
        }
        let opened = trace.records.filter { $0.kind == "ui.suspend" && $0.string("kind") == "bet.open" }.map(\.t)
        let quick = trace.records.filter { record in
            record.kind == "ui.action" && record.string("name") == "confirmBet" && record.bool("accepted") == true
                && opened.contains { record.t >= $0 && record.t - $0 <= 0.5 }
        }.count
        if quick < e.minQuickWagers {
            out.append(Finding(.failure, .runIsNotVacuous,
                "only \(quick) wager(s) were confirmed within half a second of the box opening; the run expected at least \(e.minQuickWagers)"))
        }
        let draws = trace.records.filter { $0.kind == "ui.present" && ($0.string("event") ?? "").hasPrefix("privateDraw(") }.count
        if draws < e.minOwnDraws {
            out.append(Finding(.failure, .runIsNotVacuous,
                "the player drew \(draws) card(s); the run expected at least \(e.minOwnDraws)"))
        }
        let values = trace.records.filter { $0.kind == "q.live" }.count
        if values < e.minLiveValues {
            out.append(Finding(.failure, .runIsNotVacuous,
                "the raise box said \(values) amount(s); the run expected a burst of at least \(e.minLiveValues)"))
        }
        if ledger.lines.count < e.minLinesEnqueued {
            out.append(Finding(.failure, .runIsNotVacuous,
                "the app handed only \(ledger.lines.count) line(s) to the spoken channel; the run expected at least \(e.minLinesEnqueued)"))
        }
        let spokenAny = ledger.lines.filter { $0.fate == .spoken }.count
        if spokenAny < e.minLinesSpoken {
            out.append(Finding(.failure, .runIsNotVacuous,
                "only \(spokenAny) line(s) were spoken at all; the run expected at least \(e.minLinesSpoken)"))
        }
        let spokenHigh = ledger.lines.filter { $0.priority == "high" && $0.fate == .spoken }.count
        if spokenHigh < e.minHighLinesSpoken {
            out.append(Finding(.failure, .runIsNotVacuous,
                "only \(spokenHigh) HIGH line(s) were spoken; the run expected at least \(e.minHighLinesSpoken)"))
        }
        // A tutorial that was meant to be played through.
        let steps = Set(trace.records.filter { $0.kind == "t.step" }.compactMap { $0.string("step") }).count
        if steps < e.minTutorialSteps {
            out.append(Finding(.failure, .runIsNotVacuous,
                "only \(steps) step(s) of the tutorial began; the run expected at least \(e.minTutorialSteps)"))
        }
        if e.tutorialIsFinished {
            let left = trace.records.contains { $0.kind == "t.advance" && $0.string("why") == "press" && $0.string("last") == "true" }
            if !left {
                out.append(Finding(.failure, .runIsNotVacuous, "the tutorial never reached its end: the last step was not closed"))
            }
        }
        let repeats = trace.records.filter { $0.kind == "t.repeat" && $0.string("which") != "asked" }.count
        if repeats < e.minRepeats {
            out.append(Finding(.failure, .runIsNotVacuous,
                "the croupier repeated himself \(repeats) time(s); the run expected at least \(e.minRepeats)"))
        }
        if e.expectsSilence, !trace.records.contains(where: { $0.kind == "t.silent" }) {
            out.append(Finding(.failure, .runIsNotVacuous, "the croupier never went silent after his second repetition"))
        }
        let refused = trace.records.filter { $0.kind == "t.refused" }.count
        if refused < e.minRefusedControls {
            out.append(Finding(.failure, .runIsNotVacuous,
                "only \(refused) dimmed control(s) were pressed; the run expected at least \(e.minRefusedControls)"))
        }
        return out
    }

    // MARK: - Helpers

    static func fmt(_ value: Double) -> String { String(format: "%.2f", value) }

    static func describe(_ record: TraceRecord) -> String {
        if let event = record.string("event") { return String(event.prefix(50)) }
        if let text = record.string("text") { return "«\(String(text.prefix(50)))»" }
        if let kind = record.string("kind") { return kind }
        if let name = record.string("name") { return name }
        return "t=\(fmt(record.t))"
    }
}
