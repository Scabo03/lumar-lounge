// TutorialMachine.swift
// =====================================================================
// The stepping of a tutorial: a PURE state and a pure reduction, outside SwiftUI (D-017,
// D-150; docs/tutorial/meccanismo.md, §6).
//
// What comes in are FACTS — a phrase has ended, the cursor has arrived somewhere, a control
// was activated, the box holds a new value, the table has presented a moment, time has
// passed. What goes out are REQUESTS — say this phrase, hush the one sounding, refuse that
// control with this reason. Nothing here speaks, plays or waits: the time is an argument, so
// the whole machine is tested in the fast tier without a voice and without a clock.
//
// THE RULES IT KEEPS (meccanismo, §2 and §6):
//  • one step at a time, and the game is held while a step is in progress;
//  • the right move counts at once, even in the middle of the phrase — and even in the phrase
//    that only leads up to it (`acceptingIndex`);
//  • two repetitions, then silence: the first after twelve seconds of stillness, the second
//    after eighteen more, and stillness starts again every time the cursor moves;
//  • a dimmed control never acts: it gives its reason, and once the croupier has gone silent
//    it makes him say the second repetition again — once;
//  • the croupier does not talk over a reason: a phrase that is sounding, or about to, makes
//    way for it and starts again when it has been said;
//  • if the player moves the cursor while the croupier speaks, the phrase gives way and
//    starts again when the player has stopped: twice at most, and never in its last second
//    (D-147, choice 1; with the trial switch off the phrase goes on instead).

import Foundation

/// The tutorial's times. Proposals, none of them measured on the phone yet: they are tuned
/// there with a trace, like every other time of the spoken pipeline (principle 9).
public struct TutorialTiming: Equatable, Sendable {
    /// Stillness before the first repetition.
    public var firstRepeat: TimeInterval = 12
    /// Further stillness before the second.
    public var secondRepeat: TimeInterval = 18
    /// Stillness after which a phrase that gave way starts again.
    public var yieldRestart: TimeInterval = 1.5
    /// How many times one phrase gives way before going through to the end regardless.
    public var maxYields = 2
    /// A phrase in its last second does not give way.
    public var noYieldTail: TimeInterval = 1.0
    /// The fade of a phrase that is hushed.
    public var fade: TimeInterval = 0.15
    /// With VoiceOver off there is no cursor to arrive: a "find" step shows where the thing
    /// is, and goes on by itself this long after its phrase.
    public var findWithoutVoiceOver: TimeInterval = 4

    public init() {}
    public static let standard = TutorialTiming()
}

/// What the machine asks of whoever runs it.
public enum TutorialEffect: Equatable, Sendable {
    /// Say this phrase. `serial` comes back with its start and its end.
    case say(key: String, line: TutorialLine, serial: Int)
    /// Fade out the phrase that is sounding.
    case hush(fade: TimeInterval)
    /// A dimmed control was pressed: sound the refusal and give this reason.
    case refuse(TutorialControl, reasonKey: String)
    /// The player has chosen to have the croupier's words written, or not.
    case subtitles(Bool)
    /// The player turned the lesson down: the real game begins.
    case lessonDeclined
    /// The last step has begun: the tutorial counts as done from here.
    case reachedLastStep
    /// A line for the diagnostic trace.
    case trace(String, [String: String])
}

/// What a control is to the tutorial, at this instant.
public enum TutorialFace: Equatable, Sendable {
    /// What the step asks for.
    case expected
    /// It stays in its place and does not act; this is why.
    case dimmed(reasonKey: String)
    /// The tutorial has nothing to say about it: it does what it always does.
    case free
}

/// What pressing a control means.
public enum TutorialVerdict: Equatable, Sendable {
    /// The right one. `consumed`: the press is the tutorial's own — a choice — and the game
    /// must not act on it.
    case expected(consumed: Bool)
    case refused(reasonKey: String)
    case free
}

public struct TutorialMachine: Sendable {

    public enum Phase: Equatable, Sendable {
        /// The step has not begun: the game goes on by itself until its moment comes.
        case waiting
        /// A phrase has been asked for and has not started to sound yet.
        case due(TutorialLine)
        case speaking(TutorialLine)
        /// The phrase gave way to the player's cursor, and starts again after stillness.
        case yielded(TutorialLine)
        /// A step that only says: the pause after its phrase.
        case breathing(until: TimeInterval)
        /// The phrase is over: the croupier waits for the player.
        case listening
        /// No step is left, or the lesson was turned down.
        case over
    }

    public let script: TutorialScript
    public var timing: TutorialTiming
    /// D-147, choice 1: the phrase gives way when the player moves the cursor.
    public var yieldsToCursor: Bool
    /// Whether VoiceOver is running: without it nothing arrives anywhere.
    public var voiceOver: Bool

    public private(set) var index: Int
    public private(set) var phase: Phase = .waiting
    /// The unasked repetitions said in this step: none, one, two.
    public private(set) var repeatsSaid = 0
    public private(set) var subtitles = false
    public private(set) var declined = false
    /// What the open box holds.
    public private(set) var value: TutorialValue?
    /// The accessibility identifier of the element under VoiceOver's cursor, where known.
    public private(set) var cursor: String?

    private var serial = 0
    private var quietSince: TimeInterval?
    private var cursorReadUntil: TimeInterval = 0
    /// Until when the reason of a dimmed control is being said. Stillness starts after it.
    private var reasonUntil: TimeInterval = 0
    /// When the voice that answers the player — the element under the cursor, a reason — is over.
    private var answeredUntil: TimeInterval { max(cursorReadUntil, reasonUntil) }
    private var askedRepeatUsed = false
    private var yields = 0
    private var phraseStartedAt: TimeInterval?
    private var phraseDuration: TimeInterval?
    private var phraseIsClip = false
    private var phraseEndedAt: TimeInterval?
    private var silenceTraced = false

    public init(script: TutorialScript, startAt index: Int = 0,
                timing: TutorialTiming = .standard, yieldsToCursor: Bool = true, voiceOver: Bool = true) {
        self.script = script
        self.index = index
        self.timing = timing
        self.yieldsToCursor = yieldsToCursor
        self.voiceOver = voiceOver
    }

    // MARK: - Reading the state

    /// The step in progress, or about to begin.
    public var step: TutorialStep? { script.steps.indices.contains(index) && phase != .over ? script.steps[index] : nil }

    /// The serial of the phrase asked for last: whoever says it reports back with it.
    public var phraseSerial: Int { serial }

    public var isOver: Bool { phase == .over }

    /// The step whose control this is: the one in progress, or — while the croupier is only
    /// saying something that leads up to a request — the request it leads up to. A button
    /// that is lit and does not answer reads as a broken app (D-106), so the right move is
    /// taken wherever in that run of phrases the player makes it.
    func acceptingIndex(for control: TutorialControl) -> Int? {
        guard let step, phase != .waiting else { return nil }
        if expects(step, control) { return index }
        guard step.kind == .says else { return nil }
        var next = index + 1
        while script.steps.indices.contains(next), script.steps[next].start == .afterPrevious {
            if expects(script.steps[next], control) { return next }
            if script.steps[next].kind != .says { return nil }
            next += 1
        }
        return nil
    }

    private func expects(_ step: TutorialStep, _ control: TutorialControl) -> Bool {
        step.expected.contains(control) && (step.requires == nil || step.requires == value)
    }

    /// The value the player is being led to: this step's, or the one of the request the
    /// croupier is leading up to.
    public var target: TutorialValue? {
        guard let step else { return nil }
        if let target = step.target { return target }
        guard step.kind == .says else { return nil }
        var next = index + 1
        while script.steps.indices.contains(next), script.steps[next].start == .afterPrevious {
            if let target = script.steps[next].target { return target }
            if script.steps[next].kind != .says { return nil }
            next += 1
        }
        return nil
    }

    /// The controls the step asks for, for whoever lights them up.
    public var expectedControls: [TutorialControl] {
        guard let step, phase != .waiting else { return [] }
        var all = Set(step.expected)
        if step.kind == .says {
            var next = index + 1
            while script.steps.indices.contains(next), script.steps[next].start == .afterPrevious {
                all.formUnion(script.steps[next].expected)
                if script.steps[next].kind != .says { break }
                next += 1
            }
        }
        return all.filter { acceptingIndex(for: $0) != nil }.sorted { $0.id < $1.id }
    }

    /// What a control is, right now.
    public func face(for control: TutorialControl) -> TutorialFace {
        guard let step else { return .free }
        // Leaving is always allowed, at any step (meccanismo, §4).
        if control == .leave { return acceptingIndex(for: control) != nil ? .expected : .free }
        if phase == .waiting, script.actionControls.contains(control) { return .dimmed(reasonKey: step.waiting) }
        if acceptingIndex(for: control) != nil { return .expected }
        switch step.dimmed[control] {
        case let .always(key):
            return .dimmed(reasonKey: key)
        case let .offTarget(low, high):
            guard let target, value != target else { return .free }
            return .dimmed(reasonKey: value?.isBelow(target) == true ? low : high)
        case nil:
            return .free
        }
    }

    public func verdict(for control: TutorialControl) -> TutorialVerdict {
        switch face(for: control) {
        case .expected:
            let accepting = acceptingIndex(for: control).map { script.steps[$0] }
            if case .choice = accepting?.goal { return .expected(consumed: true) }
            return .expected(consumed: false)
        case let .dimmed(key):
            return .refused(reasonKey: key)
        case .free:
            return .free
        }
    }

    // MARK: - Facts

    /// The tutorial begins.
    public mutating func start(at now: TimeInterval) -> [TutorialEffect] {
        guard script.steps.indices.contains(index) else { phase = .over; return [] }
        return enter(at: now)
    }

    /// The table asks whether it may present a moment. While a step is in progress the answer
    /// is no: the opponent's move never arrives in the middle of an explanation.
    public mutating func permits(_ moment: TutorialMoment, at now: TimeInterval) -> (allowed: Bool, effects: [TutorialEffect]) {
        guard let step else { return (declined, []) }
        guard phase == .waiting else { return (false, []) }
        if case let .before(awaited) = step.start, awaited == moment { return (false, begin(at: now)) }
        return (true, [])
    }

    /// The table has presented a moment, and said it.
    public mutating func presented(_ moment: TutorialMoment, at now: TimeInterval) -> [TutorialEffect] {
        guard let step, phase == .waiting, step.start == .after(moment) else { return [] }
        return begin(at: now)
    }

    /// A phrase has started to sound.
    public mutating func phraseStarted(serial: Int, duration: TimeInterval?, isClip: Bool, at now: TimeInterval) {
        guard serial == self.serial, case let .due(line) = phase else { return }
        phase = .speaking(line)
        phraseStartedAt = now
        phraseDuration = duration
        phraseIsClip = isClip
    }

    /// A phrase has been said to its end.
    public mutating func phraseEnded(serial: Int, at now: TimeInterval) -> [TutorialEffect] {
        guard serial == self.serial, let step else { return [] }
        let line: TutorialLine
        switch phase {
        case let .due(l), let .speaking(l): line = l
        default: return []
        }
        phraseEndedAt = now
        if step.goal == .spoken, line == .main {
            phase = .breathing(until: now + step.breath)
            return []
        }
        if case let .cursor(target) = step.goal, cursor == target { return complete(at: now, why: "already-there") }
        if case let .value(wanted) = step.goal, value == wanted { return complete(at: now, why: "value") }
        phase = .listening
        quietSince = max(now, answeredUntil)
        return []
    }

    /// VoiceOver's cursor has arrived on an element, which it will be reading for `readFor`
    /// seconds. `ours`: the app itself had asked for that landing.
    public mutating func cursorArrived(on identifier: String?, readFor: TimeInterval, ours: Bool,
                                       at now: TimeInterval) -> [TutorialEffect] {
        cursor = identifier
        cursorReadUntil = now + readFor
        guard let step else { return [] }
        var effects: [TutorialEffect] = []
        if case let .cursor(target) = step.goal, identifier == target, phase != .waiting {
            effects += hushIfSounding()
            return effects + complete(at: now, why: "found")
        }
        if case let .speaking(line) = phase, phraseIsClip, yieldsToCursor, !ours, yields < timing.maxYields,
           !isInItsLastSecond(at: now) {
            yields += 1
            serial += 1                      // the end of the hushed phrase is nobody's
            phase = .yielded(line)
            effects.append(.hush(fade: timing.fade))
            effects.append(.trace("t.yield", ["step": step.id, "line": line.rawValue, "times": "\(yields)"]))
        }
        if phase == .listening { quietSince = cursorReadUntil }
        return effects
    }

    private func isInItsLastSecond(at now: TimeInterval) -> Bool {
        guard let started = phraseStartedAt, let duration = phraseDuration else { return false }
        return now - started >= duration - timing.noYieldTail
    }

    /// The box holds a new value.
    public mutating func valueChanged(_ value: TutorialValue?, at now: TimeInterval) -> [TutorialEffect] {
        self.value = value
        guard let step, case let .value(wanted) = step.goal, value == wanted else { return [] }
        switch phase {
        case .waiting, .over, .breathing: return []
        default: return hushIfSounding() + complete(at: now, why: "value")
        }
    }

    /// The control the step asks for was activated, and the game took the press.
    public mutating func activated(_ control: TutorialControl, at now: TimeInterval) -> [TutorialEffect] {
        guard let accepting = acceptingIndex(for: control) else { return [] }
        var effects = hushIfSounding()
        // The last step reached by the phrases that lead up to it counts as reached.
        if accepting == script.steps.count - 1, accepting != index { effects.append(.reachedLastStep) }
        index = accepting
        if case let .choice(yes, _, what) = script.steps[accepting].goal {
            let accepted = control == yes
            switch what {
            case .subtitles:
                subtitles = accepted
                effects.append(.subtitles(accepted))
            case .lesson where !accepted:
                declined = true
                phase = .over
                effects.append(.trace("t.advance", ["step": script.steps[accepting].id, "why": "declined"]))
                effects.append(.lessonDeclined)
                return effects
            case .lesson:
                break
            }
        }
        return effects + complete(at: now, why: "press")
    }

    /// A dimmed control was pressed. It does not act; it says why, for `reasonLasts` seconds.
    ///
    /// The reason is the answer to something the player has just done, so it comes AT ONCE:
    /// a phrase of the croupier that is sounding is hushed, one that has not started yet is
    /// taken back, and either starts again when the reason has been said. Left to wait behind
    /// the phrase it arrived many seconds late — after the player had already pressed the
    /// right control (bench trace, December 2026).
    public mutating func refused(_ control: TutorialControl, reasonLasts: TimeInterval = 0,
                                 at now: TimeInterval) -> [TutorialEffect] {
        guard let step, case let .refused(key) = verdict(for: control) else { return [] }
        var effects: [TutorialEffect] = []
        switch phase {
        case let .speaking(line) where phraseIsClip:
            serial += 1                      // the end of the hushed phrase is nobody's
            phase = .yielded(line)
            effects.append(.hush(fade: timing.fade))
            effects.append(.trace("t.yield", ["step": step.id, "line": line.rawValue, "to": "reason"]))
        case let .due(line):
            serial += 1                      // not started yet: whoever holds it takes it back
            phase = .yielded(line)
            effects.append(.trace("t.yield", ["step": step.id, "line": line.rawValue, "to": "reason"]))
        default:
            break                            // a phrase VoiceOver itself is saying cannot be hushed
        }
        reasonUntil = max(now, cursorReadUntil) + reasonLasts
        effects += [
            .refuse(control, reasonKey: key),
            .trace("t.refused", ["step": step.id, "control": control.id, "reason": key]),
        ]
        guard phase == .listening else { return effects }
        quietSince = reasonUntil
        // After the silence the player is not at a dead end: a dimmed control, once it has
        // given its reason, has the croupier say where the right one is again — once.
        if repeatsSaid >= 2, !askedRepeatUsed {
            askedRepeatUsed = true
            effects += say(.rep2, step)
            effects.append(.trace("t.repeat", ["step": step.id, "which": "asked"]))
        }
        return effects
    }

    /// Time has passed.
    public mutating func tick(at now: TimeInterval) -> [TutorialEffect] {
        guard let step else { return [] }
        switch phase {
        case let .breathing(until):
            return now >= until ? complete(at: now, why: "spoken") : []

        case let .yielded(line):
            guard now - answeredUntil >= timing.yieldRestart else { return [] }
            return say(line, step)

        case .listening:
            if !voiceOver, case .cursor = step.goal, let ended = phraseEndedAt,
               now - ended >= timing.findWithoutVoiceOver {
                return complete(at: now, why: "shown")
            }
            guard let since = quietSince else { return [] }
            let still = now - max(since, answeredUntil)
            if repeatsSaid == 0, still >= timing.firstRepeat {
                repeatsSaid = 1
                return say(.rep1, step) + [.trace("t.repeat", ["step": step.id, "which": "first"])]
            }
            if repeatsSaid == 1, still >= timing.secondRepeat {
                repeatsSaid = 2
                return say(.rep2, step) + [.trace("t.repeat", ["step": step.id, "which": "second"])]
            }
            if repeatsSaid == 2, !silenceTraced {
                silenceTraced = true
                return [.trace("t.silent", ["step": step.id])]
            }
            return []

        case .waiting, .due, .speaking, .over:
            return []
        }
    }

    // MARK: - Moving on

    private mutating func say(_ line: TutorialLine, _ step: TutorialStep) -> [TutorialEffect] {
        serial += 1
        phase = .due(line)
        phraseStartedAt = nil
        phraseDuration = nil
        return [.say(key: script.phraseKey(step, line), line: line, serial: serial)]
    }

    private mutating func hushIfSounding() -> [TutorialEffect] {
        switch phase {
        case .due, .speaking:
            serial += 1                      // its end, when it comes, is nobody's
            return [.hush(fade: timing.fade)]
        default:
            return []
        }
    }

    private mutating func enter(at now: TimeInterval) -> [TutorialEffect] {
        repeatsSaid = 0
        askedRepeatUsed = false
        yields = 0
        silenceTraced = false
        quietSince = nil
        phraseEndedAt = nil
        guard let step else { return [] }
        guard step.start == .afterPrevious else {
            phase = .waiting
            return []
        }
        phase = .waiting
        return begin(at: now)
    }

    private mutating func begin(at now: TimeInterval) -> [TutorialEffect] {
        guard let step else { return [] }
        var effects: [TutorialEffect] = [.trace("t.step", ["step": step.id, "kind": step.kind.rawValue])]
        if index == script.steps.count - 1 { effects.append(.reachedLastStep) }
        // Already there: a value the player reached while the croupier was still explaining.
        if case let .value(wanted) = step.goal, value == wanted {
            phase = .listening
            return effects + complete(at: now, why: "value")
        }
        return effects + say(.main, step)
    }

    private mutating func complete(at now: TimeInterval, why: String) -> [TutorialEffect] {
        var effects: [TutorialEffect] = []
        if let step {
            effects.append(.trace("t.advance", ["step": step.id, "why": why,
                                                "last": index == script.steps.count - 1 ? "true" : "false"]))
        }
        index += 1
        guard script.steps.indices.contains(index) else {
            phase = .over
            return effects
        }
        return effects + enter(at: now)
    }
}
