// StudTableViewModel.swift
// =====================================================================
// Owns the ClockTower's Seven-Card Stud Pot Limit session (human + two of the tower's
// regulars), turns its code-speed event stream into a human-paced, observable
// `StudTableState`, narrates it to VoiceOver, and drives the human's ONE decision point:
// a betting turn (fold/check/call, and a Pot-Limit raise box). It forwards the chosen
// action to the `HumanStudActionProvider` (D-077).
//
// It reuses the proven synchronisation shape (D-021): the stream is relayed into a
// MainActor queue; the action bar / raise box appear when the paced display has caught up
// to the human's decision point (the provider is waiting). It reuses the shared spoken
// channel (`SpeechConductor` + `AnnouncementQueue`) and the app's VoiceOver mode for
// adaptive pacing (D-034). It narrates the HOUSE PRIZE (D-078). No game logic here.
//
// POT LIMIT (D-077): the raise box maximum is the cap the engine reports, which may be
// BELOW the stack — so "there is no all-in shove" when the stack exceeds the pot. The
// box's max button is "All-in" only when the max actually reaches the stack; otherwise
// "Pot" (reusing the Omaha box behaviour, D-066).

import Foundation
import GameWorld
import GameEngine
import Audio

/// The information the action bar + raise box need on the human's betting turn.
public struct StudTurnInfo: Equatable, Sendable {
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
    /// Whether betting to `maxTo` actually puts the hero all-in. When false, the max is the
    /// POT and no shove is possible — the Pot-Limit distinction.
    public let canShove: Bool

    init(from context: StudBotContext) {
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
        let allInTo = (context.currentBet - context.toCall) + context.heroStack
        canShove = canBetOrRaise && maxTo >= allInTo
    }
}

@MainActor
public final class StudTableViewModel: ObservableObject {

    @Published public private(set) var state: StudTableState
    @Published public private(set) var humanTurn: StudTurnInfo?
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
    private let session: OwnedSlot<StudSessionDriver>
    private let human = HumanStudActionProvider()
    private let announcements = AnnouncementQueue()
    private let gate = HandGate()
    private let fastMode: Bool
    /// The safety belt (D-106). Zero settle under `-uiTesting`, where input
    /// comes from a program rather than a finger.
    private var readiness: InputReadiness
    private let audio: AudioServicing
    private let audioDirector: StudAudioDirector
    private let conductor: SpeechConductor
    private let mode: AppVoiceOverMode
    private let casinoAudio: CasinoAudio
    private let onLeave: (Int) -> Void
    /// The House Prize amount, paid ONLY at cash-out on a full-table win (D-079). The
    /// driver/table never sees it.
    private let housePrize: Int

    private var leaveAfterHand = false
    /// Set once the player has stood up: stop narrating, never offer another turn (D-086).
    private var hasLeft = false
    /// Set when the HUMAN folds: the rest of the hand is fast-forwarded to the
    /// showdown instead of narrating rounds they cannot act in (D-087).
    private var fastForward = false
    /// Whether the player is still waiting for the table's answer to their action (D-120).
    private var reply = ReplyWatch()
    private var eventQueue: [StudEventPayload] = []
    /// How much of what just happened the player has NOT been shown yet (D-106).
    var undeliveredCount: Int { eventQueue.count }
    private var streamFinished = false
    private var turnContinuation: CheckedContinuation<Void, Never>?
    private var shownCategory: [Int: HandCategory] = [:]
    private var shownBestFive: [Int: [Card]] = [:]
    private var potAnnounced = false
    /// The hero's two third-street down cards, held until the up card joins them
    /// so the hand is spoken as one whole (D-094).
    private var pendingHeroDownCards: [Card]?
    private var raiseTurn: StudTurnInfo?

    /// - Parameter seed: `nil` (production) → fresh RANDOM cards every hand (D-047); a
    ///   fixed value makes the whole session deterministic (tests/previews).
    public init(seed: UInt64? = nil, fastMode: Bool = false,
                audio: AudioServicing = NullAudioService(),
                mode: AppVoiceOverMode,
                rules: StudTableRules = .clockTower,
                returnLabel: String,
                casinoAudio: CasinoAudio = .clockTower,
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.returnLabel = returnLabel
        self.casinoAudio = casinoAudio
        self.onLeave = onLeave
        self.housePrize = rules.housePrize

        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        let startingChips = rules.buyIn
        let nameKeys = ["seat.name.clock.student", "seat.name.clock.professor"]
        let bots = zip(1...rules.personalities.count, rules.personalities).map { (id: $0.0, personality: $0.1) }
        var assignments = [StudSeatAssignment(position: 0, playerID: 0, chips: startingChips, provider: human)]
        // A loop, not `map`: a closure written here would be main-actor isolated and so
        // would the seats it returned — and the driver built from them could not be
        // handed over (D-116).
        for bot in bots {
            assignments.append(StudSeatAssignment(position: bot.id, playerID: bot.id, chips: startingChips,
                                                  provider: StudBotActionProvider(HeuristicStudBot(personality: bot.personality,
                                                                                                   seed: UInt64(bot.id) * 101 &+ rootSeed))))
        }
        self.session = OwnedSlot(StudSessionDriver(capacity: bots.count + 1, seats: assignments,
                                                   ante: rules.ante, bringIn: rules.bringIn, bet: rules.bet,
                                                   seed: seed, escalation: rules.escalation))

        var names = [0: uiLocalized("seat.name.you")]
        for (bot, key) in zip(bots, nameKeys) { names[bot.id] = uiLocalized(key) }
        self.names = names

        self.audioDirector = StudAudioDirector(audio: audio, heroSeatID: 0, fastMode: fastMode,
                                               seed: rootSeed, ambient: casinoAudio.ambient,
                                               chipSet: TableChipSet.forNewSession(seed: rootSeed))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)

        self.state = StudTableState(
            seats: ([0] + bots.map { $0.id }).map { StudSeatPresentation(id: $0, position: $0, chips: startingChips) },
            ante: rules.ante, bringIn: rules.bringIn, bet: rules.bet, heroSeatID: 0)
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
        // THE HOUSE PRIZE NEEDS NO SPECIAL CASE (D-086): it is paid only to a player who
        // BEAT THE TABLE (D-079), and abandoning leaves at least one opponent alive, so
        // `beatTheTable` is false and no prize is earned. What CAN come home is a
        // fraction of the stack, scaled by how well the player was doing (D-099) — the
        // prize logic is untouched (it was zero here anyway).
        let opponents = state.opponents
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

    private func relay(_ stream: AsyncStream<StudSessionEvent>) async {
        for await event in stream { eventQueue.append(event.payload) }
        streamFinished = true
    }

    private func produce(_ driver: sending StudSessionDriver) async {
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

    private func present(_ payload: StudEventPayload) async {
        diag("ui.present", ["event": String(describing: payload).prefix(200).description])
        switch payload {
        case .handBegan:
            fastForward = false      // a new hand: narrate it fully again (D-087)
            reply.handBegan()
            pendingHeroDownCards = nil
            conductor.handBegan()
            shownCategory.removeAll()
            shownBestFive.removeAll()
            potAnnounced = false
            state = StudTableReducer.reduce(state, payload)
            speak(payload, "hand-start")
            await pace(payload)

        case let .streetBegan(street) where street != .third:
            state = StudTableReducer.reduce(state, payload)
            speak(payload, "street")
            await pace(payload)

        case let .upCardDealt(seatID, card, street):
            state = StudTableReducer.reduce(state, payload)
            // THIRD STREET, HERO: the two down cards were held back just above, so
            // the hand is spoken here as ONE line of three (D-094).
            if seatID == heroSeatID, street == .third, let down = pendingHeroDownCards {
                pendingHeroDownCards = nil
                say(StudSpeechPlan(synthesis: .heroCards(down + [card])), reason: "hero-cards")
            } else {
                speak(payload, "upcard")
            }
            // First deal (third street) is quick; later reveals are a beat slower.
            await pace(payload, override: street == .third ? 0.35 : nil)

        case let .privateDownCards(seatID, cards) where seatID == heroSeatID:
            state = StudTableReducer.reduce(state, payload)
            // On third street the hero's own hand is TWO down cards plus the up card
            // that follows immediately. Speaking the pair on its own announced "le tue
            // carte" and then listed two of three, with the third arriving as a
            // separate sentence — the split D-089 set out to remove, reintroduced one
            // event earlier. So the pair is HELD and spoken with the up card as one
            // whole. The last down card of seventh street (a single) still speaks at
            // once: there is nothing to join it to.
            if cards.count == 2 {
                pendingHeroDownCards = cards
            } else {
                speak(payload, "hero-cards")
                await pace(payload)
            }

        case .bringInPosted:
            state = StudTableReducer.reduce(state, payload)
            speak(payload, "bring-in")
            await pace(payload)

        case let .playerActed(seatID, action):
            state.activeSeatID = seatID
            if seatID != heroSeatID { await pause(mode.isEnabled ? 0.1 : 0.5) }
            state = StudTableReducer.reduce(state, payload)
            if seatID == heroSeatID { reply.playerActed() }
            if !fastForward { speakAction(seatID: seatID, action: action) }  // (D-087)
            await pace(payload)
            if state.activeSeatID == seatID { state.activeSeatID = nil }

        case let .handShown(seatID, _, category, bestFive):
            shownCategory[seatID] = category
            shownBestFive[seatID] = bestFive
            state = StudTableReducer.reduce(state, payload)
            speak(payload, "showdown")
            await pace(payload)

        case .potAwarded:
            state = StudTableReducer.reduce(state, payload)
            speakPot(payload)
            await pace(payload)

        case .handEnded:
            state = StudTableReducer.reduce(state, payload)
            await gate.release()
            await pace(payload)

        case .sessionEnded:
            state = StudTableReducer.reduce(state, payload)
            finishSession()

        default:
            state = StudTableReducer.reduce(state, payload)
            await pace(payload)
        }
    }

    /// Pace to the ear whenever anyone is listening (iOS VoiceOver or app mode), D-108.
    private var isListening: Bool { mode.isEnabled || announcements.isVoiceOverRunning }

    private func pace(_ payload: StudEventPayload, override: Double? = nil) async {
        // Fast-forwarding after the human folded: no pause until the payoff (D-087).
        if fastForward, !Self.isPayoff(payload) { return }
        announcements.pacedWhenSilent = mode.isEnabled
        if isListening { await awaitSpokenChannelQuiet() }
        else { await pause(override ?? StudPacing.seconds(for: payload)) }
    }

    private func awaitSpokenChannelQuiet() async {
        SpokenLog.log("visual WAIT begin (stud)")
        let quiet = await SpokenChannelPacing.awaitQuiet(
            isQuiet: { self.conductor.isIdle && self.announcements.isQuiet },
            isCancelled: { Task.isCancelled },
            maxWait: SpokenChannelPacing.adaptiveMaxWait(channelRemaining: self.conductor.channelRemaining),
            label: "stud")
        SpokenLog.log("visual WAIT end (stud) quiet=\(quiet)")
    }

    // MARK: - Speech

    /// The events carrying the RESULT — the only ones still narrated and paced while
    /// fast-forwarding past rounds the folded human cannot act in (D-087).
    static func isPayoff(_ payload: StudEventPayload) -> Bool {
        switch payload {
        case .handShown, .potAwarded, .handEnded, .playerBusted, .sessionEnded: return true
        default: return false
        }
    }

    private func speak(_ payload: StudEventPayload, _ reason: String = "") {
        if fastForward, !Self.isPayoff(payload) { return }
        say(StudSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names), reason: reason)
    }

    /// Sends a plan to the conductor, resolving the croupier LEAD + register fallback
    /// through the HOSTING CASINO's palette (D-067) — the ClockTower custode here.
    private func say(_ plan: StudSpeechPlan, reason: String) {
        let (lead, fbKey) = casinoAudio.croupier(plan.croupier)
        let fallback = fbKey.map(uiLocalized) ?? plan.croupierFallback.map(StudSpeechMap.text)
        conductor.say(lead: lead, synthesis: plan.synthesis.map(StudSpeechMap.text),
                      fallback: fallback, priority: priority(of: plan), reason: reason)
    }

    private func speakAction(seatID: Int, action: StudActedAction) {
        let plan = StudSpeechMap.plan(for: .playerActed(seatID: seatID, action: action),
                                      heroSeatID: heroSeatID, names: names)
        let synth = plan.synthesis.map(StudSpeechMap.text)
        // The priority comes from the MAP, which is the authority (D-029). It was
        // pinned to `.medium` here, which quietly overrode it — so the demotion of
        // opponent chatter below the up cards (D-094) would have had no effect at
        // the one place it is delivered. The one action that answers the player is
        // promised (D-120).
        let answers = seatID != heroSeatID && reply.opponentActed()
        let level = plan.synthesis.map { StudSpeechMap.priority(for: $0, answeringThePlayer: answers) }
            ?? priority(of: plan)
        if plan.croupier != nil {
            let (lead, fbKey) = casinoAudio.croupier(plan.croupier)
            conductor.say(lead: lead, synthesis: synth,
                          fallback: fbKey.map(uiLocalized) ?? plan.croupierFallback.map(StudSpeechMap.text),
                          priority: level, reason: "action-allin")
        } else if let synth {
            conductor.say(lead: nil, synthesis: synth, priority: level, reason: "opp-action")
        }
    }

    private func priority(of plan: StudSpeechPlan) -> AnnouncementPriority {
        if let s = plan.synthesis { return StudSpeechMap.priority(for: s) }
        if let f = plan.croupierFallback { return StudSpeechMap.priority(for: f) }
        return .medium
    }

    private func speakPot(_ payload: StudEventPayload) {
        guard case let .potAwarded(_, _, winners) = payload, !potAnnounced else { return }
        potAnnounced = true
        let plan = StudSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names)
        let joined = winners.map { names[$0] ?? "\($0)" }.joined(separator: ", ")
        let ref = winners.first
        let line: StudSynthLine?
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
        let prio = line.map(StudSpeechMap.priority) ?? .high
        let (lead, _) = casinoAudio.croupier(plan.croupier)
        conductor.say(lead: lead, synthesis: line.map(StudSpeechMap.text), priority: prio, reason: "pot")
    }

    // MARK: - The human's betting turn

    private func runHumanTurn(_ context: StudBotContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        let info = StudTurnInfo(from: context)
        humanTurn = info
        state.activeSeatID = heroSeatID
        diag("ui.suspend", ["kind": "turn"])
        conductor.flushPending()
        // No tower "your turn" mp3 was delivered → the synthesis "A te la parola" speaks it
        // (kept as an ESSENTIAL turn signal for the blind player, D-080).
        let (lead, fbKey) = casinoAudio.croupier(SoundCatalog.voTowerYourTurn)
        conductor.say(lead: lead, synthesis: nil,
                      fallback: fbKey.map(uiLocalized) ?? uiLocalized("stud.announce.yourturn"),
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
            diag("ui.action", ["name": "input", "accepted": false])
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("input REFUSED (shown=\(decisionIsShown) settled=\(readiness.isSettled))")
            return false
        }
        diag("ui.action", ["name": "input", "accepted": true])
        return true
    }

    private func act(_ action: StudAction) {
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

    public var raiseCanShove: Bool { raiseTurn?.canShove ?? false }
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

    public func raiseMax() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiAllInTrigger)
        box.toMax(); raiseBox = box
        announceRaiseValue(box)
    }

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
        act(box.isBet ? .bet(box.value) : .raise(box.value))
    }

    public func cancelRaise() { playUI(SoundCatalog.uiBoxClose); raiseBox = nil }

    // MARK: - Outcome & the House Prize (D-079)

    /// Whether the player BEAT THE TABLE: they still have chips and both opponents are out.
    private var beatTheTable: Bool {
        HousePrize.beatTheTable(heroChips: state.seat(heroSeatID)?.chips ?? 0,
                                opponentChips: state.opponents.map { $0.chips })
    }

    /// The chips to cash out: the hero's remaining table chips PLUS the House Prize, but
    /// ONLY on a full-table win (D-079). This is the sole place the prize enters the
    /// economy — a GameWorld pure function at the persistent-chips boundary; no table stack
    /// is ever touched.
    private var heroCashOut: Int {
        HousePrize.cashOut(heroChips: state.seat(heroSeatID)?.chips ?? 0,
                           opponentChips: state.opponents.map { $0.chips }, prize: housePrize)
    }

    private func finishSession() {
        let heroChips = state.seat(heroSeatID)?.chips ?? 0
        if leaveAfterHand { onLeave(heroCashOut); return }
        let didWin = heroChips > 0
        outcome = didWin ? .won : .lost
        // On a full-table win, the custode announces the House Prize (no mp3 delivered → the
        // synthesis speaks the reward, D-079/D-080), spoken once, at the end.
        if beatTheTable, housePrize > 0 {
            let (lead, fbKey) = casinoAudio.croupier(SoundCatalog.voTowerHousePrize)
            conductor.say(lead: lead, synthesis: StudSpeechMap.text(for: .housePrize(amount: housePrize)),
                          fallback: fbKey.map(uiLocalized), priority: .high, reason: "house-prize")
        }
        // The custode's end-of-game flourish (mp3 delivered) leads the win/lose line.
        let (endLead, _) = casinoAudio.croupier(SoundCatalog.voTowerGameEnd)
        conductor.say(lead: endLead, synthesis: StudSpeechMap.text(for: didWin ? .sessionWon : .sessionLost),
                      priority: .high, reason: "session-end")
    }

    public func returnToCasino() { onLeave(heroCashOut) }

    // MARK: - Helpers

    // MARK: - Diagnostics (D-107) — gated, no-op when recording is off

    private var diagChannel: [String: Any] {
        ["game": "stud",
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
