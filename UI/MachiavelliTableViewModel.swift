// MachiavelliTableViewModel.swift
// =====================================================================
// Owns the Machiavelli match (human + one or two bots chosen by the progressive
// matchmaker, D-070), turns its code-speed event stream into a human-paced observable
// `MachiavelliTableState`, narrates it through the shared spoken channel, and drives the
// human's turn — a SEQUENCE of transformations (compose in the box / drag onto the
// table) closed by a terminal (Pass / Draw), D-072.
//
// The human's in-progress arrangement lives in a `MachiavelliWorkspace`. Both input
// modes mutate it and query the ENGINE PREDICATE (`MachiavelliRules`) for legality —
// no validity logic here (D-072). On a terminal the view model submits a
// `MachiavelliTurnPlan` to the `HumanMachiavelliTurnProvider`; the driver validates it
// against the turn-start snapshot and applies it. No game logic here.
//
// Reuses the shared infrastructure exactly: `SpeechConductor` + `AnnouncementQueue`,
// the app VoiceOver mode's adaptive pacing (D-034), `HandGate`, `GameOutcome`,
// `EndOverlay`. The audible wait (a bot thinking) is filled by the ambient director on
// the ambient channel, never by an announcement (D-072).

import Foundation
import GameWorld
import GameEngine
import Audio

/// One card in the composition box's scrollable chain: an instance index, its card, and
/// whether it is a hand card (upper part of the chain) or a table card (after the divider).
public struct MachiavelliChainCard: Equatable, Sendable, Identifiable {
    public let index: Int
    public let card: Card
    public let isHand: Bool
    public var id: Int { index }
}

/// The state of the modal composition box (D-074). The lower half is a single
/// horizontal RIBBON — a pure linear sequence, the most legible structure for a player
/// who navigates by swipe (the gesture is linear, so the structure should be too, no
/// translation between the two): first the ordered HAND cards, then a "tavolo" divider,
/// then each laid COMBINATION preceded by its own TITLED divider (same title as the
/// table-edge knob), so the table's structure arrives while scrolling instead of having
/// to be rebuilt from memory. The upper half is the SELECTION (the pool). Selection is
/// kept in selection order so the pool reads in the order the player built it.
public struct MachiavelliBoxState: Equatable, Sendable {
    /// The hand cards, ordered (ribbon: before the "tavolo" divider).
    public var handCards: [MachiavelliChainCard]
    /// Each laid combination's cards, in canonical order (ribbon: each preceded by its
    /// own titled divider).
    public var tableGroups: [[MachiavelliChainCard]]
    public var selected: [Int]           // instance indices, in selection order

    public func isSelected(_ index: Int) -> Bool { selected.contains(index) }
    /// Every ribbon card, flat (hand then table), for index lookups.
    public var allCards: [MachiavelliChainCard] { handCards + tableGroups.flatMap { $0 } }

    // MARK: Jump-between-dividers anchors (D-075)
    /// The ribbon's divider anchors: the "tavolo" divider (index 0) plus one per laid
    /// combination (1…n). The JUMP gesture moves focus between them.
    public var dividerCount: Int { 1 + tableGroups.count }
    /// The next anchor after `index`, or `nil` at the last (clamped at the far end).
    public func nextDivider(from index: Int) -> Int? { index < dividerCount - 1 ? index + 1 : nil }
    /// The previous anchor before `index`, or `nil` at the "tavolo" divider (clamped).
    public func previousDivider(from index: Int) -> Int? { index > 0 ? index - 1 : nil }
    public var selectedCards: [Card] {
        selected.compactMap { idx in allCards.first { $0.index == idx }?.card }
    }
    public var poolEntries: [MachiavelliChainCard] {
        selected.compactMap { idx in allCards.first { $0.index == idx } }
    }
}

@MainActor
public final class MachiavelliTableViewModel: ObservableObject {

    @Published public private(set) var state: MachiavelliTableState
    /// The human's in-progress arrangement, non-nil while it is their turn. (Internal:
    /// `MachiavelliWorkspace` is a UI implementation detail, consumed only by the view.)
    @Published private(set) var workspace: MachiavelliWorkspace?
    /// The composition box, non-nil while "Piazza" is open.
    @Published public private(set) var box: MachiavelliBoxState? {
        // Every dismissal path — confirm, cancel, tap on the scrim — passes
        // through here, so the focus hand-off is declared once (D-092).
        // And the landing it causes is declared to the spoken channel there and then, so
        // a line said before the view has rendered waits for it too (D-122).
        didSet {
            guard oldValue != nil, box == nil else { return }
            focusReturnToken += 1
            AnnouncementQueue.landingAsked()
            tutorial?.valueChanged(nil)
            tutorial?.presented(.boxClosed)
        }
    }
    /// Bumped when a modal box closes, so the hero zone can claim VoiceOver
    /// focus back from the button that just ceased to exist (D-092).
    @Published public private(set) var focusReturnToken = 0
    @Published public private(set) var outcome: GameOutcome? {
        // The overlay lands VoiceOver on its message: the session's last line waits for it
        // to be read instead of being cut by it (D-122).
        didSet { if outcome != nil { AnnouncementQueue.landingAsked() } }
    }
    @Published public private(set) var pendingLeave = false

    public let names: [Int: String]
    public let heroSeatID = 0
    public let returnLabel: String

    /// The session driver, kept here from the initializer until `run()` takes it
    /// out and becomes its one owner (D-116, see `OwnedSlot`).
    private let session: OwnedSlot<MachiavelliSessionDriver>
    private let human = HumanMachiavelliTurnProvider()
    // Internal (not private) so a test can observe the spoken channel, as at the other
    // fast table (D-098).
    let announcements = AnnouncementQueue()
    private let gate = HandGate()
    private let fastMode: Bool
    /// The safety belt (D-106). Zero settle under `-uiTesting`, where input
    /// comes from a program rather than a finger.
    private var readiness: InputReadiness
    private let audio: AudioServicing
    private let audioDirector: MachiavelliAudioDirector
    private let conductor: SpeechConductor
    /// The opponents' colour sounds (D-133).
    private let colour: MachiavelliColour
    private let mode: AppVoiceOverMode
    private let buyIn: Int
    private let onLeave: (Int) -> Void
    private let progress: MachiavelliProgressStore
    private let casinoAudio: CasinoAudio

    /// The tutorial played at this table, or nil at a table played for the buy-in (D-160).
    /// With one, the table plays the prepared game against a scripted Studente and asks the
    /// tutorial before presenting anything — nothing else about the table changes.
    public let tutorial: TutorialDirector?
    private let prepared: PreparedMachiavelliGame?
    /// Bumped whenever what the tutorial shows on the buttons may have changed.
    @Published public private(set) var tutorialRevision = 0

    private var leaveAfterHand = false
    /// Set once the player has stood up: stop narrating, never offer another turn (D-086).
    private var hasLeft = false
    private var eventQueue: [MachiavelliEventPayload] = []
    /// How much of what just happened the player has NOT been shown yet (D-106).
    var undeliveredCount: Int { eventQueue.count }
    private var streamFinished = false
    private var turnContinuation: CheckedContinuation<Void, Never>?
    /// The context the human's current turn started from (for "restart turn").
    private var turnContext: MachiavelliBotContext?
    /// The game winner and the hero's final score, captured at game end for the refund.
    private var gameWinnerID: Int?
    private var heroFinalScore = 0

    /// - Parameter seed: `nil` (production) → fresh random cards every deal (D-047); a
    ///   fixed value makes the whole match deterministic (tests/previews).
    public init(seed: UInt64? = nil, fastMode: Bool = false,
                audio: AudioServicing = NullAudioService(),
                mode: AppVoiceOverMode,
                rules: MachiavelliTableRules = .clockTower,
                casinoAudio: CasinoAudio = .clockTower,
                progress: MachiavelliProgressStore = InMemoryMachiavelliProgress(),
                returnLabel: String,
                tutorial: TutorialDirector? = nil,
                onDeclineTutorial: @escaping () -> Void = {},
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.tutorial = tutorial
        self.casinoAudio = casinoAudio
        let prepared = tutorial == nil ? nil : ClockTowerTutorialHands.machiavelli
        self.prepared = prepared
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.buyIn = rules.buyIn
        self.returnLabel = returnLabel
        self.onLeave = onLeave
        self.progress = progress

        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        var names = [0: uiLocalized("machiavelli.name.you")]
        var characters: [Int: MachiavelliCharacter] = [:]
        let opponentCount: Int
        if let prepared {
            // The tutorial's table: ONE opponent, the Studente, who does what is written for
            // him (D-142). The matchmaker is not asked, and the games-played counter is
            // neither read nor advanced: the lesson is not an encounter.
            opponentCount = 1
            characters[1] = .student
            names[1] = uiLocalized(Self.nameKey(for: .student))
            self.session = OwnedSlot(prepared.makeDriver(hero: human))
        } else {
            // The progressive matchmaker picks ONE or TWO opponents by games played (D-070).
            let opponents = MachiavelliMatchmaker.opponents(gamesPlayed: progress.loadGamesPlayed(),
                                                            seed: rootSeed &* 2_654_435_761)
            var assignments = [MachiavelliSeatAssignment(position: 0, playerID: 0, provider: human)]
            for (offset, personality) in opponents.enumerated() {
                let id = offset + 1
                assignments.append(MachiavelliSeatAssignment(
                    position: id, playerID: id,
                    provider: MachiavelliBotTurnProvider(
                        HeuristicMachiavelliBot(personality: personality, seed: UInt64(id) * 101 &+ rootSeed))))
                let character = Self.character(for: personality)
                characters[id] = character
                names[id] = uiLocalized(Self.nameKey(for: character))
            }
            opponentCount = opponents.count
            self.session = OwnedSlot(MachiavelliSessionDriver(capacity: opponents.count + 1, seats: assignments,
                                                              handSize: rules.handSize, seed: seed))
        }
        self.names = names

        // The Machiavelli bed is the casino's PER-GAME override (clockwork, D-073): a
        // long cognitive turn is played on the audio channel by the blind player, so a
        // developing classical bed would compete with the listening.
        self.audioDirector = MachiavelliAudioDirector(audio: audio, heroSeatID: 0,
                                                      beds: casinoAudio.ambient(forGame: "machiavelli"),
                                                      seed: rootSeed, fastMode: fastMode)
        self.conductor = SpeechConductor(audio: audio, queue: announcements)
        // In a tutorial the opponents' colour is off: an empty palette is silence (D-140).
        self.colour = MachiavelliColour(heroSeatID: 0, characters: characters, seed: rootSeed &+ 333,
                                        voices: tutorial == nil ? .clockTower : MachiavelliVoices())

        // A placeholder roster until `sessionBegan` rebuilds it (hero + the opponents).
        self.state = MachiavelliTableState(
            seats: Array(0...opponentCount).map { MachiavelliSeatPresentation(id: $0, position: $0) },
            heroSeatID: 0, phase: .idle)

        if let tutorial {
            // In a tutorial a line takes its time even with nobody listening: the keeper's
            // words may be all there is, written in the subtitles (D-141).
            announcements.pacedWhenSilent = true
            tutorial.attach(conductor: conductor, announcements: announcements, audio: audio,
                            labelOf: { [weak self] identifier in self?.tutorialLabel(of: identifier) },
                            onDeclined: onDeclineTutorial)
            tutorial.elementsToPick = { [weak self] in self?.tutorialPicks ?? ([], nil) }
            tutorial.onChange = { [weak self] in self?.tutorialRevision &+= 1 }
        }
    }

    private static func character(for p: Personality) -> MachiavelliCharacter {
        switch p.name {
        case Personality.machiavelliProfessor.name: return .professor
        case Personality.machiavelliAdult.name:     return .adult
        default:                                    return .student
        }
    }
    private static func nameKey(for c: MachiavelliCharacter) -> String {
        switch c {
        case .student:   return "machiavelli.name.student"
        case .adult:     return "machiavelli.name.adult"
        case .professor: return "machiavelli.name.professor"
        }
    }

    // MARK: - Leaving

    /// The player stands up IMMEDIATELY, mid-hand or not (D-086). Walking away is a
    /// decision, not a request: it costs whatever is already committed, and keeps only
    /// what is unambiguously the player's. The human provider is abandoned so the turn
    /// suspended right now — and every one still to come — resolves at once and the
    /// driver finishes at code speed.
    public func requestLeave() {
        guard !hasLeft else { return }
        hasLeft = true
        leaveAfterHand = true
        pendingLeave = false
        if let tutorial {
            // Leaving is always allowed, at any step. Nothing was staked: the player's own
            // chips are what they were (D-142), and nothing is cashed out.
            tutorial.accepted(.leave)
            tutorial.stop()
            Task { await human.abandon() }
            onLeave(0)
            return
        }
        // MACHIAVELLI ECONOMY (D-086): here the buy-in IS what is in the pot, and the
        // refund (D-075) is earned by playing the hand OUT — it rewards how well you
        // played, measured on a final score that an abandoned match does not have.
        // So walking away FORFEITS the stake entirely: the faithful analogue of losing
        // the chips you already pushed in, and non-gameable (no leaving at a good moment
        // to bank a partial refund). The refund mechanic itself is untouched.
        let remaining = 0
        Task { await human.abandon() }
        onLeave(remaining)
    }
    /// Chips to cash out at game end: full buy-in if the hero WON (prestige, D-072), else
    /// the score-based partial REFUND (D-075). Whoever GOES OUT wins; the loser recovers a
    /// share of the buy-in by how well they played.
    private var cashOut: Int {
        MachiavelliRefund.cashOut(won: gameWinnerID == heroSeatID, score: heroFinalScore, buyIn: buyIn)
    }
    public func returnToCasino() { onLeave(cashOut) }

    // MARK: - Lifecycle

    public func run() async {
        guard let driver = session.take() else { return }   // a session runs once
        let display = await driver.events(as: .player(heroSeatID))
        let audioStream = await driver.events(as: .spectator)
        // The four parts of a session, side by side. They used to be the children of
        // a task group; `async let` is the same structured concurrency — same tasks,
        // same order, same cancellation — and it lets the driver, taken out of its
        // slot just above, be HANDED to the producer: its one owner from here on (D-116).
        async let relaying: Void = relay(display)
        async let producing: Void = produce(driver)
        async let consuming: Void = consume()
        async let narrating: Void = audioDirector.run(audioStream)
        async let teaching: Void = tutorial?.run() ?? ()
        _ = await (relaying, producing, consuming, narrating, teaching)
    }

    private func relay(_ stream: AsyncStream<MachiavelliSessionEvent>) async {
        for await event in stream { eventQueue.append(event.payload) }
        streamFinished = true
    }

    private func produce(_ driver: sending MachiavelliSessionDriver) async {
        if let prepared {
            // The tutorial's game: one hand, from its prepared shoe (D-142). After it the table
            // stays as it is until the player stands up: nothing more is dealt, no end-of-game
            // sheet comes up, and the session ends when they leave.
            await gate.acquire()
            if !Task.isCancelled, !leaveAfterHand {
                _ = try? await driver.playHand(shoe: prepared.shoe, firstToAct: prepared.firstToAct)
            }
            while !Task.isCancelled, !leaveAfterHand {
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            await driver.endSession()
            return
        }
        while !Task.isCancelled && driver.canDealNextHand {
            await gate.acquire()
            if Task.isCancelled || leaveAfterHand { break }
            _ = try? await driver.playHand()
            if leaveAfterHand { break }
        }
        await driver.endSession()
    }

    private func consume() async {
        while !Task.isCancelled, !hasLeft {
            if !eventQueue.isEmpty {
                await present(eventQueue.removeFirst())
            } else if await human.isWaiting, let context = await human.pendingContext {
                // D-106: the queue's emptiness was sampled BEFORE the actor hops
                // above; the relay can have appended what just happened during them.
                guard await ConsumerHandoff.isCaughtUp({ self.eventQueue.isEmpty }) else { continue }
                await runHumanTurn(context)
            } else if streamFinished {
                break
            } else {
                try? await Task.sleep(nanoseconds: 30_000_000)
            }
        }
    }

    // MARK: - Presenting events (human paced)

    /// The moment of the game an event is, for a tutorial that may be waiting for it: the
    /// card the player drew, what an opponent did with their turn, the end of the game.
    func tutorialMoment(_ payload: MachiavelliEventPayload) -> TutorialMoment {
        switch payload {
        case .handBegan: return .handStarted
        case let .privateDraw(seatID, _): return seatID == heroSeatID ? .newCards : .other
        case let .tableChanged(seatID, _, _, _): return seatID == heroSeatID ? .other : .acted
        case let .playerDrew(seatID, _): return seatID == heroSeatID ? .other : .acted
        case .handEnded: return .showdown
        case .matchEnded: return .handEnded
        default: return .other
        }
    }

    private func present(_ payload: MachiavelliEventPayload) async {
        // In a tutorial nothing is presented in the middle of a step: the consumer asks first,
        // and waits (D-140). The producer has long since run on; rhythm lives here.
        let moment = tutorialMoment(payload)
        if let tutorial {
            await tutorial.hold(until: moment, unless: { self.hasLeft })
            if hasLeft { return }
        }
        defer { tutorial?.presented(moment) }
        diag("ui.present", ["event": String(describing: payload).prefix(200).description])
        switch payload {
        case .handBegan:
            conductor.handBegan()
            colour.handBegan()
            state = MachiavelliTableReducer.reduce(state, payload)
            let v = tableVoice(.handStart)
            let heroCount = state.seat(heroSeatID)?.handCount ?? 0
            // Specific content → synthesis carries it; the mp3 (when produced) is a
            // spoken flourish before it. No register fallback, so no D-051 double-speak.
            conductor.say(lead: v.sound, synthesis: MachiavelliSpeechMap.newHand(count: heroCount),
                          priority: taught(.medium), reason: "hand-start")
            await pace(0.8, spoke: true)

        case let .tableChanged(seatID, table, placed, rearranged):
            let oldMelds = state.melds
            state = MachiavelliTableReducer.reduce(state, payload)
            var spoke = false
            if seatID != heroSeatID {
                speakOpponentMeld(seatID: seatID, oldMelds: oldMelds, newMelds: table,
                                  placed: placed, rearranged: rearranged)
                // The colour of the move goes AFTER the line that says it — the promised
                // line (D-120) — and only on a channel with nothing else waiting (D-133).
                sayColour(colour.moved(seat: seatID, placed: !placed.isEmpty, rearranged: rearranged))
                spoke = true
            } else if rearranged {
                // The HUMAN rearranged existing combinations → an audible confirmation cue
                // (player-shift, D-081). A plain new meld stays silent (the box confirmed it).
                let v = tableVoice(.playerShift)
                conductor.say(lead: v.sound, synthesis: MachiavelliSpeechMap.youRearranged(),
                              priority: taught(.medium), reason: "player-shift")
                spoke = true
            }
            await pace(0.6, spoke: spoke)

        case let .playerDrew(seatID, _):
            state = MachiavelliTableReducer.reduce(state, payload)
            let spoke = seatID != heroSeatID
            if spoke {
                let v = tableVoice(.drew)
                conductor.say(lead: v.sound, synthesis: MachiavelliSpeechMap.opponentDrew(name: name(seatID)),
                              priority: MachiavelliSpeechMap.opponentMovePriority, reason: "opp-drew")
            }
            await pace(0.5, spoke: spoke)

        case let .privateDraw(seatID, card):
            // THE CARD THE PLAYER HAS JUST DRAWN, said at once (D-126): a sighted player sees
            // it enter the hand. And said BEFORE what comes next: the consumer waits for the
            // line to have been heard before it presents the opponent's turn, so the order in
            // the ear is always this card, then the opponent's move, then the turn (D-120).
            state = MachiavelliTableReducer.reduce(state, payload)
            let own = seatID == heroSeatID
            if own {
                let v = tableVoice(.playerDrew)
                conductor.say(lead: v.sound, synthesis: MachiavelliSpeechMap.youDrew(card),
                              priority: MachiavelliSpeechMap.ownDrawPriority, reason: "own-draw")
            }
            await pace(0.12, spoke: own)

        case .handEnded:
            state = MachiavelliTableReducer.reduce(state, payload)
            speakHandEnd(payload)
            sayColour(colour.handEnded())          // who closed, after the scores (D-133)
            await gate.release()
            await pace(1.2, spoke: true)

        case let .matchEnded(winnerID, _, finalScores):
            state = MachiavelliTableReducer.reduce(state, payload)
            gameWinnerID = winnerID                       // whoever went out won (D-075)
            heroFinalScore = finalScores[heroSeatID] ?? 0
            let v = tableVoice(.matchEnd)
            conductor.say(lead: v.sound,
                          synthesis: MachiavelliSpeechMap.matchResult(heroWon: winnerID == heroSeatID,
                                                                      winnerName: name(winnerID)),
                          priority: .high, reason: "match-end")
            await pace(0.6, spoke: true)

        case .sessionEnded:
            state = MachiavelliTableReducer.reduce(state, payload)
            finishSession()

        case let .playerWentOut(seatID):
            colour.wentOut(seat: seatID)
            state = MachiavelliTableReducer.reduce(state, payload)
            await pace(0.12, spoke: false)

        case .botThinkingBegan, .botThinkingEnded, .turnBegan, .turnEnded, .privateHand,
             .handDealt, .sessionBegan:
            // Reflected in state (thinking flag, hand, active seat); the ambient director
            // fills the audible wait. No spoken line here.
            state = MachiavelliTableReducer.reduce(state, payload)
            await pace(0.12, spoke: false)
        }
    }

    /// Human pacing between events, coordinated with the SPOKEN CHANNEL (D-074). The
    /// discipline the poker tables already have, applied to Machiavelli: after an event
    /// that SPOKE, wait for the serial spoken channel (conductor + queue) to be quiet
    /// before advancing — in BOTH VoiceOver modes — so consecutive announcements never
    /// step on / truncate each other. Non-speaking events keep the fluid fixed pause
    /// (mode OFF) or the adaptive wait (mode ON). The wait is bounded by
    /// `SpokenChannelPacing`'s anti-freeze safeguard (a backstop above the longest voice,
    /// NOT a speech budget — D-056/D-068), so a stuck voice can never freeze the UI.
    /// Pace to the ear whenever anyone is listening (iOS VoiceOver or app mode), D-108.
    private var isListening: Bool { mode.isEnabled || announcements.isVoiceOverRunning }

    private func pace(_ human: Double, spoke: Bool) async {
        announcements.pacedWhenSilent = mode.isEnabled || tutorial != nil
        // In a tutorial the table waits for the spoken channel always, VoiceOver or not: the
        // keeper speaks anyway.
        if isListening || spoke || tutorial != nil {
            await awaitSpokenChannelQuiet()
        } else {
            await pause(human)
        }
    }

    private func awaitSpokenChannelQuiet() async {
        _ = await SpokenChannelPacing.awaitQuiet(
            isQuiet: { self.conductor.isIdle && self.announcements.isQuiet },
            isCancelled: { Task.isCancelled },
            maxWait: SpokenChannelPacing.adaptiveMaxWait(channelRemaining: self.conductor.channelRemaining),
            label: "machiavelli")
    }

    // MARK: - Speech helpers

    /// The keeper's table clip for a cue. In a tutorial it sounds only if the table's
    /// announcements have the voice of the tutorial's phrases: two voices in one game would be
    /// worse than a silent one, and the script names every moment by itself (D-140).
    ///
    /// Only a CLIP is another voice. A cue whose file is not in the bundle is said by
    /// VoiceOver, like every other line of the table, and stays.
    private func tableVoice(_ cue: MachiavelliSpeechMap.Cue) -> (sound: SoundID?, fallbackKey: String) {
        let voice = MachiavelliSpeechMap.voice(cue)
        if tutorial != nil, !casinoAudio.tableSpeaksInTutorials, audio.isAvailable(voice.sound) {
            return (nil, voice.fallbackKey)
        }
        return (voice.sound, voice.fallbackKey)
    }

    /// In a tutorial every line of the table is promised: the keeper's next phrase is about
    /// what it said, and the player has all the time there is to hear it (D-140).
    private func taught(_ priority: AnnouncementPriority) -> AnnouncementPriority {
        tutorial == nil ? priority : .high
    }

    /// An opponent's colour sound, as an item of its own: low priority, and only on a
    /// channel with nothing else waiting (D-133).
    private func sayColour(_ sound: SoundID?) {
        guard let sound else { return }
        conductor.say(lead: sound, leadCategory: .botVoice, priority: .low,
                      reason: "bot-colour", yield: .toAnyLine)
    }

    private func name(_ id: Int) -> String { names[id] ?? "\(id)" }

    /// Announces an opponent's laid combination(s): the new melds containing their placed
    /// cards, titled. Falls back to a plain count if none can be identified.
    private func speakOpponentMeld(seatID: Int, oldMelds: [[Card]], newMelds: [[Card]],
                                   placed: [Card], rearranged: Bool) {
        let placedSet = placed
        let titles: [String] = newMelds
            .filter { meld in meld.contains { card in placedSet.contains(card) } }
            .compactMap { MachiavelliSpeechMap.meldTitle($0) }
        let line = MachiavelliSpeechMap.opponentMelded(name: name(seatID), titles: titles,
                                                       placed: placed.count, rearranged: rearranged)
        // A rearrangement of existing table combinations gets the "shift" cue; a plain new
        // combination the "meld" cue (D-081). The content already says which it is.
        let v = tableVoice(rearranged ? .opponentShift : .meld)
        conductor.say(lead: v.sound, synthesis: line,
                      priority: MachiavelliSpeechMap.opponentMovePriority, reason: "opp-meld")
    }

    private func speakHandEnd(_ payload: MachiavelliEventPayload) {
        guard case let .handEnded(_, _, handScores, _) = payload else { return }
        let entries = state.seats.sorted { $0.position < $1.position }
            .map { (name: name($0.id), points: handScores[$0.id] ?? 0) }
        let v = tableVoice(.handEnd)
        conductor.say(lead: v.sound, synthesis: MachiavelliSpeechMap.handScores(entries: entries),
                      priority: .high, reason: "hand-end")
    }

    // MARK: - The human's turn

    private func runHumanTurn(_ context: MachiavelliBotContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        if let tutorial {
            await tutorial.hold(until: .turn, unless: { self.hasLeft })
            if hasLeft { return }
        }
        turnContext = context
        workspace = MachiavelliWorkspace(hand: context.hand, table: context.table.map { $0.cards })
        state.activeSeatID = heroSeatID
        diag("ui.suspend", ["kind": "turn"])
        conductor.flushPending()
        let v = tableVoice(.yourTurn)
        // A clip that keeps quiet in a tutorial (D-140) leaves no lead: the turn is then said
        // by VoiceOver, with the words the table has for it — never left unsaid.
        let turnLine = uiLocalized(v.fallbackKey)
        conductor.say(lead: v.sound, synthesis: tutorial != nil && v.sound == nil ? turnLine : nil,
                      fallback: turnLine, priority: .high, reason: "your-turn")
        tutorial?.presented(.turn)
        await withCheckedContinuation { turnContinuation = $0 }
        workspace = nil
        box = nil
        if state.activeSeatID == heroSeatID { state.activeSeatID = nil }
    }

    /// Restarts the current turn, discarding all in-progress placements (a safe undo).
    public func restartTurn() {
        guard tutorialAllows(.boxRestart), let context = turnContext else { return }
        box = nil
        workspace = MachiavelliWorkspace(hand: context.hand, table: context.table.map { $0.cards })
        playUI(SoundCatalog.uiCancel)
        announcements.announceLiveValue(uiLocalized("machiavelli.turn.restarted"))
    }

    /// THE SAFETY BELT, correspondence half (D-106): the player may only act on a
    /// decision they are actually being SHOWN — nothing narrated may still be
    /// undelivered. Derived from published state, so the view renders with it.
    public var decisionIsShown: Bool {
        workspace != nil && turnContinuation != nil && undeliveredCount == 0
    }

    /// - Returns: whether the game took the terminal.
    @discardableResult
    private func submit(_ terminal: MachiavelliTerminal) -> Bool {
        guard let ws = workspace, let continuation = turnContinuation else { return false }
        // The terminal ENDS the turn irreversibly — passing or drawing cannot be
        // taken back — so it carries the belt (D-106).
        guard decisionIsShown, readiness.isSettled else {
            diag("ui.action", ["name": "submit", "accepted": false])
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("terminal REFUSED (shown=\(decisionIsShown) settled=\(readiness.isSettled))")
            return false
        }
        diag("ui.action", ["name": "submit", "accepted": true])
        readiness.accept()
        turnContinuation = nil
        let plan = MachiavelliTurnPlan(finalTable: ws.finalArrangement, terminal: terminal)
        workspace = nil
        box = nil
        Task {
            await human.submit(plan)
            continuation.resume()
        }
        return true
    }

    /// Why none of the three moves is available while the turn is someone else's, or `nil`
    /// on the player's own turn (D-119). It names who is playing — what a sighted player
    /// sees from the lit dot in the top band — and nothing more.
    var notYourTurnReason: String? {
        guard workspace == nil else { return nil }
        guard let playing = state.activeSeatID, playing != heroSeatID, let who = names[playing] else {
            return uiLocalized("machiavelli.blocked.turn")
        }
        return uiLocalized("machiavelli.blocked.turn.of", who)
    }

    /// Why Draw is blocked right now, or `nil` if it is available: not the player's turn,
    /// or cards already laid in this one — a fact of the turn, never advice (D-073).
    var drawBlockedReason: String? {
        if let reason = notYourTurnReason { return reason }
        return workspace?.mustDraw == false ? uiLocalized("machiavelli.draw.blocked") : nil
    }

    /// A press on a blocked button is answered, never swallowed (D-073/D-119): the
    /// rejection cue, and the reason. It changes nothing — no move is ever made here.
    private func explain(_ reason: String, blocked button: String) {
        playUI(SoundCatalog.uiCancel)
        diag("ui.blocked", ["name": button, "reason": reason])
        announcements.announceLiveValue(reason)
    }

    /// Why Pass is blocked right now, or `nil` if it is available — a DESCRIPTION of the
    /// table's state, never advice (D-073). When the table carries a broken combination,
    /// it NAMES that combination (the same thing the sighted player sees); it never says
    /// which card would repair it. This is what keeps a blind player from being stuck
    /// without knowing why or where.
    var passBlockedReason: String? {
        if let reason = notYourTurnReason { return reason }
        guard let ws = workspace else { return nil }
        if ws.canPass { return nil }
        if ws.placedCount == 0 { return uiLocalized("machiavelli.pass.blocked.nothing") }
        // Placed cards but the table is invalid → name the first broken combination.
        if let broken = ws.meldCards.first(where: { MachiavelliRules.classify($0) == nil }) {
            return uiLocalized("machiavelli.pass.blocked.invalid", MachiavelliSpeechMap.brokenTitle(broken))
        }
        return uiLocalized("machiavelli.pass.blocked")
    }

    /// End the turn by passing. Legal only with ≥1 card placed and a valid table; when
    /// blocked, it ANNOUNCES the reason (naming a broken combination) so a blind player
    /// is never stuck without information (D-073).
    public func passTurn() {
        guard tutorialAllows(.pass) else { return }
        if let reason = passBlockedReason { explain(reason, blocked: "pass"); return }
        playUI(SoundCatalog.uiConfirm)
        if submit(.meld) { tutorial?.accepted(.pass) }
    }

    /// End the turn by drawing (legal only when nothing was placed on net). Blocked, it
    /// says why — like Pass, and for the same reason (D-073/D-119).
    public func drawTurn() {
        guard tutorialAllows(.draw) else { return }
        if let reason = drawBlockedReason { explain(reason, blocked: "draw"); return }
        playUI(SoundCatalog.uiButtonTap)
        if submit(.draw) { tutorial?.accepted(.draw) }
    }

    // MARK: - The composition box (Piazza)

    /// Opens the composition box, built from the current workspace. Hypothetical: the
    /// table is untouched until a combination is confirmed (D-072).
    public func openBox() {
        guard tutorialAllows(.piazza) else { return }
        if let reason = notYourTurnReason { explain(reason, blocked: "piazza"); return }
        guard let ws = workspace else { return }
        tutorial?.accepted(.piazza)
        let handCards = ws.handCards.map { MachiavelliChainCard(index: $0.index, card: $0.card, isHand: true) }
        let tableGroups = ws.tableEntries.map { group in
            group.map { MachiavelliChainCard(index: $0.index, card: $0.card, isHand: false) }
        }
        // The box is a screen the PLAYER asked for, like the raise box of the poker tables:
        // said so in the trace, so that the landing it causes is known to be theirs.
        diag("ui.suspend", ["kind": "piazzaBox"])
        box = MachiavelliBoxState(handCards: handCards, tableGroups: tableGroups, selected: [])
        playUI(SoundCatalog.uiBoxOpen)
        if let tutorial {
            // The box lands VoiceOver on its state line: declared now, so the phrase that
            // explains the box waits for that reading even if it is asked for before the box
            // renders (D-122).
            AnnouncementQueue.landingAsked()
            tutorial.valueChanged(.cards([]))
            tutorial.presented(.boxOpened)
        }
    }

    /// Toggles a card in/out of the pool. Announces the new SELECTION STATE — describing,
    /// never advising (D-072).
    public func toggleBoxCard(_ index: Int) {
        guard var b = box else { return }
        // In a tutorial a card the step does not ask for is not selected: it says why (D-160).
        if tutorial != nil, let entry = b.allCards.first(where: { $0.index == index }) {
            guard tutorialAllows(tutorialControl(for: entry.card)) else { return }
        }
        if let pos = b.selected.firstIndex(of: index) {
            b.selected.remove(at: pos)
            playUI(SoundCatalog.uiRaiseMinus)
        } else {
            b.selected.append(index)
            playUI(SoundCatalog.uiRaisePlus)
        }
        box = b
        announcements.announceLiveValue(MachiavelliSpeechMap.describeSelection(b.selectedCards))
        tutorial?.valueChanged(.cards(Set(b.selectedCards)))
    }

    /// Whether the box's Confirm should be enabled — asked of the ENGINE predicate.
    public var boxCanConfirm: Bool {
        guard let b = box, let ws = workspace else { return false }
        return ws.selectionIsLegalCombination(b.selected)
    }

    /// Confirms the composed combination: applies it to the workspace. The turn continues.
    public func confirmBox() {
        guard tutorialAllows(.boxConfirm) else { return }
        guard let b = box, var ws = workspace, ws.selectionIsLegalCombination(b.selected) else { return }
        tutorial?.accepted(.boxConfirm)
        ws.placeCombination(b.selected)
        workspace = ws
        box = nil
        playUI(SoundCatalog.uiConfirm)
        announcements.announceLiveValue(uiLocalized("machiavelli.box.confirmed",
                                                    MachiavelliSpeechMap.meldTitle(b.selectedCards) ?? ""))
    }

    /// Closes the box without applying (the pool is discarded, the table intact).
    public func closeBox() {
        guard tutorialAllows(.boxClose) else { return }
        box = nil
        playUI(SoundCatalog.uiBoxClose)
    }

    // MARK: - The tutorial at this table (D-160)

    /// Whether the game may act on a press. A dimmed control does not act: it says why. A
    /// choice is the tutorial's own press, and the game never sees it.
    private func tutorialAllows(_ control: TutorialControl) -> Bool {
        guard let tutorial else { return true }
        switch tutorial.verdict(for: control) {
        case .refused:
            tutorial.refuse(control)
            return false
        case .expected(consumed: true):
            playUI(SoundCatalog.uiButtonTap)
            tutorial.accepted(control)
            return false
        case .expected(consumed: false), .free:
            return true
        }
    }

    /// How a button looks and reads while a tutorial is on; nil at a table played for the buy-in.
    public func tutorialFace(_ control: TutorialControl, name: String) -> TutorialButtonFace? {
        tutorial?.face(for: control, name: name)
    }

    /// Which of the box's two kinds a card is in a tutorial: one the step asks for, or any other.
    func tutorialControl(for card: Card) -> TutorialControl {
        tutorial?.cardsAsked?.contains(card) == true ? .boxCard : .boxOtherCard
    }

    /// What the element with this identifier reads right now — how the tutorial recognises
    /// where VoiceOver's cursor is when the system does not say which element it landed on.
    /// The words are the views' own. A button is recognised by its name: in a tutorial it
    /// reads its name first, and then why it does not act.
    private func tutorialLabel(of identifier: String) -> String? {
        switch identifier {
        case "machiavelli.hand.header":
            guard workspace != nil || state.heroHand != nil else {
                return uiLocalized("machiavelli.hand.header.a11y.undealt")
            }
            return uiLocalized("machiavelli.hand.header.a11y", workspace?.handCards.count ?? state.heroHand?.count ?? 0)
        case "machiavelli.table.empty": return uiLocalized("machiavelli.table.empty")
        case "machiavelli.knob.0":
            return (workspace?.tableEntries.first.map { $0.map(\.card) } ?? state.melds.first)
                .map(MachiavelliSpeechMap.knobTitle)
        case "machiavelli.box.restart": return uiLocalized("machiavelli.box.restart")
        default: return nil
        }
    }

    /// For whoever plays the tutorial by reading its probe (the bench): the ribbon cards the
    /// step asks for that are not selected yet, in the ribbon's order, and one card it does
    /// not ask for. The bench knows no script and no card: it presses what is named here.
    private var tutorialPicks: (asked: [String], other: String?) {
        guard let box, let asked = tutorial?.cardsAsked else { return ([], nil) }
        let ribbon = box.allCards
        let picks = ribbon.filter { asked.contains($0.card) && !box.isSelected($0.index) }
        let other = ribbon.first { !asked.contains($0.card) }
        return (picks.map { "machiavelli.chain.card.\($0.index)" }, other.map { "machiavelli.chain.card.\($0.index)" })
    }

    // MARK: - Drag (sighted) — same predicate, no box

    /// Drops a card instance onto an existing table combination (append) or, when
    /// `groupIndex` is nil, onto empty table space (a new combination). Mutates the same
    /// workspace the box does; the turn's terminal is gated on the SAME predicate.
    public func drop(cardIndex: Int, onGroup groupIndex: Int?) {
        // In a tutorial the moves are made in the box, one at a time, where the keeper can
        // follow them: a card dragged onto the table goes back to the hand.
        guard tutorial == nil, var ws = workspace else { return }
        ws.moveToGroup(cardIndex, groupIndex: groupIndex)
        workspace = ws
        playUI(SoundCatalog.uiButtonTapSoft)
    }

    // MARK: - Outcome

    private func finishSession() {
        // Whoever GOES OUT wins the (single) game (D-075); the winner is set from the
        // game-over event. The cash-out then applies the refund economy.
        let didWin = gameWinnerID == heroSeatID
        // A lesson is not an encounter, and has no end-of-game sheet: the player leaves it
        // from the keeper's last step (D-160).
        guard tutorial == nil else { return }
        progress.saveGamesPlayed(progress.loadGamesPlayed() + 1)   // one more encounter behind us (D-070)
        if leaveAfterHand { onLeave(cashOut); return }
        outcome = didWin ? .won : .lost
    }

    // MARK: - Helpers

    /// Announces a card on demand — used by a table-edge knob's custom actions to walk a
    /// combination's cards vertically (D-072). A live value so rapid walking collapses to
    /// the latest, and it routes through the queue (the single VoiceOver point, D-032).
    public func announce(_ text: String) { announcements.announceLiveValue(text) }

    // MARK: - Diagnostics (D-107) — gated, no-op when recording is off

    private var diagChannel: [String: Any] {
        ["game": "machiavelli",
         "undelivered": undeliveredCount,
         "queuePending": announcements.pendingSnapshot().count,
         "queueQuiet": announcements.isQuiet,
         "conductorIdle": conductor.isIdle,
         "channelOwes": conductor.channelRemaining + announcements.estimatedRemaining,
         "voRunning": announcements.isVoiceOverRunning,
         "modeOn": mode.isEnabled]
    }

    private func diag(_ kind: String, _ extra: [String: Any] = [:]) {
        guard Diagnostics.shared.isEnabled else { return }
        var fields = diagChannel
        for (key, value) in extra { fields[key] = value }
        Diagnostics.shared.record(kind, fields)
    }

    private func playUI(_ id: SoundID) { audio.play(id, category: .ui) }

    private func pause(_ seconds: Double) async {
        let effective = fastMode ? 0.01 : seconds
        try? await Task.sleep(nanoseconds: UInt64(effective * 1_000_000_000))
    }
}
