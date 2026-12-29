// TableViewModel.swift
// =====================================================================
// Owns the session (human + three bots), turns its code-speed event stream into
// a human-paced, observable `TableState`, narrates it to VoiceOver, and drives
// the human's turn: shows the action buttons when it's the human's move and
// forwards the chosen `Action` to the M1.4 `HumanActionProvider` (D-021).
//
// Human-turn synchronisation (D-021): the stream is relayed into a MainActor
// queue this model controls. When the queue is drained AND the human provider is
// waiting (`pendingContext != nil`), the paced display has caught up to the
// human's decision point — so that is exactly when the buttons appear. The
// producer naturally blocks on the human, so it never runs past the turn.
//
// No game logic lives here — it listens, shows, and forwards input. Rules stay
// in GameEngine; orchestration in GameWorld.

import Foundation
import GameWorld
import GameEngine
import Audio

/// The information the action bar needs when it's the human's turn.
public struct HumanTurnInfo: Equatable, Sendable {
    public let toCall: Int
    public let potSize: Int
    public let heroStack: Int
    public let canFold: Bool
    public let canCheck: Bool
    public let canCall: Bool
    public let callAmount: Int
    public let canBetOrRaise: Bool
    public let isBet: Bool
    public let minTo: Int
    public let maxTo: Int
    public let canAllIn: Bool

    init(from context: BotContext) {
        let legal = context.legal
        toCall = context.toCall
        potSize = context.potSize
        heroStack = context.heroStack
        canFold = legal.canFold
        canCheck = legal.canCheck
        canCall = legal.canCall
        callAmount = legal.callAmount
        canAllIn = legal.canAllIn
        if legal.canBet {
            canBetOrRaise = true; isBet = true; minTo = legal.minBetTo; maxTo = legal.maxBetTo
        } else if legal.canRaise {
            canBetOrRaise = true; isBet = false; minTo = legal.minRaiseTo; maxTo = legal.maxRaiseTo
        } else {
            canBetOrRaise = false; isBet = false; minTo = 0; maxTo = 0
        }
    }
}

/// The end-of-session outcome for the human.
public enum GameOutcome: Equatable, Sendable { case won, lost }

@MainActor
public final class TableViewModel: ObservableObject {

    @Published public private(set) var state: TableState
    /// Non-nil while it's the human's turn (the action buttons are then active).
    @Published public private(set) var humanTurn: HumanTurnInfo?
    /// Non-nil while the Raise box is open.
    @Published public private(set) var raiseBox: RaiseBoxState? {
        // Every dismissal path — confirm, cancel, tap on the scrim — passes
        // through here, so the focus hand-off is declared once (D-092).
        // And the landing it causes is declared to the spoken channel there and then, so
        // a line said before the view has rendered waits for it too (D-122).
        didSet {
            guard oldValue != nil, raiseBox == nil else { return }
            focusReturnToken += 1
            AnnouncementQueue.landingAsked()
            tutorial?.valueChanged(nil)
            tutorial?.presented(.boxClosed)
        }
    }
    /// Bumped when a modal box closes, so the hero zone can claim VoiceOver
    /// focus back from the button that just ceased to exist (D-092).
    @Published public private(set) var focusReturnToken = 0
    /// Set once the session ends.
    @Published public private(set) var outcome: GameOutcome? {
        // The overlay lands VoiceOver on its message: the session's last line waits for it
        // to be read instead of being cut by it (D-122).
        didSet { if outcome != nil { AnnouncementQueue.landingAsked() } }
    }

    public let names: [Int: String]
    public let heroSeatID = 0
    /// The end-of-game overlay's "return to <casino>" label — casino-specific (D-065).
    public let returnLabel: String

    /// The session driver, kept here from the initializer until `run()` takes it
    /// out and becomes its one owner (D-116, see `OwnedSlot`).
    private let session: OwnedSlot<SessionDriver>
    private let human = HumanActionProvider()
    /// The project-wide serial announcement channel (D-032). Shared with the
    /// conductor so croupier voices and synthesis act as one spoken channel.
    private let announcements = AnnouncementQueue()
    private let gate = HandGate()
    private let fastMode: Bool
    /// The safety belt (D-106). Zero settle under `-uiTesting`, where input
    /// comes from a program rather than a finger.
    private var readiness: InputReadiness
    private let audio: AudioServicing
    private let audioDirector: AudioDirector
    /// The serial owner of the croupier voice + VoiceOver synthesis (D-029).
    private let conductor: SpeechConductor
    /// Decides the bots' occasional action voicelines, ordered before the synthesis.
    private let botColour: BotColour
    /// The app's own VoiceOver mode: when ON the visual timeline paces to the spoken
    /// channel; when OFF it keeps the fast internal rhythm (D-034).
    private let mode: AppVoiceOverMode
    /// This table's rules (blinds, personalities, boost — D-035/D-037).
    private let rules: TableRules
    /// The hosting casino's audio palette: croupier voice + register, ambient, bot
    /// voices (D-067). Default `.riverwood` = the identity palette → unchanged behaviour.
    private let casinoAudio: CasinoAudio
    /// Called when the player stands up: the remaining fiches to cash out (D-036).
    private let onLeave: (Int) -> Void
    /// The Fast table's decisive-hand boost (D-037).
    private let boost = DecisiveHandBoost()
    /// The tutorial played at this table, or nil at a table played for chips (D-150). With one,
    /// the hands are the prepared ones, the opponents follow the script, and the consumer
    /// asks the tutorial before presenting anything — nothing else about the table changes.
    public let tutorial: TutorialDirector?
    private let preparedHands: PreparedHoldemTable?
    /// Bumped whenever what the tutorial shows on the buttons may have changed.
    @Published public private(set) var tutorialRevision = 0

    /// The player asked to stand up; they leave at the end of the current hand.
    @Published public private(set) var pendingLeave = false
    private var leaveAfterHand = false
    /// Set once the player has stood up, so the UI stops narrating and no further
    /// turn is ever offered (D-086).
    private var hasLeft = false
    /// Set when the HUMAN folds: the rest of the hand is fast-forwarded to the
    /// showdown instead of narrating betting rounds they are not part of (D-087).
    private var fastForward = false
    /// Whether the player is still waiting for the table's answer to their action (D-120).
    private var reply = ReplyWatch()
    /// Whether any player folded pre-flop this hand (feeds the boost, D-037).
    private var preflopFoldThisHand = false
    private var sawFlopThisHand = false

    private var eventQueue: [EventPayload] = []
    /// How much of what just happened the player has NOT been shown yet (D-106).
    var undeliveredCount: Int { eventQueue.count }
    private var streamFinished = false
    private var turnContinuation: CheckedContinuation<Void, Never>?
    /// Each seat's revealed hand at showdown (category + best five), for the pot
    /// conclusion line — spoken as a combination + kicker, never card-by-card (D-045).
    private var shown = ShownHands()
    /// Guards the pot conclusion to once per hand — a hand can award several pots
    /// (main + side), and only the croupier mp3 was deduped before (D-029 fix).
    private var potAnnounced = false
    /// The hero's stack at the start of the hand, so the hand's NET result can be
    /// announced from what actually changed hands (D-087).
    private var heroChipsAtHandStart = 0

    /// - Parameter seed: `nil` (production default) → the session deals fresh RANDOM
    ///   cards every hand (D-047); a fixed value makes the whole session deterministic
    ///   (used by tests/previews). The bots' and audio's own seeds derive from a
    ///   concrete root — random per session when `seed` is nil.
    public init(seed: UInt64? = nil, fastMode: Bool = false,
                audio: AudioServicing = NullAudioService(),
                mode: AppVoiceOverMode,
                rules: TableRules = .classic,
                returnLabel: String,
                casinoAudio: CasinoAudio = .riverwood,
                tutorial: TutorialDirector? = nil,
                onDeclineTutorial: @escaping () -> Void = {},
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.rules = rules
        self.returnLabel = returnLabel
        self.casinoAudio = casinoAudio
        self.onLeave = onLeave
        self.tutorial = tutorial
        let prepared = tutorial == nil ? nil : RiverwoodTutorialHands.texas
        self.preparedHands = prepared
        // A concrete root seed for the bots and audio: fixed in tests, random per
        // session in production. The DRIVER gets the optional `seed` directly, so a
        // nil seed makes it draw a fresh random seed for every hand.
        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        // Seat 0 is the human; seats 1–3 are the bots, taking this table's
        // personalities (Classic vs Fast, D-035/D-037). The buy-in is the stack.
        // In a tutorial the fiches are the table's own, and not the player's (D-142).
        let startingChips = prepared?.chips ?? rules.buyIn
        let nameKeys = ["seat.name.novice", "seat.name.rock", "seat.name.aggressor"]
        let bots = zip(1...3, rules.personalities).map { (id: $0.0, personality: $0.1) }
        var assignments = [SeatAssignment(position: 0, playerID: 0, chips: startingChips, provider: human)]
        // A loop, not `map`: a closure written here would be main-actor isolated and so
        // would the seats it returned — and the driver built from them could not be
        // handed over (D-116).
        for bot in bots {
            assignments.append(SeatAssignment(position: bot.id, playerID: bot.id, chips: startingChips,
                                              provider: BotActionProvider(HeuristicBot(personality: bot.personality,
                                                                                       seed: UInt64(bot.id) * 101 &+ rootSeed,
                                                                                       equitySamples: fastMode ? 30 : 120))))
        }
        if let prepared {
            // The prepared table: scripted opponents, the script's stakes and button (D-142).
            self.session = OwnedSlot(prepared.makeDriver(hero: human))
        } else {
            self.session = OwnedSlot(SessionDriver(capacity: 4, seats: assignments, buttonPosition: 0,
                                                   smallBlind: rules.smallBlind, bigBlind: rules.bigBlind, seed: seed))
        }

        var names = [0: uiLocalized("seat.name.you")]
        for (bot, key) in zip(bots, nameKeys) { names[bot.id] = uiLocalized(key) }
        self.names = names

        // Each bot's CHARACTER (for voicelines) stays the same across tables; the
        // base big blind lets the director raise the ambient on a decisive hand.
        let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
        self.audioDirector = AudioDirector(audio: audio, heroSeatID: 0,
                                           fastMode: fastMode, baseBigBlind: rules.bigBlind,
                                           ambient: casinoAudio.ambient,
                                           chipSet: TableChipSet.forNewSession(seed: rootSeed))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)
        // In a tutorial the opponents' colour is off: it is atmosphere, and there it would
        // take room from the voice that teaches. An empty palette is silence by construction.
        self.botColour = BotColour(heroSeatID: 0, characters: characters, seed: rootSeed &+ 999,
                                   voices: tutorial == nil ? casinoAudio.botVoices : BotVoices())

        self.state = TableState(
            seats: ([0] + bots.map { $0.id }).map { SeatPresentation(id: $0, position: $0, chips: startingChips) },
            phase: .idle, heroSeatID: 0
        )

        if let tutorial {
            // In a tutorial a line takes its time even with nobody listening: the croupier's
            // words may be all there is, written in the subtitles (D-141).
            announcements.pacedWhenSilent = true
            tutorial.attach(conductor: conductor, announcements: announcements, audio: audio,
                            labelOf: { [weak self] identifier in self?.tutorialLabel(of: identifier) },
                            onDeclined: onDeclineTutorial)
            tutorial.onChange = { [weak self] in self?.tutorialRevision &+= 1 }
        }
    }

    // MARK: - Leaving the table (D-036)

    /// The player asks to stand up — and stands up IMMEDIATELY, mid-hand or not (D-086).
    ///
    /// This used to be deferred to the end of the current hand ("nobody abandons a hand
    /// mid-way"), which made leaving a table a request rather than a decision. Walking
    /// away is now always allowed, and it has the NATURAL CONSEQUENCE of walking away:
    /// the chips already committed to the pot are FORFEIT, and only the chips still in
    /// the player's own stack are cashed out. No permission, no waiting — a cost.
    ///
    /// Mechanically: the human provider is told to abandon, so the turn suspended right
    /// now (and every turn still to come this hand) folds at once and the driver finishes
    /// the hand at code speed with the seat folded. The stack read here is already NET of
    /// everything committed — the engine deducts a bet from the stack when it is made —
    /// so cashing it out IS the forfeit, with no engine change and no special case.
    public func requestLeave() {
        guard !hasLeft else { return }
        hasLeft = true
        leaveAfterHand = true
        pendingLeave = false
        if let tutorial {
            // Leaving is always allowed, at any step. The fiches were the table's: nothing is
            // cashed out, and the player's own chips are what they were (D-142).
            tutorial.accepted(.leave)
            tutorial.stop()
            Task { await human.abandon() }
            onLeave(0)
            return
        }
        // Leaving EARLY forfeits part of the stack, scaled by how well the player was
        // doing (D-099). This is the only place the penalty applies — the natural end
        // (win/bust overlay → returnToCasino) keeps everything.
        let opponents = state.seats.filter { $0.id != heroSeatID }
        let remaining = EarlyLeaveRetention.retained(
            heroStack: state.seat(heroSeatID)?.chips ?? 0,
            aliveOpponentStacks: opponents.filter { !$0.isBusted && $0.chips > 0 }.map { $0.chips },
            eliminatedCount: opponents.filter { $0.isBusted }.count)
        Task { await human.abandon() }
        onLeave(remaining)
    }

    private func finishAndLeave() {
        let remaining = state.seat(heroSeatID)?.chips ?? 0
        onLeave(remaining)
    }

    // MARK: - Lifecycle

    /// Runs the session: relays the stream, plays hands (producer), and narrates
    /// them at human pace while handling the human's turns (consumer).
    public func run() async {
        // Two parallel subscribers to the same multicast flow: the display
        // (as the human player, to see its own cards) and the audio director
        // (as a spectator — audio needs no private cards).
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

    private func relay(_ stream: AsyncStream<SessionEvent>) async {
        for await event in stream {
            eventQueue.append(event.payload)
        }
        streamFinished = true
    }

    private func produce(_ driver: sending SessionDriver) async {
        if let preparedHands {
            // The tutorial's hands, in order, each from its prepared deck (D-142). After the
            // last one the table stays as it is until the player stands up: nothing more is
            // dealt, and the session ends when they leave.
            for index in preparedHands.hands.indices {
                await gate.acquire()
                if Task.isCancelled || leaveAfterHand { break }
                _ = try? await driver.playHand(deck: preparedHands.deck(forHand: index))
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
            if Task.isCancelled || leaveAfterHand { break }   // stood up between hands
            // Decisive hand (Fast table): double the blinds for this one hand via
            // the driver's additive override; the counter restarts afterwards (D-037).
            if rules.decisiveHandBoost && boost.isNextHandDecisive {
                _ = try? await driver.playHand(overrideSmallBlind: rules.smallBlind * 2,
                                               overrideBigBlind: rules.bigBlind * 2)
                boost.consumeDecisiveHand()
            } else {
                _ = try? await driver.playHand()
            }
            if leaveAfterHand { break }                        // stood up during the hand
            if (driver.chips(of: heroSeatID) ?? 0) == 0 { break } // hero busted
        }
        await driver.endSession()
    }

    private func consume() async {
        while !Task.isCancelled, !hasLeft {
            if !eventQueue.isEmpty {
                await present(eventQueue.removeFirst())
            } else if let context = await human.pendingContext {
                // D-106: the queue's emptiness was sampled BEFORE the actor hop
                // above; the relay can have appended what just happened during it.
                guard await ConsumerHandoff.isCaughtUp({ self.eventQueue.isEmpty }) else { continue }
                await runHumanTurn(context)
            } else if streamFinished {
                break
            } else {
                try? await Task.sleep(nanoseconds: 30_000_000) // 30 ms idle poll
            }
        }
    }

    // MARK: - Presenting events (human paced)

    /// The moment of the game an event is, for a tutorial that may be waiting for it.
    static func tutorialMoment(_ payload: EventPayload) -> TutorialMoment {
        switch payload {
        case .handBegan: return .handStarted
        case .privateHoleCards: return .dealt
        case .playerActed: return .acted
        case .streetOpened: return .street
        case .handShown, .potAwarded: return .showdown
        case .handEnded: return .handEnded
        default: return .other
        }
    }

    private func present(_ payload: EventPayload) async {
        // In a tutorial nothing is presented in the middle of a step: the consumer asks first,
        // and waits (D-140). The producer has long since run on; rhythm lives here.
        let moment = Self.tutorialMoment(payload)
        if let tutorial {
            await tutorial.hold(until: moment, unless: { self.hasLeft })
            if hasLeft { return }
        }
        defer { tutorial?.presented(moment) }
        diag("ui.present", ["event": String(describing: payload).prefix(200).description,
                            "fastForward": fastForward])
        switch payload {
        case let .handBegan(_, _, _, _, _, _, bigBlind, seats):
            conductor.handBegan()          // reset once-per-hand voices (D-029)
            botColour.handBegan(seats: seats.map { ($0.seatID, $0.chips) })
            shown.clear()
            potAnnounced = false
            heroChipsAtHandStart = state.seat(heroSeatID)?.chips ?? 0
            fastForward = false
            reply.handBegan()
            preflopFoldThisHand = false
            sawFlopThisHand = false
            state = TableReducer.reduce(state, payload)
            speak(payload, "hand-start")   // croupier: "new hand"
            speakRole(payload)             // the human's OWN role, or silence (D-031)
            if bigBlind > rules.bigBlind { // decisive hand: blinds doubled (D-037)
                let (lead, fbKey) = casinoAudio.croupier(SoundCatalog.voHighStakes)
                conductor.say(lead: lead, fallback: fbKey.map(uiLocalized) ?? uiLocalized("announce.high.stakes"),
                              priority: .high, reason: "high-stakes")
            }
            await pace(payload, human: Pacing.seconds(for: payload))

        case let .streetOpened(.flop, cards):
            // The croupier says "flop", then the conductor reads the three cards
            // (D-029). Meanwhile reveal them one at a time.
            sawFlopThisHand = true
            speak(payload, "flop")
            let cardPace = mode.isEnabled ? 0.15 : 0.55
            for card in cards {
                state = TableReducer.reduce(state, .streetOpened(street: .flop, communityCards: [card]))
                await pause(cardPace)
            }
            await pace(payload, human: 0.25)

        case let .privateHoleCards(seatID, _) where seatID == heroSeatID:
            state = TableReducer.reduce(state, payload)
            speak(payload, "hero-cards")   // synthesis: the human's own cards
            await pace(payload, human: 0.6)

        case let .playerActed(seatID, action):
            state.activeSeatID = seatID
            let narrated = !fastForward                                        // (D-087)
            let answers = narrated && seatID != heroSeatID && reply.opponentActed()
            if seatID != heroSeatID {
                // The colour starts WITH the bot's "thinking" pause, not after it (D-133): a
                // short sound fills a silence that is there anyway, instead of holding back
                // the line that says what the bot did.
                sayColour(botColour.action(seat: seatID, kind: action.colourKind,
                                           answering: answers, audible: narrated), .toPromised)
                await pause(mode.isEnabled ? 0.1 : 0.55)                       // bot "thinking"
            }
            state = TableReducer.reduce(state, payload)
            if case .folded = action, !sawFlopThisHand { preflopFoldThisHand = true } // for the boost (D-037)
            if seatID == heroSeatID { reply.playerActed() }
            if narrated { speakAction(seatID: seatID, action: action, answers: answers) }  // (D-031)
            await pace(payload, human: 0.4)
            if state.activeSeatID == seatID { state.activeSeatID = nil }

        case let .handShown(seatID, _, category, bestFive):
            shown.show(seat: seatID, category: category, bestFive: bestFive)
            state = TableReducer.reduce(state, payload)
            speak(payload, "showdown")     // croupier "showdown" (once) + reveal
            await pace(payload, human: Pacing.seconds(for: payload))

        case .potAwarded:
            state = TableReducer.reduce(state, payload)
            speakPot(payload)              // pot voice once/hand + "you won with …"
            await pace(payload, human: 1.1)

        case let .handEnded(_, _, _, _, chips):
            state = TableReducer.reduce(state, payload)
            speakNetResult()
            // A bot's reaction to the hand, AFTER the pot conclusion and the player's own
            // result, and only on a channel with nothing else waiting (D-133).
            sayColour(botColour.handEnded(chips: chips), .toAnyLine)
            // Feed the boost BEFORE releasing the gate, so the producer sees the
            // updated streak when it acquires it for the next hand (D-037).
            if rules.decisiveHandBoost { boost.recordHand(anyFoldPreflop: preflopFoldThisHand) }
            if let tutorial {
                // The next hand is dealt when the croupier has finished with this one.
                await pace(payload, human: 1.2)
                tutorial.presented(.handEnded)
                await tutorial.hold(until: .nextDeal, unless: { self.hasLeft })
                await gate.release()
            } else {
                await gate.release() // let the producer deal the next hand
                await pace(payload, human: 1.2)
            }

        case .sessionEnded:
            state = TableReducer.reduce(state, payload)
            finishSession()

        default:
            // turn/river handled above; public hole-cards-dealt, busts, joins →
            // the map decides (mostly silent for the spoken layer).
            state = TableReducer.reduce(state, payload)
            speak(payload, "other")
            await pace(payload, human: Pacing.seconds(for: payload))
        }
    }

    /// Advances the visual timeline after an event. App VoiceOver mode ON → wait for
    /// the spoken channel (croupier + announcement queue) to go quiet, so eye and ear
    /// walk together (D-034); OFF → keep the fast internal human rhythm.
    private func pace(_ payload: EventPayload, human: Double) async {
        // Fast-forwarding after the human folded: no pause at all until the payoff.
        if fastForward, !Self.isPayoff(payload) { return }
        announcements.pacedWhenSilent = mode.isEnabled || tutorial != nil
        SpokenLog.log("visual \(eventLabel(payload)) listening=\(isListening)")
        // D-108: wait for the spoken channel whenever ANYONE is listening — iOS VoiceOver
        // running, not only the app's own pacing toggle. With iOS VoiceOver on and the app
        // toggle off (the player's real configuration), the game used to advance at the
        // fast internal rhythm, dealing the next hand while the previous hand's showdown
        // and result were still being spoken — so the two hands interleaved and the pot
        // result arrived nine seconds late. Now the producer is naturally held: the
        // consumer blocks on the narration before presenting the next event.
        // In a tutorial the table waits for the spoken channel always, VoiceOver or not: the
        // croupier speaks anyway, and a phrase never starts in the middle of the narration.
        if isListening || tutorial != nil {
            await awaitSpokenChannelQuiet()
        } else {
            await pause(human)
        }
    }

    /// Whether anyone is hearing the spoken channel: iOS VoiceOver is running, or the
    /// app's own VoiceOver mode is on. The visual/production timeline paces to the ear
    /// whenever this is true (D-108) — not only when the app toggle is on (D-034).
    private var isListening: Bool { mode.isEnabled || announcements.isVoiceOverRunning }

    /// Blocks until the spoken channel is idle: the conductor has nothing left to
    /// play/hand off, and the announcement queue is not speaking or holding (D-034).
    /// Events that produced no announcement leave it idle, so they show at once.
    /// Bounded by a safeguard so a stuck voice can never freeze the UI (D-056).
    private func awaitSpokenChannelQuiet() async {
        SpokenLog.log("visual WAIT begin (texas)")
        // ADAPTIVE cap (D-085): sized on what the spoken channel says it still owes,
        // so honest long narration is waited out and a genuine hang trips fast.
        let quiet = await SpokenChannelPacing.awaitQuiet(
            isQuiet: { self.conductor.isIdle && self.announcements.isQuiet },
            isCancelled: { Task.isCancelled },
            maxWait: SpokenChannelPacing.adaptiveMaxWait(channelRemaining: self.conductor.channelRemaining),
            label: "texas")
        SpokenLog.log("visual WAIT end (texas) quiet=\(quiet)")
    }

    private func eventLabel(_ payload: EventPayload) -> String {
        switch payload {
        case .handBegan: return "handBegan"
        case .blindPosted: return "blindPosted"
        case .holeCardsDealt: return "holeCardsDealt"
        case .privateHoleCards: return "privateHoleCards"
        case .playerActed: return "playerActed"
        case .streetOpened: return "streetOpened"
        case .handShown: return "handShown"
        case .potAwarded: return "potAwarded"
        case .handEnded: return "handEnded"
        case .playerBusted: return "playerBusted"
        default: return "other"
        }
    }

    /// Announces what the hand actually netted the player, when they gained (D-087).
    /// Sourced from the real change in their stack, not from a pot event's amount.
    private func speakNetResult() {
        let now = state.seat(heroSeatID)?.chips ?? 0
        let gain = now - heroChipsAtHandStart
        guard gain > 0 else { return }
        conductor.say(lead: nil, synthesis: SpeechMap.text(for: .heroNetWin(chips: gain)),
                      priority: .high, reason: "net-result")
    }

    /// The events that carry the RESULT of a hand — the only ones still narrated (and
    /// paced) while fast-forwarding past rounds the folded human cannot act in (D-087).
    static func isPayoff(_ payload: EventPayload) -> Bool {
        switch payload {
        case .handShown, .potAwarded, .handEnded, .playerBusted, .sessionEnded: return true
        default: return false
        }
    }

    /// Sends an event's spoken plan (croupier lead and/or synthesis, with fallback)
    /// to the conductor.
    private func speak(_ payload: EventPayload, _ reason: String = "") {
        if fastForward, !Self.isPayoff(payload) { return }
        say(SpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names), reason: reason)
    }

    /// The human's OWN role at the start of the hand, or silence (D-031). The
    /// button mp3 isn't produced yet, so its declared synthesis fallback speaks.
    private func speakRole(_ payload: EventPayload) {
        say(SpeechMap.roleAnnouncement(for: payload, heroSeatID: heroSeatID), reason: "role")
    }

    /// Sends a plan to the conductor, resolving the croupier LEAD + register fallback
    /// through the HOSTING CASINO's palette (D-067). For the Riverwood palette this is
    /// the identity — same SoundID, and the plan's own fallback — so it is unchanged.
    private func say(_ plan: SpeechPlan, reason: String) {
        let (lead, fbKey) = tableCroupier(plan.croupier)
        let fallback = fbKey.map(uiLocalized) ?? plan.croupierFallback.map(SpeechMap.text)
        conductor.say(lead: lead, synthesis: plan.synthesis.map(SpeechMap.text),
                      fallback: fallback, priority: priority(of: plan), reason: reason)
    }

    /// The table croupier's clip for a cue. In a tutorial it sounds only if the table's
    /// announcements have the voice of the tutorial's phrases: two croupiers in one hand
    /// would be worse than a silent one, and the script names every moment by itself (D-140).
    ///
    /// Only a CLIP is another voice. A cue whose file is not in the bundle is said by
    /// VoiceOver, like every other line of the table, and stays.
    private func tableCroupier(_ id: SoundID?) -> (sound: SoundID?, fallbackKey: String?) {
        let resolved = casinoAudio.croupier(id)
        if tutorial != nil, !casinoAudio.tableSpeaksInTutorials, let clip = resolved.sound, audio.isAvailable(clip) {
            return (nil, nil)
        }
        return resolved
    }

    /// An opponent's action: its attribution synthesis (medium priority — D-032), led by
    /// the croupier's "all-in". The bot's colour sound is no longer this item's lead: it
    /// went on the channel at the start of the bot's thinking pause (D-133). The human's
    /// own action is silent (only physical sounds).
    private func speakAction(seatID: Int, action: ActedAction, answers: Bool) {
        let plan = SpeechMap.plan(for: .playerActed(seatID: seatID, action: action),
                                  heroSeatID: heroSeatID, names: names)
        let synth = plan.synthesis.map(SpeechMap.text)
        // Priority from the MAP, not hardcoded (the D-094 trap): opponent chatter is LOW,
        // so the community board (medium) is not dropped in its favour (D-108) — and the
        // one action that answers the player is promised (D-120).
        let level = plan.synthesis.map {
            SpeechMap.priority(for: $0, answeringThePlayer: answers, inATutorial: tutorial != nil)
        } ?? .medium
        if plan.croupier != nil {                       // all-in (own or opponent)
            let (lead, fbKey) = tableCroupier(plan.croupier)
            conductor.say(lead: lead, leadCategory: .croupier, synthesis: synth,
                          fallback: fbKey.map(uiLocalized), priority: level, reason: "action-allin")
        } else if seatID != heroSeatID {                // opponent ordinary action
            conductor.say(lead: nil, synthesis: synth, priority: level, reason: "opp-action")
        }
    }

    /// A bot's colour sound, on the spoken channel as an item of its own: low priority,
    /// and giving up its turn rather than stand in front of what matters (D-133).
    private func sayColour(_ sound: SoundID?, _ yield: SpeechConductor.Yield) {
        guard let sound else { return }
        conductor.say(lead: sound, leadCategory: .botVoice, priority: .low,
                      reason: yield == .toAnyLine ? "bot-hand-end" : "bot-colour", yield: yield)
    }

    /// The announcement priority carried by a plan's synthesis (or fallback).
    private func priority(of plan: SpeechPlan) -> AnnouncementPriority {
        let taught = tutorial != nil
        if let s = plan.synthesis { return SpeechMap.priority(for: s, answeringThePlayer: false, inATutorial: taught) }
        if let f = plan.croupierFallback { return SpeechMap.priority(for: f, answeringThePlayer: false, inATutorial: taught) }
        return .medium
    }

    /// The pot conclusion, ONCE per hand (D-029 fix): the pot voice plus a
    /// synthesis naming the winner and — if it went to showdown — the winning hand.
    private func speakPot(_ payload: EventPayload) {
        guard case let .potAwarded(_, _, winners) = payload, !potAnnounced else { return }
        potAnnounced = true
        let plan = SpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names)
        let line = SpeechMap.potLine(winners: winners, shown: shown, heroSeatID: heroSeatID, names: names)
        let prio = line.map { SpeechMap.priority(for: $0, answeringThePlayer: false, inATutorial: tutorial != nil) } ?? .high
        let (lead, fbKey) = tableCroupier(plan.croupier)
        // ORDER CARRIES INFORMATION (D-085): the win/lose sting is the TRAILING cue of
        // this announcement, so it can never be heard before the line that says who won.
        // It used to be fired independently by the AudioDirector on `handEnded`, on its
        // own clock, and so regularly spoiled the result while this line was still queued.
        let sting = winners.contains(heroSeatID) ? SoundCatalog.fxWinHand : SoundCatalog.fxLoseHand
        conductor.say(lead: lead, synthesis: line.map(SpeechMap.text), fallback: fbKey.map(uiLocalized),
                      trailing: sting, priority: prio, reason: "pot")
    }

    // MARK: - The human's turn

    private func runHumanTurn(_ context: BotContext) async {
        // The player has left: never offer a turn again (D-086). The provider is
        // already abandoned, so the driver has its fold.
        if hasLeft { return }
        if let tutorial {
            await tutorial.hold(until: .turn, unless: { self.hasLeft })
            if hasLeft { return }
        }
        let info = HumanTurnInfo(from: context)
        humanTurn = info
        state.activeSeatID = heroSeatID
        diag("ui.suspend", ["kind": "turn", "toCall": info.toCall])
        // The croupier says "it's your turn" (vo_it_your_turn) — and that is ALL (D-055).
        // No "to call X, pot Y" synthesis: the Call button already shows "Call X" and
        // speaks the amount itself when VoiceOver reaches it, so the context line was
        // redundant and cut across the user reaching for their own cards.
        // The turn is time-critical: drop any stale narration still queued so the
        // "your turn" mp3 plays promptly rather than behind a backlog (D-031).
        conductor.flushPending()
        let (lead, fbKey) = tableCroupier(SoundCatalog.voYourTurn)
        conductor.say(lead: lead, synthesis: nil, fallback: fbKey.map(uiLocalized), priority: .high, reason: "your-turn")
        tutorial?.presented(.turn)
        await withCheckedContinuation { turnContinuation = $0 }
        humanTurn = nil
        raiseBox = nil
        if state.activeSeatID == heroSeatID { state.activeSeatID = nil }
    }

    /// Forwards the human's chosen action to the driver and resumes the turn.
    /// THE SAFETY BELT, correspondence half (D-106): the player may only act on a
    /// decision they are actually being SHOWN — nothing narrated may still be
    /// undelivered. Derived from published state, so the view renders with it.
    public var decisionIsShown: Bool {
        humanTurn != nil && turnContinuation != nil && undeliveredCount == 0
    }

    /// The gate for every intent that COMMITS the player to something (D-106). A
    /// press on a decision that is not fully shown, or within a finger bounce of
    /// the previous one, is refused with the project's rejection cue rather than
    /// silently: a press that does nothing and sounds like nothing reads as a
    /// broken app, and a blind player has no other way to tell the two apart.
    private func acceptsInput() -> Bool {
        guard humanTurn != nil, turnContinuation != nil else { return false }
        guard decisionIsShown, readiness.isSettled else {
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("input REFUSED (shown=\(decisionIsShown) settled=\(readiness.isSettled))")
            diag("ui.action", ["name": "input", "accepted": false,
                               "shown": decisionIsShown, "settled": readiness.isSettled])
            return false
        }
        diag("ui.action", ["name": "input", "accepted": true])
        return true
    }

    private func act(_ action: Action) {
        guard let continuation = turnContinuation else { return }
        turnContinuation = nil
        humanTurn = nil // hide immediately to prevent a double action
        raiseBox = nil
        readiness.accept()
        Task {
            await human.submit(action)
            continuation.resume()
        }
    }

    // MARK: - Action-bar intents (called by the view)

    public func fold() {
        guard tutorialAllows(.fold), acceptsInput() else { return }
        tutorial?.accepted(.fold)
        playUI(SoundCatalog.uiButtonTap)
        // FAST-FORWARD (D-087): once the human is out of the hand, the betting rounds
        // they are not part of are skipped — no pauses, no narration — and the hand
        // runs straight to the showdown, which IS narrated in full. Automatic, not
        // optional. This takes nothing away from reading the opponents: every surviving
        // hand is still announced; only the wait for rounds they cannot act in is cut.
        fastForward = true
        act(.fold)
    }

    public func checkOrCall() {
        guard tutorialAllows(.checkCall), let turn = humanTurn, acceptsInput() else { return }
        tutorial?.accepted(.checkCall)
        playUI(SoundCatalog.uiButtonTap)
        act(turn.canCheck ? .check : .call)
    }

    public func openRaiseBox() {
        guard tutorialAllows(.raise), let turn = humanTurn, turn.canBetOrRaise else { return }
        tutorial?.accepted(.raise)
        playUI(SoundCatalog.uiBoxOpen)
        diag("ui.suspend", ["kind": "raiseBox"])
        let box = RaiseBoxState(minTo: turn.minTo, maxTo: turn.maxTo, isBet: turn.isBet)
        raiseBox = box
        if let tutorial {
            // The box lands VoiceOver on its amount: declared now, so the phrase that explains
            // the box waits for that reading even if it is asked for before the box renders.
            AnnouncementQueue.landingAsked()
            tutorial.valueChanged(.amount(box.value))
            tutorial.presented(.boxOpened)
        }
        // No announcement here: opening moves VoiceOver focus onto the box title,
        // which already speaks the dialog name and the starting amount (D-027).
    }

    public func raisePlus() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiRaisePlus)
        box.increase(); raiseBox = box
        announcements.announceLiveValue(uiLocalized("announce.raise.value", box.value))
        tutorial?.valueChanged(.amount(box.value))
    }

    public func raiseMinus() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiRaiseMinus)
        box.decrease(); raiseBox = box
        announcements.announceLiveValue(uiLocalized("announce.raise.value", box.value))
        tutorial?.valueChanged(.amount(box.value))
    }

    public func raiseAllIn() {
        guard tutorialAllows(.raiseAllIn), var box = raiseBox else { return }
        playUI(SoundCatalog.uiAllInTrigger)
        box.toMax(); raiseBox = box
        announcements.announceLiveValue(uiLocalized("announce.raise.allin", box.value))
        tutorial?.valueChanged(.amount(box.value))
    }

    public func confirmRaise() {
        guard tutorialAllows(.raiseConfirm), let box = raiseBox, let turn = humanTurn, acceptsInput() else { return }
        tutorial?.accepted(.raiseConfirm)
        playUI(SoundCatalog.uiConfirm)
        let action: Action
        if box.isAtMax && turn.canAllIn {
            action = .allIn
        } else {
            action = box.isBet ? .bet(box.value) : .raise(box.value)
        }
        act(action)
    }

    public func cancelRaise() {
        guard tutorialAllows(.raiseCancel) else { return }
        playUI(SoundCatalog.uiBoxClose); raiseBox = nil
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

    /// What the element with this identifier reads right now — how the tutorial recognises
    /// where VoiceOver's cursor is when the system does not say which element it landed on.
    private func tutorialLabel(of identifier: String) -> String? {
        switch identifier {
        case "hero.stack": return uiLocalized("hero.stack.a11y", state.seat(heroSeatID)?.chips ?? 0)
        case "table.pot": return uiLocalized("pot.a11y", state.pot)
        case "hero.cards":
            return state.heroHole.flatMap { $0.count == 2 ? uiLocalized("hero.cards.a11y", CardText.spoken($0)) : nil }
                ?? uiLocalized("hero.nocards.a11y")
        case "table.board":
            return state.board.isEmpty ? uiLocalized("board.a11y.empty") : uiLocalized("board.a11y", CardText.spoken(state.board))
        case "opponent.1":
            return uiLocalized("seat.a11y.base", names[1] ?? "", state.seat(1)?.chips ?? 0)
        case "raise.allin": return uiLocalized("raise.allin.a11y")
        default: return nil
        }
    }

    // MARK: - Outcome

    private func finishSession() {
        let heroChips = state.seat(heroSeatID)?.chips ?? 0
        // Voluntary stand-up: no win/lose overlay, just cash out and return (D-036).
        if leaveAfterHand {
            onLeave(heroChips)
            return
        }
        // Bust or session win: show the outcome, then the overlay's button returns
        // to the casino with the remaining fiches cashed out.
        let didWin = heroChips > 0
        outcome = didWin ? .won : .lost
        conductor.say(lead: nil, synthesis: SpeechMap.text(for: didWin ? .sessionWon : .sessionLost),
                      priority: .high, reason: "session-end")
    }

    /// Returns to the Riverwood, cashing out the remaining fiches (D-036). Called by
    /// the end-of-session overlay's button.
    public func returnToCasino() {
        onLeave(state.seat(heroSeatID)?.chips ?? 0)
    }

    // MARK: - UI input sounds (played by the UI itself, not from the stream)

    /// Plays a UI-feedback sound for a direct user input (D-023: UI feedback is
    /// played directly, not via the event flow).
    private func playUI(_ id: SoundID) { audio.play(id, category: .ui) }

    // MARK: - Diagnostics (D-107) — gated, no-op when recording is off

    private var diagChannel: [String: Any] {
        ["game": "texas",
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

    // MARK: - Human rhythm

    private func pause(_ seconds: Double) async {
        let effective = fastMode ? 0.01 : seconds
        try? await Task.sleep(nanoseconds: UInt64(effective * 1_000_000_000))
    }
}
