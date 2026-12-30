// TutorialDirector.swift
// =====================================================================
// The tutorial at a table (D-150; docs/tutorial/meccanismo.md, §6.5 and §7): the main-actor
// object that runs the pure `TutorialMachine` against the real things — the table's own
// spoken channel, the clock, VoiceOver's cursor.
//
// IT ADDS NO VOICE OF ITS OWN. A phrase of the croupier is a croupier clip handed to the
// table's `SpeechConductor`, like "flop" or "tocca a te": so everything the pipeline already
// guarantees holds for it — no announcement starts over it, it waits for the line in
// progress and for the landing the app has asked for (D-032, D-122, D-128, D-137) — and the
// one thing it asks in addition is to wait for the element the PLAYER has landed on (D-140).
// Where the clip is not in the bundle the phrase is a promised line said by VoiceOver.
// Nothing here posts to VoiceOver: only `AnnouncementQueue` does (principle 3).
//
// THE TABLE STAYS THE REAL ONE. Its model does three things more, all in the consumer:
// before presenting a moment it asks (`hold(until:)`), after presenting it says so
// (`presented`), and every intent of the player goes through `verdict(for:)`. No driver
// slows down, and no engine knows what a step is (principles 4 and 14).

import Foundation
import GameEngine
import Audio

/// How a table's button looks and reads while a tutorial is on.
public struct TutorialButtonFace: Equatable, Sendable {
    /// What VoiceOver reads: the button's name, then — if it is dimmed — why.
    public let label: String
    /// A hint that recalls the instruction, on the control the step asks for.
    public let hint: String
    public let isDimmed: Bool
    /// The control the step asks for, lit for whoever reads along.
    public let isHighlighted: Bool
}

@MainActor
public final class TutorialDirector: ObservableObject {

    public let script: TutorialScript
    public let casinoID: String

    /// What the subtitle band shows: the clause the croupier is saying, or the choice written
    /// large at a choice step. Empty → the band has no height, and the table is the real one.
    @Published public private(set) var band = ""
    /// Whether VoiceOver may read the band: only with subtitles on (D-141).
    @Published public private(set) var bandIsReadable = false
    /// The whole phrase last said — what the band reads to VoiceOver, for braille and re-reading.
    @Published public private(set) var lastPhrase = ""
    /// The reason of the dimmed button just pressed, for whoever plays by sight.
    @Published public private(set) var card = ""
    /// Where the tutorial stands, for the program that plays it on the bench.
    @Published public private(set) var probe = ""

    /// Called whenever what the buttons show may have changed.
    public var onChange: (() -> Void)?

    private var machine: TutorialMachine
    private let progress: TutorialProgress
    private let offersTheLesson: Bool
    private weak var conductor: SpeechConductor?
    private weak var announcements: AnnouncementQueue?
    private weak var audio: (any AudioServicing)?
    private var labelOf: (String) -> String? = { _ in nil }
    private var onDeclined: () -> Void = {}
    private var started = false
    private var stopped = false
    /// The clip sounding now, so that it can be hushed.
    private var sounding: SoundID?
    /// A reason has been handed to VoiceOver and has not been said yet; and the one that
    /// came after it, if any (only the last one waits).
    private var reasonInFlight = false
    private var reasonWaiting: (text: String, step: String?)?
    private var reasonSerial = 0
    private var reasonDeadline: TimeInterval = 0
    private var subtitleTask: Task<Void, Never>?
    private var cardTask: Task<Void, Never>?

    /// - Parameters:
    ///   - offer: the croupier offers the lesson first (step 0); otherwise the tutorial was
    ///     opened from the list of tables and starts from the welcome.
    public init(script: TutorialScript, casinoID: String, offer: Bool, progress: TutorialProgress = .shared) {
        self.script = script
        self.casinoID = casinoID
        self.progress = progress
        self.offersTheLesson = offer
        self.machine = TutorialMachine(script: script, startAt: offer ? 0 : TutorialScript.firstStepFromTheList,
                                       yieldsToCursor: progress.yieldsToCursor)
    }

    /// Ties the tutorial to its table's spoken channel.
    ///
    /// - Parameters:
    ///   - labelOf: what the element with a given accessibility identifier reads right now —
    ///     the fallback for knowing where the cursor is, where the system does not say which
    ///     element it landed on.
    ///   - onDeclined: the player turned the lesson down at the offer.
    func attach(conductor: SpeechConductor, announcements: AnnouncementQueue, audio: any AudioServicing,
                labelOf: @escaping (String) -> String?, onDeclined: @escaping () -> Void) {
        self.conductor = conductor
        self.announcements = announcements
        self.audio = audio
        self.labelOf = labelOf
        self.onDeclined = onDeclined
    }

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    // MARK: - Lifecycle

    /// Runs the tutorial for as long as its table is on screen: starts it, keeps its time,
    /// and listens to where VoiceOver's cursor goes.
    func run() async {
        guard !started else { return }
        started = true
        machine.voiceOver = announcements?.isVoiceOverRunning ?? false
        AnnouncementQueue.cursorObserver = { [weak self] identifier, text, ours in
            self?.cursorArrived(identifier: identifier, text: text, ours: ours)
        }
        if offersTheLesson { progress.markOffered(script.game, at: casinoID) }
        Diagnostics.shared.record("t.begin", ["game": script.game.rawValue, "offer": offersTheLesson,
                                             "yields": machine.yieldsToCursor, "vo": machine.voiceOver])
        apply(machine.start(at: now))
        while !Task.isCancelled, !stopped {
            try? await Task.sleep(nanoseconds: 100_000_000)
            if Task.isCancelled || stopped { break }
            machine.voiceOver = announcements?.isVoiceOverRunning ?? false
            apply(machine.tick(at: now))
        }
        stop()
    }

    /// The table is closing: no phrase outlives it (D-128).
    func stop() {
        guard !stopped else { return }
        stopped = true
        AnnouncementQueue.cursorObserver = nil
        hush(fade: 0.1)
        subtitleTask?.cancel()
        cardTask?.cancel()
    }

    // MARK: - What the table tells, and asks

    /// Whether the table may present this moment now. While a step is in progress it may not.
    func permits(_ moment: TutorialMoment) -> Bool {
        let (allowed, effects) = machine.permits(moment, at: now)
        apply(effects)
        return allowed || stopped
    }

    /// Waits until the moment may be presented. The table's consumer calls it before every
    /// event, every turn it offers and every box it opens: this is what keeps the opponents'
    /// moves out of the croupier's explanations — in the consumer, where rhythm lives.
    func hold(until moment: TutorialMoment, unless gone: () -> Bool) async {
        while !permits(moment), !gone(), !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 30_000_000)
        }
    }

    /// The table has presented a moment and said what it had to say about it.
    func presented(_ moment: TutorialMoment) {
        apply(machine.presented(moment, at: now))
    }

    /// The box holds a new value (nil: it has closed).
    func valueChanged(_ value: TutorialValue?) {
        apply(machine.valueChanged(value, at: now))
    }

    /// What pressing a control means right now. Asking changes nothing.
    func verdict(for control: TutorialControl) -> TutorialVerdict {
        machine.verdict(for: control)
    }

    /// A dimmed control was pressed: it does not act, it says why.
    func refuse(_ control: TutorialControl) {
        var lasts: TimeInterval = 0
        if case let .refused(key) = machine.verdict(for: control) { lasts = AnnouncementQueue.speakTime(said(key)) }
        apply(machine.refused(control, reasonLasts: lasts, at: now))
    }

    /// The control the step asks for was pressed, and the game took the press.
    func accepted(_ control: TutorialControl) {
        dismissCard()
        apply(machine.activated(control, at: now))
    }

    /// The cards the step asks the player to exchange, at the Draw.
    var cardsToChange: Set<Card>? {
        if case let .cards(cards) = machine.target { return cards }
        return nil
    }

    /// The cards the step asks the player to select, in the Machiavelli's box.
    var cardsAsked: Set<Card>? { cardsToChange }

    /// Where the cards a step asks for are many among many (the Machiavelli's ribbon), the
    /// table names the elements for whoever plays by reading the probe: the ones still to
    /// select, and one the step does not ask for.
    var elementsToPick: (() -> (asked: [String], other: String?))?

    public var subtitlesOn: Bool { machine.subtitles }
    public var isOver: Bool { machine.isOver }

    // MARK: - What a button shows

    /// How a control looks and reads at this instant. `name` is what it reads at the real table.
    public func face(for control: TutorialControl, name: String) -> TutorialButtonFace {
        switch machine.face(for: control) {
        case .expected:
            let accepting = machine.acceptingIndex(for: control).map { script.steps[$0] }
            let hint = accepting.flatMap { $0.kind == .says ? nil : said(script.phraseKey($0, .rep1)) } ?? ""
            let lit = machine.subtitles || accepting?.kind == .choose
            return TutorialButtonFace(label: name, hint: hint, isDimmed: false, isHighlighted: lit)
        case let .dimmed(key):
            return TutorialButtonFace(label: uiLocalized("tutorial.label.format", name, said(key)),
                                      hint: "", isDimmed: true, isHighlighted: false)
        case .free:
            return TutorialButtonFace(label: name, hint: "", isDimmed: false, isHighlighted: false)
        }
    }

    // MARK: - Effects

    private func apply(_ effects: [TutorialEffect]) {
        for effect in effects {
            switch effect {
            case let .say(key, line, serial):
                say(key, line: line, serial: serial)
            case let .hush(fade):
                hush(fade: fade)
            case let .refuse(control, reasonKey):
                refuse(control, reasonKey: reasonKey)
            case .subtitles:
                break                                   // read off the machine in `refresh`
            case .lessonDeclined:
                Diagnostics.shared.record("t.declined", ["game": script.game.rawValue])
                onDeclined()
            case .reachedLastStep:
                progress.markDone(script.game, at: casinoID)
            case let .trace(kind, fields):
                Diagnostics.shared.record(kind, fields)
            }
        }
        refresh()
    }

    /// Hands a phrase to the table's conductor: the croupier's clip, or — where there is no
    /// file — the same words as a promised line of VoiceOver (meccanismo, §7.6).
    private func say(_ key: String, line: TutorialLine, serial: Int) {
        guard let conductor, let audio, !stopped else { return }
        let shown = uiLocalized(key)
        let spoken = said(key)
        // A name that is in no bundle stands for "no clip": the conductor then says the fallback.
        let clip = SoundID(clipName(key) ?? "tutorial.no.clip")
        let isClip = audio.isAvailable(clip)
        conductor.say(lead: clip, leadCategory: .croupier, fallback: spoken, priority: .high,
                      reason: "tutorial",
                      waitsForThePlayer: true,
                      withdrawn: { [weak self] in self.map { $0.machine.phraseSerial != serial || $0.stopped } ?? true },
                      started: { [weak self] duration in
                          self?.phraseStarted(serial: serial, key: key, shown: shown, spoken: spoken,
                                              clip: isClip ? clip : nil, duration: duration)
                      },
                      finished: { [weak self] in self?.phraseEnded(serial: serial, key: key) })
    }

    private func phraseStarted(serial: Int, key: String, shown: String, spoken: String,
                               clip: SoundID?, duration: TimeInterval?) {
        guard serial == machine.phraseSerial, !stopped else {
            // Taken back in the instant it started: it does not sound over what came next. The
            // clip is started right after this call, so it is stopped a turn of the runloop later.
            if let clip {
                let fade = machine.timing.fade
                DispatchQueue.main.async { [weak self] in self?.audio?.stop(clip, fade: fade) }
            }
            return
        }
        let length = duration ?? AnnouncementQueue.speakTime(spoken)
        machine.phraseStarted(serial: serial, duration: length, isClip: clip != nil, at: now)
        sounding = clip
        lastPhrase = shown
        Diagnostics.shared.record("t.phrase.start",
            ["key": key, "step": machine.step?.id ?? "", "clip": clip?.rawValue ?? "",
             "duration": length, "text": spoken])
        showSubtitles(shown, over: length, serial: serial)
        refresh()
    }

    private func phraseEnded(serial: Int, key: String) {
        Diagnostics.shared.record("t.phrase.end", ["key": key, "current": serial == machine.phraseSerial])
        guard serial == machine.phraseSerial else { return }
        sounding = nil
        apply(machine.phraseEnded(serial: serial, at: now))
        // From here the silence is the player's: the croupier has said what he wanted (D-106).
        if machine.phase == .listening, let step = machine.step {
            Diagnostics.shared.record("ui.suspend", ["kind": "tutorial", "step": step.id])
        }
    }

    private func hush(fade: TimeInterval) {
        guard let clip = sounding else { return }
        sounding = nil
        audio?.stop(clip, fade: fade)
    }

    /// The screen answers, not the croupier: the refusal cue, then the reason as a promised
    /// line of VoiceOver — so the reasons cost no credits and can be rewritten without audio
    /// (meccanismo, §9). Whoever plays by sight reads it on the card.
    ///
    /// ONE reason at a time. A reason answers a press, and only the last press is still a
    /// question: while one reason is on its way to the player's ear a newer one waits, and
    /// replaces whichever was waiting before it; a reason whose step is over is not said at
    /// all. Without this a player who tried three dimmed buttons heard three reasons in a row,
    /// the last of them two steps later (bench trace, December 2026).
    private func refuse(_ control: TutorialControl, reasonKey: String) {
        audio?.play(SoundCatalog.uiCancel, category: .ui)
        let reason = (text: said(reasonKey), step: machine.step?.id)
        // Every wait has a ceiling (principle 6): a reason whose end never came back does not
        // keep the next one waiting for ever.
        if reasonInFlight, now < reasonDeadline { reasonWaiting = reason } else { say(reason: reason) }
        let text = uiLocalized(reasonKey)
        card = text
        cardTask?.cancel()
        cardTask = Task { [weak self] in
            let seconds = max(3.0, AnnouncementQueue.speakTime(text))
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            if !Task.isCancelled { self?.card = "" }
        }
    }

    private func say(reason: (text: String, step: String?)) {
        guard let announcements, !stopped else { return }
        reasonInFlight = true
        reasonSerial += 1
        let mine = reasonSerial
        reasonDeadline = now + AnnouncementQueue.longestHold + AnnouncementQueue.speakTime(reason.text) * 2
        Diagnostics.shared.record("t.reason", ["step": reason.step ?? "", "text": reason.text])
        announcements.enqueue(reason.text, priority: .high) { [weak self] in
            guard let self, self.reasonSerial == mine else { return }       // a later one took over
            self.reasonInFlight = false
            // The one that waited is said only if it still answers something: same step.
            if let next = self.reasonWaiting, next.step == self.machine.step?.id { self.say(reason: next) }
            self.reasonWaiting = nil
        }
    }

    private func dismissCard() {
        guard !card.isEmpty else { return }
        cardTask?.cancel()
        card = ""
    }

    // MARK: - The cursor

    private func cursorArrived(identifier: String?, text: String, ours: Bool) {
        guard !stopped else { return }
        var element = identifier.flatMap { $0.isEmpty ? nil : $0 }
        // Where the system does not say which element it is, what it READS says it: the
        // element the step is waiting for is recognised by its label (meccanismo, §6.1).
        if element == nil, case let .cursor(target)? = machine.step?.goal,
           let label = labelOf(target), Self.reads(text, as: label) {
            element = target
        }
        let reading = AnnouncementQueue.speakTime(text) * AnnouncementQueue.landingReadMargin
        apply(machine.cursorArrived(on: element, readFor: reading, ours: ours, at: now))
    }

    /// Whether what VoiceOver read is that label: the same words, give or take punctuation,
    /// or the label followed by a trait or a hint.
    static func reads(_ heard: String, as label: String) -> Bool {
        func plain(_ text: String) -> String {
            text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { !$0.isEmpty }.joined(separator: " ")
        }
        let h = plain(heard), l = plain(label)
        return !l.isEmpty && (h == l || h.hasPrefix(l + " "))
    }

    // MARK: - Subtitles

    /// One clause at a time, from full stop to full stop, while the croupier says it; the
    /// last one — the instruction — stays until the step closes (D-141). Where a clause
    /// changes is estimated in proportion to its length: the files have not been measured.
    private func showSubtitles(_ text: String, over duration: TimeInterval, serial: Int) {
        subtitleTask?.cancel()
        let clauses = Self.clauses(of: text)
        guard !clauses.isEmpty else { return }
        let total = Double(clauses.reduce(0) { $0 + $1.count })
        subtitleTask = Task { [weak self] in
            for clause in clauses {
                guard let self, !Task.isCancelled, self.machine.phraseSerial == serial else { return }
                self.subtitle = clause
                self.refresh()
                let share = duration * Double(clause.count) / max(total, 1)
                try? await Task.sleep(nanoseconds: UInt64(share * 1_000_000_000))
            }
        }
    }

    /// The clause on show, whether or not the band shows it.
    private var subtitle = ""

    static func clauses(of text: String) -> [String] {
        var clauses: [String] = []
        var current = ""
        for character in text {
            current.append(character)
            if character == "." || character == "?" {
                let clause = current.trimmingCharacters(in: .whitespaces)
                if !clause.isEmpty { clauses.append(clause) }
                current = ""
            }
        }
        let rest = current.trimmingCharacters(in: .whitespaces)
        if !rest.isEmpty { clauses.append(rest) }
        return clauses
    }

    // MARK: - What the views read

    private func refresh() {
        let step = machine.step
        if machine.phase == .waiting || machine.isOver { subtitle = "" }
        // At a choice the two options are written large, for whoever cannot hear the
        // croupier — before subtitles have even been chosen (meccanismo, §10).
        var shown = machine.subtitles ? subtitle : ""
        if let step, step.kind == .choose, machine.phase != .waiting {
            shown = uiLocalized("tutorial.\(script.game.rawValue).\(step.id.lowercased()).choice")
        }
        if band != shown { band = shown }
        let readable = machine.subtitles && !(step?.kind == .choose)
        if bandIsReadable != readable { bandIsReadable = readable }
        if BenchLaunch.isBenchRun { updateProbe() }
        onChange?()
    }

    private func updateProbe() {
        guard let step = machine.step else {
            let state = machine.declined ? "declined" : "over"
            if probe != state { probe = state }
            return
        }
        var parts = ["step=\(step.id)", "kind=\(step.kind.rawValue)", "phase=\(phaseName)",
                     "expect=\(machine.expectedControls.map(\.id).joined(separator: ","))",
                     "reps=\(machine.repeatsSaid)", "subs=\(machine.subtitles ? 1 : 0)"]
        if case let .cursor(target) = step.goal { parts.append("find=\(target)") }
        if case let .choice(yes, no, _) = step.goal { parts += ["yes=\(yes.id)", "no=\(no.id)"] }
        if case let .amount(wanted)? = machine.target { parts.append("target=\(wanted)") }
        if case let .cards(cards)? = machine.target {
            parts.append("cards=\(cards.map { "\($0.rank.rawValue)-\($0.suit.rawValue)" }.sorted().joined(separator: ","))")
        }
        if case let .amount(value)? = machine.value { parts.append("value=\(value)") }
        if let picks = elementsToPick?(), !picks.asked.isEmpty || picks.other != nil {
            parts.append("pick=\(picks.asked.joined(separator: ","))")
            if let other = picks.other { parts.append("other=\(other)") }
        }
        let dimmed = step.dimmed.keys.filter { if case .dimmed = machine.face(for: $0) { return true } else { return false } }
        let action = script.actionControls.filter { if case .dimmed = machine.face(for: $0) { return true } else { return false } }
        parts.append("dim=\(Set(dimmed + action).map(\.id).sorted().joined(separator: ","))")
        let text = parts.joined(separator: ";")
        if probe != text { probe = text }
    }

    private var phaseName: String {
        switch machine.phase {
        case .waiting: return "waiting"
        case .due: return "due"
        case .speaking: return "speaking"
        case .yielded: return "yielded"
        case .breathing: return "breathing"
        case .listening: return "listening"
        case .over: return "over"
        }
    }

    // MARK: - Words

    /// What VoiceOver says for a key: its phonetic writing where there is one.
    private func said(_ key: String) -> String {
        let phonetic = uiLocalized(key + ".say")
        return phonetic == key + ".say" ? uiLocalized(key) : phonetic
    }

    /// The audio file of a phrase, where the language has one.
    private func clipName(_ key: String) -> String? {
        let name = uiLocalized(key + ".clip")
        return name == key + ".clip" || name.isEmpty ? nil : name
    }
}
