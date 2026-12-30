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
    /// The tutorial played at this table, or nil at a table played for chips (D-159). With one,
    /// the hands are the prepared ones, the opponents follow the script, and the consumer
    /// asks the tutorial before presenting anything — nothing else about the table changes.
    public let tutorial: TutorialDirector?
    private let preparedHands: PreparedStudTable?
    /// Bumped whenever what the tutorial shows on the buttons may have changed.
    @Published public private(set) var tutorialRevision = 0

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
    private var shown = ShownHands()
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
                tutorial: TutorialDirector? = nil,
                onDeclineTutorial: @escaping () -> Void = {},
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.returnLabel = returnLabel
        self.casinoAudio = casinoAudio
        self.onLeave = onLeave
        self.housePrize = rules.housePrize
        self.tutorial = tutorial
        let prepared = tutorial == nil ? nil : ClockTowerTutorialHands.stud
        self.preparedHands = prepared

        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        // In a tutorial the fiches are the table's own, and not the player's (D-142).
        let startingChips = prepared?.chips ?? rules.buyIn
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
        if let prepared {
            // The prepared table: scripted opponents, the script's stakes, no escalation (D-142).
            self.session = OwnedSlot(prepared.makeDriver(hero: human))
        } else {
            self.session = OwnedSlot(StudSessionDriver(capacity: bots.count + 1, seats: assignments,
                                                       ante: rules.ante, bringIn: rules.bringIn, bet: rules.bet,
                                                       seed: seed, escalation: rules.escalation))
        }

        var names = [0: uiLocalized("seat.name.you")]
        for (bot, key) in zip(bots, nameKeys) { names[bot.id] = uiLocalized(key) }
        self.names = names

        self.audioDirector = StudAudioDirector(audio: audio, heroSeatID: 0, fastMode: fastMode,
                                               seed: rootSeed, ambient: casinoAudio.ambient,
                                               chipSet: TableChipSet.forNewSession(seed: rootSeed))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)

        self.state = StudTableState(
            seats: ([0] + bots.map { $0.id }).map { StudSeatPresentation(id: $0, position: $0, chips: startingChips) },
            ante: prepared?.ante ?? rules.ante, bringIn: prepared?.bringIn ?? rules.bringIn,
            bet: prepared?.bet ?? rules.bet, heroSeatID: 0)

        if let tutorial {
            // In a tutorial a line takes its time even with nobody listening: the keeper's
            // words may be all there is, written in the subtitles (D-141).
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
            // Leaving is always allowed, at any step. The fiches were the table's: nothing is
            // cashed out, and the player's own chips are what they were (D-142).
            tutorial.accepted(.leave)
            tutorial.stop()
            Task { await human.abandon() }
            onLeave(0)
            return
        }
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
        async let teaching: Void = tutorial?.run() ?? ()
        _ = await (relaying, producing, consuming, narrating, teaching)
    }

    private func relay(_ stream: AsyncStream<StudSessionEvent>) async {
        for await event in stream { eventQueue.append(event.payload) }
        streamFinished = true
    }

    private func produce(_ driver: sending StudSessionDriver) async {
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

    /// The moment of the game an event is, for a tutorial that may be waiting for it.
    ///
    /// The Stud has no single event for "the street has been dealt", as the Texas has for its
    /// flop: a street opens silently and then gives one up card to every seat still in, each
    /// with a line of its own. A street HAS BEEN DEALT when the last of those cards has been
    /// said — the card of the last seat still in the hand — and, on the seventh street, when
    /// the player's own last card has: the only one the table says. The player's first three
    /// cards, said in one line with the up card, are "dealt".
    func tutorialMoment(_ payload: StudEventPayload) -> TutorialMoment {
        switch payload {
        case .handBegan: return .handStarted
        case let .streetBegan(street): return street == .third ? .other : .streetOpening
        case let .upCardDealt(seatID, _, street):
            if street == .third { return seatID == heroSeatID ? .dealt : .other }
            let lastStillIn = state.seats.filter { !$0.isFolded && !$0.isBusted }.map(\.id).max()
            return seatID == lastStillIn ? .street : .other
        case let .privateDownCards(seatID, cards):
            return seatID == heroSeatID && cards.count == 1 ? .street : .other
        case .playerActed: return .acted
        case .handShown, .potAwarded: return .showdown
        case .handEnded: return .handEnded
        default: return .other
        }
    }

    private func present(_ payload: StudEventPayload) async {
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
            fastForward = false      // a new hand: narrate it fully again (D-087)
            reply.handBegan()
            pendingHeroDownCards = nil
            conductor.handBegan()
            shown.clear()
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
            shown.show(seat: seatID, category: category, bestFive: bestFive)
            state = StudTableReducer.reduce(state, payload)
            speak(payload, "showdown")
            await pace(payload)

        case .potAwarded:
            state = StudTableReducer.reduce(state, payload)
            speakPot(payload)
            await pace(payload)

        case .handEnded:
            state = StudTableReducer.reduce(state, payload)
            if let tutorial {
                // The next hand is dealt when the keeper has finished with this one.
                await pace(payload)
                tutorial.presented(.handEnded)
                await tutorial.hold(until: .nextDeal, unless: { self.hasLeft })
                await gate.release()
            } else {
                await gate.release()
                await pace(payload)
            }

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
        announcements.pacedWhenSilent = mode.isEnabled || tutorial != nil
        // In a tutorial the table waits for the spoken channel always, VoiceOver or not: the
        // keeper speaks anyway, and a phrase never starts in the middle of the narration.
        if isListening || tutorial != nil { await awaitSpokenChannelQuiet() }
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
        let (lead, fbKey) = tableCroupier(plan.croupier)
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
        let level = plan.synthesis.map {
            StudSpeechMap.priority(for: $0, answeringThePlayer: answers, inATutorial: tutorial != nil)
        } ?? priority(of: plan)
        if plan.croupier != nil {
            let (lead, fbKey) = tableCroupier(plan.croupier)
            conductor.say(lead: lead, synthesis: synth,
                          fallback: fbKey.map(uiLocalized) ?? plan.croupierFallback.map(StudSpeechMap.text),
                          priority: level, reason: "action-allin")
        } else if let synth {
            conductor.say(lead: nil, synthesis: synth, priority: level, reason: "opp-action")
        }
    }

    private func priority(of plan: StudSpeechPlan) -> AnnouncementPriority {
        let taught = tutorial != nil
        if let s = plan.synthesis { return StudSpeechMap.priority(for: s, answeringThePlayer: false, inATutorial: taught) }
        if let f = plan.croupierFallback { return StudSpeechMap.priority(for: f, answeringThePlayer: false, inATutorial: taught) }
        return .medium
    }

    /// The keeper's table clip for a cue. In a tutorial it sounds only if the table's
    /// announcements have the voice of the tutorial's phrases: two voices in one hand would
    /// be worse than a silent one, and the script names every moment by itself (D-140).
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

    private func speakPot(_ payload: StudEventPayload) {
        guard case let .potAwarded(_, _, winners) = payload, !potAnnounced else { return }
        potAnnounced = true
        let plan = StudSpeechMap.plan(for: payload, heroSeatID: heroSeatID, names: names)
        let line = StudSpeechMap.potLine(winners: winners, shown: shown, heroSeatID: heroSeatID, names: names)
        let prio = line.map { StudSpeechMap.priority(for: $0, answeringThePlayer: false, inATutorial: tutorial != nil) } ?? .high
        let (lead, _) = tableCroupier(plan.croupier)
        conductor.say(lead: lead, synthesis: line.map(StudSpeechMap.text), priority: prio, reason: "pot")
    }

    // MARK: - The human's betting turn

    private func runHumanTurn(_ context: StudBotContext) async {
        // The player has left: never offer a turn again (D-086).
        if hasLeft { return }
        if let tutorial {
            await tutorial.hold(until: .turn, unless: { self.hasLeft })
            if hasLeft { return }
        }
        let info = StudTurnInfo(from: context)
        humanTurn = info
        state.activeSeatID = heroSeatID
        diag("ui.suspend", ["kind": "turn"])
        conductor.flushPending()
        // No tower "your turn" mp3 was delivered → the synthesis "A te la parola" speaks it
        // (kept as an ESSENTIAL turn signal for the blind player, D-080).
        let (lead, fbKey) = tableCroupier(SoundCatalog.voTowerYourTurn)
        // A clip that keeps quiet in a tutorial (D-140) leaves no lead: the turn is then said
        // by VoiceOver, with the words the table has for it — never left unsaid.
        let turnLine = uiLocalized("stud.announce.yourturn")
        conductor.say(lead: lead, synthesis: tutorial != nil && lead == nil ? turnLine : nil,
                      fallback: fbKey.map(uiLocalized) ?? turnLine,
                      priority: .high, reason: "your-turn")
        tutorial?.presented(.turn)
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
        guard tutorialAllows(.fold), acceptsInput() else { return }
        tutorial?.accepted(.fold)
        playUI(SoundCatalog.uiButtonTap)
        fastForward = true      // run straight to the showdown (D-087)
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
        raiseTurn = turn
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
    }

    public var raiseCanShove: Bool { raiseTurn?.canShove ?? false }
    public var raiseCapTo: Int { raiseTurn?.maxTo ?? 0 }

    public func raisePlus() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiRaisePlus)
        box.increase(); raiseBox = box
        announceRaiseValue(box)
        tutorial?.valueChanged(.amount(box.value))
    }

    public func raiseMinus() {
        guard var box = raiseBox else { return }
        playUI(SoundCatalog.uiRaiseMinus)
        box.decrease(); raiseBox = box
        announceRaiseValue(box)
        tutorial?.valueChanged(.amount(box.value))
    }

    public func raiseMax() {
        guard tutorialAllows(.raiseAllIn), var box = raiseBox else { return }
        playUI(SoundCatalog.uiAllInTrigger)
        box.toMax(); raiseBox = box
        announceRaiseValue(box)
        tutorial?.valueChanged(.amount(box.value))
    }

    private func announceRaiseValue(_ box: RaiseBoxState) {
        if box.isAtMax && !raiseCanShove {
            announcements.announceLiveValue(uiLocalized("omaha.raise.cap.a11y", box.value))
        } else {
            announcements.announceLiveValue(uiLocalized("omaha.raise.value.a11y", box.value))
        }
    }

    public func confirmRaise() {
        guard tutorialAllows(.raiseConfirm), let box = raiseBox, acceptsInput() else { return }
        tutorial?.accepted(.raiseConfirm)
        playUI(SoundCatalog.uiConfirm)
        act(box.isBet ? .bet(box.value) : .raise(box.value))
    }

    public func cancelRaise() {
        guard tutorialAllows(.raiseCancel) else { return }
        playUI(SoundCatalog.uiBoxClose); raiseBox = nil
    }

    // MARK: - The tutorial at this table (D-159)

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
    /// The words are the views' own (`StudTableView`), through the same read-outs.
    private func tutorialLabel(of identifier: String) -> String? {
        func board(_ id: Int) -> String? {
            guard let seat = state.seat(id) else { return nil }
            return StudBoardReadout.board(name: names[id] ?? "", upCards: seat.upCards,
                                          isFolded: seat.isFolded, isBusted: seat.isBusted)
        }
        let down = state.heroDown ?? []
        let up = down.isEmpty ? [] : (state.seat(heroSeatID)?.upCards ?? [])
        switch identifier {
        case "hero.stack": return uiLocalized("hero.stack.a11y", state.seat(heroSeatID)?.chips ?? 0)
        case "hero.cards":
            return down.isEmpty ? uiLocalized("stud.hero.nocards.a11y")
                                : uiLocalized("stud.hero.cards.a11y", CardText.spoken(down + up))
        case "hero.board":
            return up.isEmpty ? uiLocalized("stud.hero.board.none.a11y")
                              : uiLocalized("stud.hero.board.a11y", CardText.spoken(up))
        case "opponent.1.board": return board(1)
        case "opponent.2.board": return board(2)
        case "studtable.pot": return uiLocalized("pot.a11y", state.pot)
        default: return nil
        }
    }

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
