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
    private var shownCategory: [Int: HandCategory] = [:]
    private var shownBestFive: [Int: [Card]] = [:]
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
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.rules = rules
        self.returnLabel = returnLabel
        self.onLeave = onLeave

        // Concrete root seed for bots/audio (random per session in production); the
        // DRIVER gets the optional `seed`, so nil makes it draw a fresh random seed
        // for every deal.
        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        let startingChips = rules.buyIn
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
        self.session = OwnedSlot(DrawSessionDriver(capacity: 4, seats: assignments, buttonPosition: 0,
                                                   ante: rules.ante, smallBet: rules.smallBet, bigBet: rules.bigBet, seed: seed,
                                                   progressiveAnte: rules.progressiveAnte, decisiveHands: rules.decisiveHands))

        var names = [0: uiLocalized("seat.name.you")]
        for (bot, key) in zip(bots, nameKeys) { names[bot.id] = uiLocalized(key) }
        self.names = names

        let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
        self.audioDirector = DrawAudioDirector(audio: audio, heroSeatID: 0,
                                               fastMode: fastMode,
                                               chipSet: TableChipSet.forNewSession(seed: rootSeed))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)
        // The Whiskey table is the Riverwood's: its bots have the Riverwood's colour (D-067).
        self.botColour = BotColour(heroSeatID: 0, characters: characters, seed: rootSeed &+ 777,
                                   voices: CasinoAudio.riverwood.botVoices)

        self.state = DrawTableState(
            seats: ([0] + bots.map { $0.id }).map { DrawSeatPresentation(id: $0, position: $0, chips: startingChips) },
            phase: .idle, heroSeatID: 0)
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
        _ = await (relaying, producing, consuming, narrating)
    }

    private func relay(_ stream: AsyncStream<DrawSessionEvent>) async {
        for await event in stream { eventQueue.append(event.payload) }
        streamFinished = true
    }

    private func produce(_ driver: sending DrawSessionDriver) async {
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

    private func present(_ payload: DrawEventPayload) async {
        diag("ui.present", ["event": String(describing: payload).prefix(200).description])
        switch payload {
        case let .handBegan(_, _, _, _, _, _, carriedPot, seats):
            fastForward = false      // a new hand: narrate it fully again (D-087)
            reply.handBegan()
            conductor.handBegan()
            botColour.handBegan(seats: seats.map { ($0.seatID, $0.chips) })
            shownCategory.removeAll()
            shownBestFive.removeAll()
            potAnnounced = false
            state = DrawTableReducer.reduce(state, payload)
            speak(payload, "ante")
            if carriedPot > 0 {                       // the progressive pot grew (D-040)
                // ONE line (D-051): the croupier voice, or its fallback until the mp3
                // exists — not a synthesis too, which would double the same text.
                conductor.say(lead: SoundCatalog.voCarriedPot,
                              fallback: DrawSpeechMap.text(for: .carriedPot(carriedPot)),
                              priority: .high, reason: "carried-pot")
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
            shownCategory[seatID] = category
            shownBestFive[seatID] = bestFive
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
            await gate.release()
            await pace(payload, human: 1.2)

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
        announcements.pacedWhenSilent = mode.isEnabled
        if isListening { await awaitSpokenChannelQuiet() } else { await pause(human) }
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
        conductor.say(lead: plan.croupier, synthesis: plan.synthesis.map(DrawSpeechMap.text),
                      fallback: plan.croupierFallback.map(DrawSpeechMap.text),
                      priority: priority(of: plan), reason: reason)
    }

    private func speakAction(seatID: Int, action: DrawActedAction, answers: Bool) {
        let plan = DrawSpeechMap.plan(for: .playerActed(seatID: seatID, action: action, round: .first),
                                      heroSeatID: heroSeatID, names: names)
        let synth = plan.synthesis.map(DrawSpeechMap.text)
        // The map decides the priority (D-094), and the one action that answers the
        // player is promised (D-120).
        let level = plan.synthesis.map { DrawSpeechMap.priority(for: $0, answeringThePlayer: answers) } ?? .medium
        if plan.croupier != nil {
            conductor.say(lead: plan.croupier, leadCategory: .croupier, synthesis: synth,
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
        if let s = plan.synthesis { return DrawSpeechMap.priority(for: s) }
        if let f = plan.croupierFallback { return DrawSpeechMap.priority(for: f) }
        return .medium
    }

    private func speakPot(_ payload: DrawEventPayload) {
        guard case let .potAwarded(_, _, winners) = payload, !potAnnounced else { return }
        potAnnounced = true
        let plan = DrawSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names)
        let joined = winners.map { names[$0] ?? "\($0)" }.joined(separator: ", ")
        let ref = winners.first    // any winner: in a split all share the same hand
        let line: DrawSynthLine?
        if winners.count > 1 {
            line = .splitWon(who: joined, category: ref.flatMap { shownCategory[$0] },
                             bestFive: ref.flatMap { shownBestFive[$0] })
        } else if winners.contains(heroSeatID) {
            line = .heroWon(category: shownCategory[heroSeatID], bestFive: shownBestFive[heroSeatID])
        } else if let winner = winners.first {
            line = .otherWon(who: names[winner] ?? "\(winner)",
                             category: shownCategory[winner], bestFive: shownBestFive[winner])
        } else {
            line = nil
        }
        let prio = line.map(DrawSpeechMap.priority) ?? .high
        conductor.say(lead: plan.croupier, synthesis: line.map(DrawSpeechMap.text), priority: prio, reason: "pot")
    }

    // MARK: - The human's betting turn

    private func runBettingTurn(_ context: DrawBotContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        let info = DrawBettingTurn(from: context)
        bettingTurn = info
        state.activeSeatID = heroSeatID
        diag("ui.suspend", ["kind": "turn"])
        // Just the "it's your turn" mp3 — no "to call X, pot Y" synthesis (D-055): the
        // Call button shows and speaks the amount itself, so the context was redundant.
        conductor.flushPending()
        conductor.say(lead: SoundCatalog.voYourTurn, synthesis: nil, priority: .high, reason: "your-turn")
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
        guard acceptsInput() else { return }
        playUI(SoundCatalog.uiButtonTap)
        fastForward = true      // run straight to the showdown (D-087)
        act(.fold)
    }
    public func checkOrCall() {
        guard let turn = bettingTurn, acceptsInput() else { return }
        playUI(SoundCatalog.uiButtonTap)
        act(turn.canCheck ? .check : .call)
    }
    public func betOpen() {
        guard bettingTurn?.canBet == true, acceptsInput() else { return }
        playUI(SoundCatalog.uiConfirm)
        act(.bet)
    }
    public func raise() {
        guard bettingTurn?.canRaise == true, acceptsInput() else { return }
        playUI(SoundCatalog.uiConfirm)
        act(.raise)
    }

    // MARK: - The human's draw turn

    private func runDrawTurn(_ context: DrawDrawContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        diag("ui.suspend", ["kind": "drawBox"])
        drawBox = DrawBoxState(cards: context.cards)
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
        guard var box = drawBox else { return }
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
        guard let box = drawBox, let continuation = drawContinuation else { return }
        // The exchange is committing too, and irreversible (D-106).
        guard undeliveredCount == 0, readiness.isSettled else {
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("discards REFUSED (undelivered=\(undeliveredCount) settled=\(readiness.isSettled))")
            diag("ui.action", ["name": "confirmDraw", "accepted": false])
            return
        }
        diag("ui.action", ["name": "confirmDraw", "accepted": true])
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
