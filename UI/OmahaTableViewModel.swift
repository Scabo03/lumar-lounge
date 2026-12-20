// OmahaTableViewModel.swift
// =====================================================================
// Owns the Skypool's Omaha Pot Limit session (human + three urban bots), turns its
// code-speed event stream into a human-paced, observable `OmahaTableState`, narrates
// it to VoiceOver, and drives the human's ONE decision point: a betting turn
// (fold/check/call, and a Pot-Limit raise box). It forwards the chosen action to the
// `HumanOmahaActionProvider` (D-066).
//
// It reuses the Texas synchronisation shape (D-021): the stream is relayed into a
// MainActor queue; the action bar / raise box appear when the paced display has caught
// up to the human's decision point (the provider is waiting). It reuses the shared
// spoken channel (`SpeechConductor` + `AnnouncementQueue`) and the app's VoiceOver
// mode for adaptive pacing (D-034). No game logic here.
//
// POT LIMIT (D-066): the raise box maximum is the POT-LIMIT cap the engine reports,
// which may be BELOW the whole stack — so "there is no all-in shove" when the stack
// exceeds the pot. The box's max button is "All-in" only when the max actually reaches
// the stack; otherwise it is "Pot", and both the caption and a VoiceOver cue say so.

import Foundation
import GameWorld
import GameEngine
import Audio

/// The information the action bar + raise box need on the human's betting turn.
public struct OmahaTurnInfo: Equatable, Sendable {
    public let toCall: Int
    public let potSize: Int
    public let heroStack: Int
    public let currentBet: Int
    public let canFold: Bool
    public let canCheck: Bool
    public let canCall: Bool
    public let callAmount: Int
    public let canBetOrRaise: Bool
    public let isBet: Bool
    public let minTo: Int
    public let maxTo: Int
    /// Whether betting to `maxTo` actually puts the hero all-in (stack ≤ pot cap). When
    /// false, the max is the POT and no shove is possible — the Pot-Limit distinction.
    public let canShove: Bool

    init(from context: OmahaBotContext) {
        let legal = context.legal
        toCall = context.toCall
        potSize = context.potSize
        heroStack = context.heroStack
        currentBet = context.currentBet
        canFold = legal.canFold
        canCheck = legal.canCheck
        canCall = legal.canCall
        callAmount = legal.callAmount
        if legal.canBet {
            canBetOrRaise = true; isBet = true; minTo = legal.minBetTo; maxTo = legal.maxBetTo
        } else if legal.canRaise {
            canBetOrRaise = true; isBet = false; minTo = legal.minRaiseTo; maxTo = legal.maxRaiseTo
        } else {
            canBetOrRaise = false; isBet = false; minTo = 0; maxTo = 0
        }
        // heroStreetBet = currentBet - toCall; the all-in "to" = streetBet + stack.
        let allInTo = (context.currentBet - context.toCall) + context.heroStack
        canShove = canBetOrRaise && maxTo >= allInTo
    }
}

@MainActor
public final class OmahaTableViewModel: ObservableObject {

    @Published public private(set) var state: OmahaTableState
    /// Non-nil while it's the human's betting turn (the action buttons are active).
    @Published public private(set) var humanTurn: OmahaTurnInfo?
    /// Non-nil while the Pot-Limit raise box is open.
    @Published public private(set) var raiseBox: RaiseBoxState? {
        // Every dismissal path — confirm, cancel, tap on the scrim — passes
        // through here, so the focus hand-off is declared once (D-092).
        // And the landing it causes is declared to the spoken channel there and then, so
        // a line said before the view has rendered waits for it too (D-122).
        didSet {
            guard oldValue != nil, raiseBox == nil else { return }
            focusReturnToken += 1
            AnnouncementQueue.landingAsked()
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
    private let session: OwnedSlot<OmahaSessionDriver>
    private let human = HumanOmahaActionProvider()
    private let announcements = AnnouncementQueue()
    private let gate = HandGate()
    private let fastMode: Bool
    /// The safety belt (D-106). Zero settle under `-uiTesting`, where input
    /// comes from a program rather than a finger.
    private var readiness: InputReadiness
    private let audio: AudioServicing
    private let audioDirector: OmahaAudioDirector
    private let conductor: SpeechConductor
    private let botColour: BotColour
    private let mode: AppVoiceOverMode
    private let rules: OmahaTableRules
    /// The hosting casino's audio palette (D-067): croupier voice + register, ambient,
    /// bot voices. Default `.skypool` (the Marble table's home).
    private let casinoAudio: CasinoAudio
    private let onLeave: (Int) -> Void

    private var leaveAfterHand = false
    /// Set once the player has stood up: stop narrating, never offer another turn (D-086).
    private var hasLeft = false
    /// Set when the HUMAN folds: the rest of the hand is fast-forwarded to the
    /// showdown instead of narrating rounds they cannot act in (D-087).
    private var fastForward = false
    /// Whether the player is still waiting for the table's answer to their action (D-120).
    private var reply = ReplyWatch()
    private var eventQueue: [OmahaEventPayload] = []
    /// How much of what just happened the player has NOT been shown yet (D-106).
    var undeliveredCount: Int { eventQueue.count }
    private var streamFinished = false
    private var turnContinuation: CheckedContinuation<Void, Never>?
    private var shownCategory: [Int: HandCategory] = [:]
    private var shownBestFive: [Int: [Card]] = [:]
    private var potAnnounced = false
    /// The turn info captured for the current raise box (its pot cap / shove state).
    private var raiseTurn: OmahaTurnInfo?

    /// - Parameter seed: `nil` (production default) → fresh RANDOM cards every hand
    ///   (D-047); a fixed value makes the whole session deterministic (tests/previews).
    public init(seed: UInt64? = nil, fastMode: Bool = false,
                audio: AudioServicing = NullAudioService(),
                mode: AppVoiceOverMode,
                rules: OmahaTableRules = .skypoolMarble,
                returnLabel: String,
                casinoAudio: CasinoAudio = .skypool,
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.rules = rules
        self.returnLabel = returnLabel
        self.casinoAudio = casinoAudio
        self.onLeave = onLeave

        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        let startingChips = rules.buyIn
        let nameKeys = ["seat.name.sky.novice", "seat.name.sky.rock", "seat.name.sky.aggressor"]
        let bots = zip(1...3, rules.personalities).map { (id: $0.0, personality: $0.1) }
        var assignments = [OmahaSeatAssignment(position: 0, playerID: 0, chips: startingChips, provider: human)]
        // A loop, not `map`: a closure written here would be main-actor isolated and so
        // would the seats it returned — and the driver built from them could not be
        // handed over (D-116).
        for bot in bots {
            assignments.append(OmahaSeatAssignment(position: bot.id, playerID: bot.id, chips: startingChips,
                                                   provider: OmahaBotActionProvider(HeuristicOmahaBot(personality: bot.personality,
                                                                                                      seed: UInt64(bot.id) * 101 &+ rootSeed))))
        }
        self.session = OwnedSlot(OmahaSessionDriver(capacity: 4, seats: assignments, buttonPosition: 0,
                                                    smallBlind: rules.smallBlind, bigBlind: rules.bigBlind,
                                                    seed: seed, escalation: rules.escalation))

        var names = [0: uiLocalized("seat.name.you")]
        for (bot, key) in zip(bots, nameKeys) { names[bot.id] = uiLocalized(key) }
        self.names = names

        let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
        self.audioDirector = OmahaAudioDirector(audio: audio, heroSeatID: 0,
                                                fastMode: fastMode,
                                                ambient: casinoAudio.ambient,
                                                chipSet: TableChipSet.forNewSession(seed: rootSeed))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)
        self.botColour = BotColour(heroSeatID: 0, characters: characters, seed: rootSeed &+ 555,
                                   voices: casinoAudio.botVoices)

        self.state = OmahaTableState(
            seats: ([0] + bots.map { $0.id }).map { OmahaSeatPresentation(id: $0, position: $0, chips: startingChips) },
            heroSeatID: 0, smallBlind: rules.smallBlind, bigBlind: rules.bigBlind)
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

    private func relay(_ stream: AsyncStream<OmahaSessionEvent>) async {
        for await event in stream { eventQueue.append(event.payload) }
        streamFinished = true
    }

    private func produce(_ driver: sending OmahaSessionDriver) async {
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
            } else if let context = await human.pendingContext {
                // D-106: the queue's emptiness was sampled BEFORE the actor hop
                // above; the relay can have appended what just happened during it.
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

    private func present(_ payload: OmahaEventPayload) async {
        diag("ui.present", ["event": String(describing: payload).prefix(200).description])
        switch payload {
        case let .handBegan(_, _, _, _, _, _, _, seats):
            fastForward = false      // a new hand: narrate it fully again (D-087)
            reply.handBegan()
            conductor.handBegan()
            botColour.handBegan(seats: seats.map { ($0.seatID, $0.chips) })
            shownCategory.removeAll()
            shownBestFive.removeAll()
            potAnnounced = false
            state = OmahaTableReducer.reduce(state, payload)
            speak(payload, "hand-start")
            speakRole(payload)
            await pace(payload, human: OmahaPacing.seconds(for: payload))

        case .stakesEscalated:
            state = OmahaTableReducer.reduce(state, payload)
            speak(payload, "stakes-up")
            await pace(payload, human: 0.9)

        case let .streetOpened(street, cards):
            speak(payload, "street")
            let cardPace = mode.isEnabled ? 0.15 : 0.5
            for card in cards {
                state = OmahaTableReducer.reduce(state, .streetOpened(street: street, communityCards: [card]))
                await pause(cardPace)
            }
            await pace(payload, human: 0.25)

        case let .privateHoleCards(seatID, _) where seatID == heroSeatID:
            state = OmahaTableReducer.reduce(state, payload)
            speak(payload, "hero-cards")
            await pace(payload, human: 0.7)

        case let .playerActed(seatID, action):
            state.activeSeatID = seatID
            let narrated = !fastForward                                        // (D-087)
            let answers = narrated && seatID != heroSeatID && reply.opponentActed()
            if seatID != heroSeatID {
                // The colour starts WITH the bot's thinking pause (D-133).
                sayColour(botColour.action(seat: seatID, kind: action.colourKind,
                                           answering: answers, audible: narrated), .toPromised)
                await pause(mode.isEnabled ? 0.1 : 0.55)
            }
            state = OmahaTableReducer.reduce(state, payload)
            if seatID == heroSeatID { reply.playerActed() }
            if narrated { speakAction(seatID: seatID, action: action, answers: answers) }
            await pace(payload, human: 0.4)
            if state.activeSeatID == seatID { state.activeSeatID = nil }

        case let .handShown(seatID, _, category, bestFive):
            shownCategory[seatID] = category
            shownBestFive[seatID] = bestFive
            state = OmahaTableReducer.reduce(state, payload)
            speak(payload, "showdown")
            await pace(payload, human: 1.0)

        case .potAwarded:
            state = OmahaTableReducer.reduce(state, payload)
            speakPot(payload)
            await pace(payload, human: 1.1)

        case let .handEnded(_, _, _, _, chips):
            state = OmahaTableReducer.reduce(state, payload)
            // A bot's reaction, after the pot conclusion, on a free channel only (D-133).
            sayColour(botColour.handEnded(chips: chips), .toAnyLine)
            await gate.release()
            await pace(payload, human: 1.2)

        case .sessionEnded:
            state = OmahaTableReducer.reduce(state, payload)
            finishSession()

        default:
            state = OmahaTableReducer.reduce(state, payload)
            speak(payload, "other")
            await pace(payload, human: OmahaPacing.seconds(for: payload))
        }
    }

    /// Pace to the ear whenever anyone is listening (iOS VoiceOver or app mode), D-108.
    private var isListening: Bool { mode.isEnabled || announcements.isVoiceOverRunning }

    private func pace(_ payload: OmahaEventPayload, human: Double) async {
        // Fast-forwarding after the human folded: no pause until the payoff (D-087).
        if fastForward, !Self.isPayoff(payload) { return }
        announcements.pacedWhenSilent = mode.isEnabled
        if isListening { await awaitSpokenChannelQuiet() } else { await pause(human) }
    }

    private func awaitSpokenChannelQuiet() async {
        SpokenLog.log("visual WAIT begin (omaha)")
        let quiet = await SpokenChannelPacing.awaitQuiet(
            isQuiet: { self.conductor.isIdle && self.announcements.isQuiet },
            isCancelled: { Task.isCancelled },
            maxWait: SpokenChannelPacing.adaptiveMaxWait(channelRemaining: self.conductor.channelRemaining),
            label: "omaha")
        SpokenLog.log("visual WAIT end (omaha) quiet=\(quiet)")
    }

    // MARK: - Speech

    /// The events carrying the RESULT — the only ones still narrated and paced while
    /// fast-forwarding past rounds the folded human cannot act in (D-087).
    static func isPayoff(_ payload: OmahaEventPayload) -> Bool {
        switch payload {
        case .handShown, .potAwarded, .handEnded, .playerBusted, .sessionEnded: return true
        default: return false
        }
    }

    private func speak(_ payload: OmahaEventPayload, _ reason: String = "") {
        if fastForward, !Self.isPayoff(payload) { return }
        say(OmahaSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names), reason: reason)
    }

    private func speakRole(_ payload: OmahaEventPayload) {
        say(OmahaSpeechMap.roleAnnouncement(for: payload, heroSeatID: heroSeatID), reason: "role")
    }

    /// Sends a plan to the conductor, resolving the croupier LEAD + register fallback
    /// through the HOSTING CASINO's palette (D-067) — the Skypool's own croupier here.
    private func say(_ plan: OmahaSpeechPlan, reason: String) {
        let (lead, fbKey) = casinoAudio.croupier(plan.croupier)
        let fallback = fbKey.map(uiLocalized) ?? plan.croupierFallback.map(OmahaSpeechMap.text)
        conductor.say(lead: lead, synthesis: plan.synthesis.map(OmahaSpeechMap.text),
                      fallback: fallback, priority: priority(of: plan), reason: reason)
    }

    private func speakAction(seatID: Int, action: OmahaActedAction, answers: Bool) {
        let plan = OmahaSpeechMap.plan(for: .playerActed(seatID: seatID, action: action),
                                       heroSeatID: heroSeatID, names: names)
        let synth = plan.synthesis.map(OmahaSpeechMap.text)
        // The map decides the priority (D-094): chatter is LOW, the one action that
        // answers the player is promised (D-120).
        let level = plan.synthesis.map { OmahaSpeechMap.priority(for: $0, answeringThePlayer: answers) } ?? .medium
        if plan.croupier != nil {
            let (lead, fbKey) = casinoAudio.croupier(plan.croupier)
            conductor.say(lead: lead, leadCategory: .croupier, synthesis: synth,
                          fallback: fbKey.map(uiLocalized), priority: level, reason: "action-allin")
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

    private func priority(of plan: OmahaSpeechPlan) -> AnnouncementPriority {
        if let s = plan.synthesis { return OmahaSpeechMap.priority(for: s) }
        if let f = plan.croupierFallback { return OmahaSpeechMap.priority(for: f) }
        return .medium
    }

    private func speakPot(_ payload: OmahaEventPayload) {
        guard case let .potAwarded(_, _, winners) = payload, !potAnnounced else { return }
        potAnnounced = true
        let plan = OmahaSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names)
        let joined = winners.map { names[$0] ?? "\($0)" }.joined(separator: ", ")
        let ref = winners.first
        let line: OmahaSynthLine?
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
        let prio = line.map(OmahaSpeechMap.priority) ?? .high
        let (lead, fbKey) = casinoAudio.croupier(plan.croupier)
        conductor.say(lead: lead, synthesis: line.map(OmahaSpeechMap.text), fallback: fbKey.map(uiLocalized),
                      priority: prio, reason: "pot")
    }

    // MARK: - The human's betting turn

    private func runHumanTurn(_ context: OmahaBotContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        let info = OmahaTurnInfo(from: context)
        humanTurn = info
        diag("ui.suspend", ["kind": "turn"])
        state.activeSeatID = heroSeatID
        conductor.flushPending()
        // The croupier's "it's your turn" — the casino's own voice (silent until its mp3
        // exists → the register fallback so the blind player always hears the turn, D-067).
        let (lead, fbKey) = casinoAudio.croupier(SoundCatalog.voSkyYourTurn)
        conductor.say(lead: lead, synthesis: nil,
                      fallback: fbKey.map(uiLocalized) ?? uiLocalized("omaha.announce.yourturn"),
                      priority: .high, reason: "your-turn")
        await withCheckedContinuation { turnContinuation = $0 }
        humanTurn = nil
        raiseBox = nil
        if state.activeSeatID == heroSeatID { state.activeSeatID = nil }
    }

    /// THE SAFETY BELT, correspondence half (D-106): the player may only act on a
    /// decision they are actually being SHOWN — nothing narrated may still be
    /// undelivered. Derived from published state, so the view renders with it.
    public var decisionIsShown: Bool {
        humanTurn != nil && turnContinuation != nil && undeliveredCount == 0
    }

    /// The gate for every intent that COMMITS the player to something (D-106).
    /// A refused press sounds the rejection cue rather than doing nothing
    /// silently, which a blind player could not tell from a broken app.
    private func acceptsInput() -> Bool {
        guard humanTurn != nil, turnContinuation != nil else { return false }
        guard decisionIsShown, readiness.isSettled else {
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("input REFUSED (shown=\(decisionIsShown) settled=\(readiness.isSettled))")
            diag("ui.action", ["name": "input", "accepted": false])
            return false
        }
        diag("ui.action", ["name": "input", "accepted": true])
        return true
    }

    private func act(_ action: OmahaAction) {
        guard let continuation = turnContinuation else { return }
        turnContinuation = nil
        humanTurn = nil
        raiseBox = nil
        readiness.accept()
        Task {
            await human.submit(action)
            continuation.resume()
        }
    }

    // MARK: - Action-bar + raise-box intents (called by the view)

    public func fold() {
        guard acceptsInput() else { return }
        playUI(SoundCatalog.uiButtonTap)
        fastForward = true      // run straight to the showdown (D-087)
        act(.fold)
    }

    public func checkOrCall() {
        guard let turn = humanTurn, acceptsInput() else { return }
        playUI(SoundCatalog.uiButtonTap)
        act(turn.canCheck ? .check : .call)
    }

    public func openRaiseBox() {
        guard let turn = humanTurn, turn.canBetOrRaise else { return }
        playUI(SoundCatalog.uiBoxOpen)
        raiseTurn = turn
        diag("ui.suspend", ["kind": "raiseBox"])
        raiseBox = RaiseBoxState(minTo: turn.minTo, maxTo: turn.maxTo, isBet: turn.isBet)
    }

    /// Whether the current raise box's max is a real all-in shove (else it's the pot).
    public var raiseCanShove: Bool { raiseTurn?.canShove ?? false }
    /// The Pot-Limit cap (max "to") for the current raise box, for the caption.
    public var raiseCapTo: Int { raiseTurn?.maxTo ?? 0 }

    public func raisePlus() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiRaisePlus)
        box.increase(); raiseBox = box
        announceRaiseValue(box)
    }

    public func raiseMinus() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiRaiseMinus)
        box.decrease(); raiseBox = box
        announceRaiseValue(box)
    }

    /// Jump to the maximum: an all-in if the stack allows it, otherwise the pot cap.
    public func raiseMax() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiAllInTrigger)
        box.toMax(); raiseBox = box
        announceRaiseValue(box)
    }

    /// Announce the new amount; at the pot-capped maximum say so explicitly (D-066).
    private func announceRaiseValue(_ box: RaiseBoxState) {
        if box.isAtMax && !raiseCanShove {
            announcements.announceLiveValue(uiLocalized("omaha.raise.cap.a11y", box.value))
        } else {
            announcements.announceLiveValue(uiLocalized("omaha.raise.value.a11y", box.value))
        }
    }

    public func confirmRaise() {
        guard let box = raiseBox, acceptsInput() else { return }
        playUI(SoundCatalog.uiConfirm)
        // Always a bet/raise "to" the chosen value: the engine makes it all-in
        // automatically when the value equals the whole stack; a pot-capped max is a
        // pot-sized bet, never a shove (Pot Limit — D-066).
        act(box.isBet ? .bet(box.value) : .raise(box.value))
    }

    public func cancelRaise() { playUI(SoundCatalog.uiBoxClose); raiseBox = nil }

    // MARK: - Outcome

    private func finishSession() {
        let heroChips = state.seat(heroSeatID)?.chips ?? 0
        if leaveAfterHand { onLeave(heroChips); return }
        let didWin = heroChips > 0
        outcome = didWin ? .won : .lost
        conductor.say(lead: nil, synthesis: OmahaSpeechMap.text(for: didWin ? .sessionWon : .sessionLost),
                      priority: .high, reason: "session-end")
    }

    public func returnToCasino() { onLeave(state.seat(heroSeatID)?.chips ?? 0) }

    // MARK: - Helpers

    private func playUI(_ id: SoundID) { audio.play(id, category: .ui) }

    // MARK: - Diagnostics (D-107) — gated, no-op when recording is off

    private var diagChannel: [String: Any] {
        ["game": "omaha",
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

    private func pause(_ seconds: Double) async {
        let effective = fastMode ? 0.01 : seconds
        try? await Task.sleep(nanoseconds: UInt64(effective * 1_000_000_000))
    }
}
