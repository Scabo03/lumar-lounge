// DrawTableViewModel.swift
// =====================================================================
// Owns the Five-Card Draw session (human + three bots), turns its code-speed event
// stream into a human-paced, observable `DrawTableState`, narrates it to VoiceOver,
// and drives the human's TWO decision points: a betting turn (fold/check/call/bet/
// raise — limit, fixed amounts) and a DRAW turn (a modal box to pick 0–4 cards to
// exchange). It forwards each to the `HumanDrawActionProvider`'s matching suspension.
//
// It reuses the Texas synchronisation shape (D-021): the stream is relayed into a
// MainActor queue; the betting bar / draw box appear when the paced display has
// caught up to the human's decision point (the provider is waiting). It reuses the
// shared spoken channel (`SpeechConductor` + `AnnouncementQueue`) and the app's
// VoiceOver mode for adaptive pacing (D-034). No game logic here.

import Foundation
import GameWorld
import GameEngine
import Audio

/// The information the action bar needs on the human's betting turn (limit).
public struct DrawBettingTurn: Equatable, Sendable {
    public let toCall: Int
    public let potSize: Int
    public let heroStack: Int
    public let currentBet: Int
    public let betUnit: Int
    public let callAmount: Int
    public let canFold: Bool
    public let canCheck: Bool
    public let canCall: Bool
    public let canBet: Bool
    public let canRaise: Bool
    public let hasOpeners: Bool

    init(from context: DrawBotContext) {
        let legal = context.legal
        toCall = context.toCall
        potSize = context.potSize
        heroStack = context.heroStack
        currentBet = context.currentBet
        betUnit = legal.betUnit
        callAmount = legal.callAmount
        canFold = legal.canFold
        canCheck = legal.canCheck
        canCall = legal.canCall
        canBet = legal.canBet
        canRaise = legal.canRaise
        hasOpeners = legal.hasOpeners
    }

    /// The total street bet an open makes (limit: one bet unit).
    public var betTo: Int { betUnit }
    /// The total street bet a raise makes (limit: current + one bet unit).
    public var raiseTo: Int { currentBet + betUnit }
}

/// The state of the modal draw box: the five cards and which are marked to discard.
public struct DrawBoxState: Equatable, Sendable {
    public let cards: [Card]
    public var selected: Set<Card>

    public init(cards: [Card], selected: Set<Card> = []) {
        self.cards = cards
        self.selected = selected
    }

    public func isSelected(_ card: Card) -> Bool { selected.contains(card) }
    public var discardCount: Int { selected.count }
    /// The discards in the on-screen (left-to-right) order of the five cards.
    public var orderedDiscards: [Card] { cards.filter { selected.contains($0) } }
}

@MainActor
public final class DrawTableViewModel: ObservableObject {

    @Published public private(set) var state: DrawTableState
    /// Non-nil while it's the human's betting turn.
    @Published public private(set) var bettingTurn: DrawBettingTurn?
    /// Non-nil while the human's draw box is open.
    @Published public private(set) var drawBox: DrawBoxState? {
        // Every dismissal path — confirm, cancel, tap on the scrim — passes
        // through here, so the focus hand-off is declared once (D-092).
        // And the landing it causes is declared to the spoken channel there and then, so
        // a line said before the view has rendered waits for it too (D-122).
        didSet {
            guard oldValue != nil, drawBox == nil else { return }
            focusReturnToken += 1
            AnnouncementQueue.landingAsked()
            tutorial?.valueChanged(nil)
            tutorial?.presented(.boxClosed)
        }
    }
    /// Bumped when a modal box closes, so the hero zone can claim VoiceOver
    /// focus back from the button that just ceased to exist (D-092).
    @Published public private(set) var focusReturnToken = 0
    /// Set once the session ends (win/lose overlay).
    @Published public private(set) var outcome: GameOutcome? {
        // The overlay lands VoiceOver on its message: the session's last line waits for it
        // to be read instead of being cut by it (D-122).
        didSet { if outcome != nil { AnnouncementQueue.landingAsked() } }
    }
    @Published public private(set) var pendingLeave = false

    public let names: [Int: String]
    public let heroSeatID = 0
    /// The end-of-game overlay's "return to <casino>" label — casino-specific (D-065).
    public let returnLabel: String

    /// The session driver, kept here from the initializer until `run()` takes it
    /// out and becomes its one owner (D-116, see `OwnedSlot`).
    private let session: OwnedSlot<DrawSessionDriver>
    private let human = HumanDrawActionProvider()
    private let announcements = AnnouncementQueue()
    private let gate = HandGate()
    private let fastMode: Bool
    /// The safety belt (D-106). Zero settle under `-uiTesting`, where input
    /// comes from a program rather than a finger.
    private var readiness: InputReadiness
    private let audio: AudioServicing
    private let audioDirector: DrawAudioDirector
    private let conductor: SpeechConductor
    private let botColour: BotColour
    private let mode: AppVoiceOverMode
    private let rules: DrawTableRules
    private let onLeave: (Int) -> Void
    /// The tutorial played at this table, or nil at a table played for chips (D-150): the
    /// prepared deals, the scripted opponents, and a consumer that asks before presenting.
    public let tutorial: TutorialDirector?
    private let preparedDeals: PreparedDrawTable?
    /// Bumped whenever what the tutorial shows on the buttons may have changed.
    @Published public private(set) var tutorialRevision = 0
    /// The Whiskey table is the Riverwood's: its croupier, its palette (D-067).
    private let casinoAudio = CasinoAudio.riverwood

    private var leaveAfterHand = false
    /// Set once the player has stood up: stop narrating, never offer another turn (D-086).
    private var hasLeft = false
    /// Set when the HUMAN folds: the rest of the hand is fast-forwarded to the
    /// showdown instead of narrating rounds they cannot act in (D-087).
    private var fastForward = false
    /// Whether the player is still waiting for the table's answer to their action (D-120).
    private var reply = ReplyWatch()

    private var eventQueue: [DrawEventPayload] = []
    /// How much of what just happened the player has NOT been shown yet (D-106).
    var undeliveredCount: Int { eventQueue.count }
    private var streamFinished = false
    private var turnContinuation: CheckedContinuation<Void, Never>?
    private var drawContinuation: CheckedContinuation<Void, Never>?
    private var shown = ShownHands()
    private var potAnnounced = false

    /// - Parameter seed: `nil` (production default) → the session deals fresh RANDOM
    ///   cards every deal (D-047); a fixed value makes the whole session deterministic
    ///   (tests/previews). The bots' and audio's seeds derive from a concrete root —
    ///   random per session when `seed` is nil.
    public init(seed: UInt64? = nil, fastMode: Bool = false,
                audio: AudioServicing = NullAudioService(),
                mode: AppVoiceOverMode,
                rules: DrawTableRules = .riverwoodWhiskey,
                returnLabel: String,
                tutorial: TutorialDirector? = nil,
                onDeclineTutorial: @escaping () -> Void = {},
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.rules = rules
        self.returnLabel = returnLabel
        self.onLeave = onLeave
        self.tutorial = tutorial
        let prepared = tutorial == nil ? nil : RiverwoodTutorialHands.draw
        self.preparedDeals = prepared

        // Concrete root seed for bots/audio (random per session in production); the
        // DRIVER gets the optional `seed`, so nil makes it draw a fresh random seed
        // for every deal.
        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        // In a tutorial the fiches are the table's own, and not the player's (D-142).
        let startingChips = prepared?.chips ?? rules.buyIn
        let nameKeys = ["seat.name.novice", "seat.name.rock", "seat.name.aggressor"]
        let bots = zip(1...3, rules.personalities).map { (id: $0.0, personality: $0.1) }
        var assignments = [DrawSeatAssignment(position: 0, playerID: 0, chips: startingChips, provider: human)]
        // A loop, not `map`: a closure written here would be main-actor isolated and so
        // would the seats it returned — and the driver built from them could not be
        // handed over (D-116).
        for bot in bots {
            assignments.append(DrawSeatAssignment(position: bot.id, playerID: bot.id, chips: startingChips,
                                                  provider: DrawBotActionProvider(HeuristicDrawBot(personality: bot.personality,
                                                                                                   seed: UInt64(bot.id) * 101 &+ rootSeed))))
        }
        if let prepared {
            // The prepared table: scripted opponents, the script's stakes and button (D-142).
            self.session = OwnedSlot(prepared.makeDriver(hero: human))
        } else {
            self.session = OwnedSlot(DrawSessionDriver(capacity: 4, seats: assignments, buttonPosition: 0,
                                                       ante: rules.ante, smallBet: rules.smallBet, bigBet: rules.bigBet, seed: seed,
                                                       progressiveAnte: rules.progressiveAnte, decisiveHands: rules.decisiveHands))
        }

        var names = [0: uiLocalized("seat.name.you")]
        for (bot, key) in zip(bots, nameKeys) { names[bot.id] = uiLocalized(key) }
        self.names = names

        let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
        self.audioDirector = DrawAudioDirector(audio: audio, heroSeatID: 0,
                                               fastMode: fastMode,
                                               chipSet: TableChipSet.forNewSession(seed: rootSeed))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)
        // The Whiskey table is the Riverwood's: its bots have the Riverwood's colour (D-067).
        // In a tutorial the opponents' colour is off: an empty palette is silence (D-140).
        self.botColour = BotColour(heroSeatID: 0, characters: characters, seed: rootSeed &+ 777,
                                   voices: tutorial == nil ? CasinoAudio.riverwood.botVoices : BotVoices())

        self.state = DrawTableState(
            seats: ([0] + bots.map { $0.id }).map { DrawSeatPresentation(id: $0, position: $0, chips: startingChips) },
            phase: .idle, heroSeatID: 0)

        if let tutorial {
            // A line takes its time even with nobody listening: the croupier's words may be
            // all there is, written in the subtitles (D-141).
            announcements.pacedWhenSilent = true
            tutorial.attach(conductor: conductor, announcements: announcements, audio: audio,
                            labelOf: { [weak self] identifier in self?.tutorialLabel(of: identifier) },
                            onDeclined: onDeclineTutorial)
            tutorial.onChange = { [weak self] in self?.tutorialRevision &+= 1 }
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
            // Leaving is always allowed. The fiches were the table's: nothing is cashed out (D-142).
            tutorial.accepted(.leave)
            tutorial.stop()
            Task { await human.abandon() }
            onLeave(0)
            return
        }
        // Leaving EARLY forfeits part of the stack, scaled by how well the player was
        // doing (D-099); the natural end keeps everything.
        let opponents = state.seats.filter { $0.id != heroSeatID }
        let remaining = EarlyLeaveRetention.retained(
            heroStack: state.seat(heroSeatID)?.chips ?? 0,
            aliveOpponentStacks: opponents.filter { !$0.isBusted && $0.chips > 0 }.map { $0.chips },
            eliminatedCount: opponents.filter { $0.isBusted }.count)
        Task { await human.abandon() }
        onLeave(remaining)
    }

    private func finishAndLeave() {
        onLeave(state.seat(heroSeatID)?.chips ?? 0)
    }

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

    private func relay(_ stream: AsyncStream<DrawSessionEvent>) async {
        for await event in stream { eventQueue.append(event.payload) }
        streamFinished = true
    }

    private func produce(_ driver: sending DrawSessionDriver) async {
        if let preparedDeals {
            // The tutorial's deals, in order, each from its prepared deck (D-142). After the
            // last one nothing more is dealt: the table stays until the player stands up.
            for index in preparedDeals.deals.indices {
                await gate.acquire()
                if Task.isCancelled || leaveAfterHand { break }
                _ = try? await driver.playHand(deck: preparedDeals.deck(forDeal: index))
                if leaveAfterHand { break }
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
            if (driver.chips(of: heroSeatID) ?? 0) == 0 { break }
        }
        await driver.endSession()
    }

    private func consume() async {
        while !Task.isCancelled, !hasLeft {
            if !eventQueue.isEmpty {
                await present(eventQueue.removeFirst())
            } else if let context = await human.pendingAction {
                // D-106: the queue's emptiness was sampled BEFORE the actor hop
                // above; the relay can have appended what just happened during it.
                // (The two reads this branch used to make — `!= nil` then a forced
                // unwrap, across two separate hops — were the same check-then-act
                // hazard in its sharpest form: a crash rather than a stale turn.)
                guard await ConsumerHandoff.isCaughtUp({ self.eventQueue.isEmpty }) else { continue }
                await runBettingTurn(context)
            } else if let context = await human.pendingDraw {
                guard await ConsumerHandoff.isCaughtUp({ self.eventQueue.isEmpty }) else { continue }
                await runDrawTurn(context)
            } else if streamFinished {
                break
            } else {
                try? await Task.sleep(nanoseconds: 30_000_000)
            }
        }
    }

    // MARK: - Presenting events (human paced)

    /// The moment of the game an event is, for a tutorial that may be waiting for it.
    func tutorialMoment(_ payload: DrawEventPayload) -> TutorialMoment {
        switch payload {
        case .handBegan: return .handStarted
        case let .privateCards(seat, _) where seat == heroSeatID: return .dealt
        case .playerActed: return .acted
        case .drawPhaseBegan: return .drawPhase
        case let .playerDrew(seat, _) where seat != heroSeatID: return .opponentDrew
        case let .privateDrawnCards(seat, _) where seat == heroSeatID: return .newCards
        case .handShown, .potAwarded, .openersDisqualified, .passedIn: return .showdown
        case .handEnded: return .handEnded
        default: return .other
        }
    }

    private func present(_ payload: DrawEventPayload) async {
        // In a tutorial nothing is presented in the middle of a step: the consumer asks first (D-140).
        let moment = tutorialMoment(payload)
        if let tutorial {
            await tutorial.hold(until: moment, unless: { self.hasLeft })
            if hasLeft { return }
        }
        defer { tutorial?.presented(moment) }
        diag("ui.present", ["event": String(describing: payload).prefix(200).description])
        switch payload {
        case let .handBegan(_, _, _, _, _, _, carriedPot, seats):
            fastForward = false      // a new hand: narrate it fully again (D-087)
            reply.handBegan()
            conductor.handBegan()
            botColour.handBegan(seats: seats.map { ($0.seatID, $0.chips) })
            shown.clear()
            potAnnounced = false
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "ante")
            if carriedPot > 0 {                       // the progressive pot grew (D-040)
                // ONE line (D-051): the croupier and the amount after him, or the whole
                // line by synthesis while there is no file — never both (D-151).
                say(DrawSpeechMap.carriedPotPlan(amount: carriedPot), priority: .high, reason: "carried-pot")
            }
            await pace(payload, human: DrawPacing.seconds(for: payload))

        case .decisiveHandStarted:
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "decisive")            // croupier "mano decisiva" (once, D-053)
            await pace(payload, human: 0.9)

        case let .privateCards(seatID, _) where seatID == heroSeatID:
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "hero-cards")
            await pace(payload, human: 0.6)

        case let .playerActed(seatID, action, _):
            state.activeSeatID = seatID
            let narrated = !fastForward                                        // (D-087)
            let answers = narrated && seatID != heroSeatID && reply.opponentActed()
            if seatID != heroSeatID {
                // The colour starts WITH the bot's thinking pause (D-133).
                sayColour(botColour.action(seat: seatID, kind: action.colourKind,
                                           answering: answers, audible: narrated), .toPromised)
                await pause(mode.isEnabled ? 0.1 : 0.5)
            }
            state = DrawTableReducer.reduce(state, payload)
            if seatID == heroSeatID { reply.playerActed() }
            if narrated { speakAction(seatID: seatID, action: action, answers: answers) }
            await pace(payload, human: 0.4)
            if state.activeSeatID == seatID { state.activeSeatID = nil }

        case .passedIn:
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "passed-in")
            await pace(payload, human: 1.2)

        case .drawPhaseBegan:
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "draw-phase")
            await pace(payload, human: 0.6)

        case let .playerDrew(seatID, _):
            state.activeSeatID = seatID
            if seatID != heroSeatID { await pause(mode.isEnabled ? 0.1 : 0.5) }
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "drew")
            await pace(payload, human: 0.5)
            if state.activeSeatID == seatID { state.activeSeatID = nil }

        case let .privateDrawnCards(seatID, _) where seatID == heroSeatID:
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "hero-drew")
            await pace(payload, human: 0.6)

        case let .handShown(seatID, _, category, bestFive):
            shown.show(seat: seatID, category: category, bestFive: bestFive)
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "showdown")
            await pace(payload, human: 1.0)

        case .openersDisqualified:
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "disqualified")
            await pace(payload, human: 1.2)

        case .potAwarded:
            state = DrawTableReducer.reduce(state, payload)
            speakPot(payload)
            await pace(payload, human: 1.1)

        case let .handEnded(_, _, chips):
            state = DrawTableReducer.reduce(state, payload)
            // A bot's reaction, after the pot conclusion, on a free channel only (D-133).
            sayColour(botColour.handEnded(chips: chips), .toAnyLine)
            if let tutorial {
                // The next deal comes when the croupier has finished with this one.
                await pace(payload, human: 1.2)
                tutorial.presented(.handEnded)
                await tutorial.hold(until: .nextDeal, unless: { self.hasLeft })
                await gate.release()
            } else {
                await gate.release()
                await pace(payload, human: 1.2)
            }

        case .sessionEnded:
            state = DrawTableReducer.reduce(state, payload)
            finishSession()

        default:
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "other")
            await pace(payload, human: DrawPacing.seconds(for: payload))
        }
    }

    /// Whether anyone is hearing the channel (iOS VoiceOver or app mode) — pace to the
    /// ear whenever true, not only on the app toggle (D-108).
    private var isListening: Bool { mode.isEnabled || announcements.isVoiceOverRunning }

    private func pace(_ payload: DrawEventPayload, human: Double) async {
        // Fast-forwarding after the human folded: no pause until the payoff (D-087).
        if fastForward, !Self.isPayoff(payload) { return }
        announcements.pacedWhenSilent = mode.isEnabled || tutorial != nil
        // In a tutorial the table waits for the spoken channel always: the croupier speaks anyway.
        if isListening || tutorial != nil { await awaitSpokenChannelQuiet() } else { await pause(human) }
    }

    /// Bounded by a safeguard so a stuck voice can never freeze the UI (D-056).
    private func awaitSpokenChannelQuiet() async {
        SpokenLog.log("visual WAIT begin (draw)")
        let quiet = await SpokenChannelPacing.awaitQuiet(
            isQuiet: { self.conductor.isIdle && self.announcements.isQuiet },
            isCancelled: { Task.isCancelled },
            maxWait: SpokenChannelPacing.adaptiveMaxWait(channelRemaining: self.conductor.channelRemaining),
            label: "draw")
        SpokenLog.log("visual WAIT end (draw) quiet=\(quiet)")
    }

    // MARK: - Speech

    /// The events carrying the RESULT — the only ones still narrated and paced while
    /// fast-forwarding past rounds the folded human cannot act in (D-087).
    static func isPayoff(_ payload: DrawEventPayload) -> Bool {
        switch payload {
        case .handShown, .potAwarded, .handEnded, .playerBusted, .sessionEnded: return true
        default: return false
        }
    }

    private func speak(_ payload: DrawEventPayload, _ reason: String = "") {
        if fastForward, !Self.isPayoff(payload) { return }
        let plan = DrawSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names)
        say(plan, priority: priority(of: plan), reason: reason)
    }

    /// Hands a plan to the conductor. Whether the croupier's clip will sound decides what
    /// VoiceOver adds after it (`DrawSpeechPlan.afterClip`, D-151).
    private func say(_ plan: DrawSpeechPlan, priority: AnnouncementPriority, reason: String) {
        let lead = tableCroupier(plan.croupier)
        let clipSounds = lead.map { audio.isAvailable($0) } ?? false
        conductor.say(lead: lead, synthesis: plan.synthesis(clipSounds: clipSounds).map(DrawSpeechMap.text),
                      fallback: plan.croupierFallback.map(DrawSpeechMap.text),
                      priority: priority, reason: reason)
    }

    /// The table croupier's clip for a cue. In a tutorial it sounds only if the table's
    /// announcements have the voice of the tutorial's phrases (D-140). Only a CLIP is another
    /// voice: a cue with no file is said by VoiceOver like any other line, and stays.
    private func tableCroupier(_ id: SoundID?) -> SoundID? {
        guard let id else { return nil }
        if tutorial != nil, !casinoAudio.tableSpeaksInTutorials, audio.isAvailable(id) { return nil }
        return id
    }

    private func speakAction(seatID: Int, action: DrawActedAction, answers: Bool) {
        let plan = DrawSpeechMap.plan(for: .playerActed(seatID: seatID, action: action, round: .first),
                                      heroSeatID: heroSeatID, names: names)
        let synth = plan.synthesis.map(DrawSpeechMap.text)
        // The map decides the priority (D-094), and the one action that answers the
        // player is promised (D-120).
        let level = plan.synthesis.map {
            DrawSpeechMap.priority(for: $0, answeringThePlayer: answers, inATutorial: tutorial != nil)
        } ?? .medium
        if plan.croupier != nil {
            conductor.say(lead: tableCroupier(plan.croupier), leadCategory: .croupier, synthesis: synth,
                          priority: level, reason: "action-allin")
        } else if seatID != heroSeatID {
            // The attribution alone: the colour went on the channel with the bot's thinking
            // pause (D-133).
            conductor.say(lead: nil, synthesis: synth, priority: level, reason: "opp-action")
        }
    }

    /// A bot's colour sound, as an item of its own: low priority, giving up its turn
    /// rather than stand in front of what matters (D-133).
    private func sayColour(_ sound: SoundID?, _ yield: SpeechConductor.Yield) {
        guard let sound else { return }
        conductor.say(lead: sound, leadCategory: .botVoice, priority: .low,
                      reason: yield == .toAnyLine ? "bot-hand-end" : "bot-colour", yield: yield)
    }

    private func priority(of plan: DrawSpeechPlan) -> AnnouncementPriority {
        let taught = tutorial != nil
        if let s = plan.synthesis { return DrawSpeechMap.priority(for: s, answeringThePlayer: false, inATutorial: taught) }
        if let f = plan.croupierFallback { return DrawSpeechMap.priority(for: f, answeringThePlayer: false, inATutorial: taught) }
        return .medium
    }

    private func speakPot(_ payload: DrawEventPayload) {
        guard case let .potAwarded(_, _, winners) = payload, !potAnnounced else { return }
        potAnnounced = true
        let plan = DrawSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names)
        let line = DrawSpeechMap.potLine(winners: winners, shown: shown, heroSeatID: heroSeatID, names: names)
        let prio = line.map { DrawSpeechMap.priority(for: $0, answeringThePlayer: false, inATutorial: tutorial != nil) } ?? .high
        conductor.say(lead: tableCroupier(plan.croupier), synthesis: line.map(DrawSpeechMap.text), priority: prio, reason: "pot")
    }

    // MARK: - The human's betting turn

    private func runBettingTurn(_ context: DrawBotContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        if let tutorial {
            await tutorial.hold(until: .turn, unless: { self.hasLeft })
            if hasLeft { return }
        }
        let info = DrawBettingTurn(from: context)
        bettingTurn = info
        state.activeSeatID = heroSeatID
        diag("ui.suspend", ["kind": "turn"])
        // Just the "it's your turn" mp3 — no "to call X, pot Y" synthesis (D-055): the
        // Call button shows and speaks the amount itself, so the context was redundant.
        conductor.flushPending()
        conductor.say(lead: tableCroupier(SoundCatalog.voYourTurn), synthesis: nil, priority: .high, reason: "your-turn")
        tutorial?.presented(.turn)
        await withCheckedContinuation { turnContinuation = $0 }
        bettingTurn = nil
        if state.activeSeatID == heroSeatID { state.activeSeatID = nil }
    }

    /// THE SAFETY BELT, correspondence half (D-106): the player may only act on a
    /// decision they are actually being SHOWN — nothing narrated may still be
    /// undelivered. Derived from published state, so the view renders with it.
    public var decisionIsShown: Bool {
        bettingTurn != nil && turnContinuation != nil && undeliveredCount == 0
    }

    /// The gate for every intent that COMMITS the player to something (D-106).
    /// A refused press sounds the rejection cue rather than doing nothing
    /// silently, which a blind player could not tell from a broken app.
    private func acceptsInput() -> Bool {
        guard bettingTurn != nil, turnContinuation != nil else { return false }
        guard decisionIsShown, readiness.isSettled else {
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("input REFUSED (shown=\(decisionIsShown) settled=\(readiness.isSettled))")
            diag("ui.action", ["name": "input", "accepted": false])
            return false
        }
        diag("ui.action", ["name": "input", "accepted": true])
        return true
    }

    private func act(_ action: DrawAction) {
        guard let continuation = turnContinuation else { return }
        turnContinuation = nil
        bettingTurn = nil
        readiness.accept()
        Task {
            await human.submitAction(action)
            continuation.resume()
        }
    }

    public func fold() {
        guard tutorialAllows(.fold), acceptsInput() else { return }
        tutorial?.accepted(.fold)
        playUI(SoundCatalog.uiButtonTap)
        fastForward = true      // run straight to the showdown (D-087)
        act(.fold)
    }
    public func checkOrCall() {
        guard tutorialAllows(.checkCall), let turn = bettingTurn, acceptsInput() else { return }
        tutorial?.accepted(.checkCall)
        playUI(SoundCatalog.uiButtonTap)
        act(turn.canCheck ? .check : .call)
    }
    public func betOpen() {
        guard tutorialAllows(.bet), bettingTurn?.canBet == true, acceptsInput() else { return }
        tutorial?.accepted(.bet)
        playUI(SoundCatalog.uiConfirm)
        act(.bet)
    }
    public func raise() {
        guard tutorialAllows(.raise), bettingTurn?.canRaise == true, acceptsInput() else { return }
        tutorial?.accepted(.raise)
        playUI(SoundCatalog.uiConfirm)
        act(.raise)
    }

    // MARK: - The tutorial at this table (D-150)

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

    /// How a button looks and reads while a tutorial is on; nil at a table played for chips.
    public func tutorialFace(_ control: TutorialControl, name: String) -> TutorialButtonFace? {
        tutorial?.face(for: control, name: name)
    }

    /// Which of the box's two kinds a card is in a tutorial: one the script changes, or one it keeps.
    func tutorialControl(for card: Card) -> TutorialControl {
        tutorial?.cardsToChange?.contains(card) == true ? .drawCardToChange : .drawCardToKeep
    }

    /// What the element with this identifier reads right now (see the Texas table's).
    private func tutorialLabel(of identifier: String) -> String? {
        switch identifier {
        case "hero.stack": return uiLocalized("hero.stack.a11y", state.seat(heroSeatID)?.chips ?? 0)
        case "drawtable.pot": return uiLocalized("pot.a11y", state.pot)
        case "hero.cards":
            return state.heroCards.flatMap { $0.count == 5 ? uiLocalized("hero.cards.a11y", CardText.spoken($0)) : nil }
                ?? uiLocalized("hero.nocards.a11y")
        case "drawtable.phase":
            switch state.phase {
            case .firstBet: return uiLocalized("draw.phase.firstbet")
            case .draw: return uiLocalized("draw.phase.draw")
            case .secondBet: return uiLocalized("draw.phase.secondbet")
            case .idle, .finished: return nil
            }
        default: return nil
        }
    }

    // MARK: - The human's draw turn

    private func runDrawTurn(_ context: DrawDrawContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        if let tutorial {
            await tutorial.hold(until: .boxOpened, unless: { self.hasLeft })
            if hasLeft { return }
        }
        diag("ui.suspend", ["kind": "drawBox"])
        drawBox = DrawBoxState(cards: context.cards)
        if let tutorial {
            // The box lands VoiceOver on its title: declared now, so the phrase that explains
            // the box waits for that reading (D-122, D-128).
            AnnouncementQueue.landingAsked()
            tutorial.valueChanged(.cards([]))
            tutorial.presented(.boxOpened)
        }
        state.activeSeatID = heroSeatID
        conductor.flushPending()
        // The box's own focus reads the title + count; no separate croupier line.
        await withCheckedContinuation { drawContinuation = $0 }
        drawBox = nil
        if state.activeSeatID == heroSeatID { state.activeSeatID = nil }
    }

    /// Toggles a card's selection in the draw box (max four). Announces the new
    /// state; a rejected fifth selection is announced too (D-044).
    public func toggleDrawCard(_ card: Card) {
        guard tutorial == nil || tutorialAllows(tutorialControl(for: card)), var box = drawBox else { return }
        defer { if let selected = drawBox?.selected { tutorial?.valueChanged(.cards(selected)) } }
        if box.selected.contains(card) {
            box.selected.remove(card)
            playUI(SoundCatalog.uiRaiseMinus)
            announcements.announceLiveValue(uiLocalized("draw.box.deselected", CardText.spoken(card)))
        } else if box.selected.count < 4 {
            box.selected.insert(card)
            playUI(SoundCatalog.uiRaisePlus)
            announcements.announceLiveValue(uiLocalized("draw.box.selected", CardText.spoken(card)))
        } else {
            playUI(SoundCatalog.uiCancel)
            announcements.announceLiveValue(uiLocalized("draw.box.max"))
            return
        }
        drawBox = box
    }

    public func confirmDraw() {
        guard tutorialAllows(.drawConfirm), let box = drawBox, let continuation = drawContinuation else { return }
        // The exchange is committing too, and irreversible (D-106).
        guard undeliveredCount == 0, readiness.isSettled else {
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("discards REFUSED (undelivered=\(undeliveredCount) settled=\(readiness.isSettled))")
            diag("ui.action", ["name": "confirmDraw", "accepted": false])
            return
        }
        diag("ui.action", ["name": "confirmDraw", "accepted": true])
        tutorial?.accepted(.drawConfirm)
        readiness.accept()
        drawContinuation = nil
        let discards = box.orderedDiscards
        drawBox = nil
        playUI(SoundCatalog.uiConfirm)
        Task {
            await human.submitDiscards(discards)
            continuation.resume()
        }
    }

    // MARK: - Outcome

    private func finishSession() {
        let heroChips = state.seat(heroSeatID)?.chips ?? 0
        if leaveAfterHand { onLeave(heroChips); return }
        let didWin = heroChips > 0
        outcome = didWin ? .won : .lost
        conductor.say(lead: nil, synthesis: DrawSpeechMap.text(for: didWin ? .sessionWon : .sessionLost),
                      priority: .high, reason: "session-end")
    }

    public func returnToCasino() { onLeave(state.seat(heroSeatID)?.chips ?? 0) }

    // MARK: - Helpers

    // MARK: - Diagnostics (D-107) — gated, no-op when recording is off

    private var diagChannel: [String: Any] {
        ["game": "draw",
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
