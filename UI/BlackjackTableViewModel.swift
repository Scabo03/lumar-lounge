// BlackjackTableViewModel.swift
// =====================================================================
// Drains the blackjack event stream at a human rhythm, drives the two human
// suspensions (the wager, then the moves), and owns the spoken channel for
// the table.
//
// Same skeleton as the poker tables — relay / produce / consume, HandGate,
// AnnouncementQueue + SpeechConductor, adaptive pacing when the app's
// VoiceOver mode is on — because the producer must stay ignorant of the human
// rhythm (D-018) and all the cross-cutting work on channel budget and
// synchronisation (D-085) must be respected, not re-invented.

import Foundation
import GameEngine
import GameWorld
import Audio

@MainActor
public final class BlackjackTableViewModel: ObservableObject {

    @Published public private(set) var state: BlackjackTableState
    @Published public private(set) var turn: BlackjackTurnContext?
    @Published public private(set) var betBox: BlackjackBetBox?
    @Published public private(set) var outcome: GameOutcome? {
        // The overlay lands VoiceOver on its message: the session's last line waits for it
        // to be read instead of being cut by it (D-122).
        didSet { if outcome != nil { AnnouncementQueue.landingAsked() } }
    }
    /// Bumped as each round's hand is dealt, so VoiceOver focus lands on the hand's
    /// TOTAL element after the wager box is confirmed and vanishes (D-109). The hero
    /// zone of a poker table is always present, so a `focusReturnToken` on box-close
    /// suffices there; at blackjack the hand does not exist yet when the box closes, so
    /// the landing is tied to the DEAL — the moment the total exists — instead.
    @Published public private(set) var dealFocusToken = 0 {
        // The landing on the total is declared to the spoken channel as it is caused: the
        // dealer's line waits for the one that really arrives, however late (D-122).
        didSet { AnnouncementQueue.landingAsked() }
    }

    public let returnLabel: String
    public let minimumBet: Int
    public let maximumBet: Int

    /// The session driver, kept here from the initializer until `run()` takes it
    /// out and becomes its one owner (D-116, see `OwnedSlot`).
    private let session: OwnedSlot<BlackjackSessionDriver>
    private let human = HumanBlackjackActionProvider()
    // Internal (not private) so a measurement can observe the spoken channel — the
    // one thing that cannot be checked any other way (D-098).
    let announcements = AnnouncementQueue()
    private let gate = HandGate()
    private let fastMode: Bool
    private let audio: AudioServicing
    private let audioDirector: BlackjackAudioDirector
    let conductor: SpeechConductor

    /// Estimated seconds of speech the whole spoken channel still owes, right now.
    /// A measurement samples this at the instant the wager box opens: if it is not
    /// ~zero, the box is interrupting the round's own explanation (D-098).
    var spokenChannelRemaining: TimeInterval {
        conductor.channelRemaining + announcements.estimatedRemaining
    }
    private let mode: AppVoiceOverMode
    private let casinoAudio: CasinoAudio
    private let onLeave: (Int) -> Void
    /// The tutorial played at this table, or nil at a table played for chips (D-150): a
    /// prepared shoe, and a consumer that asks before presenting.
    public let tutorial: TutorialDirector?
    private let preparedShoe: PreparedBlackjackShoe?
    /// Bumped whenever what the tutorial shows on the buttons may have changed.
    @Published public private(set) var tutorialRevision = 0

    private var eventQueue: [BlackjackEventPayload] = []
    /// How much of what just happened the player has NOT been shown yet. This is
    /// what distinguishes "the interface is showing the current hand" from "the
    /// buttons are live for a hand the player has not been shown" (D-106) — the
    /// reproduction samples it, and the safety belt refuses input while it is > 0.
    var undeliveredCount: Int { eventQueue.count }
    private var streamFinished = false
    private var turnContinuation: CheckedContinuation<Void, Never>?
    private var betContinuation: CheckedContinuation<Void, Never>?
    private var leaveRequested = false
    private var hasLeft = false
    private var lastBet: Int?
    /// The safety belt (D-106). Zero settle under `-uiTesting`, where input comes
    /// from a program rather than a finger.
    private var readiness: InputReadiness
    /// Whether the dealer's total has been said this round, so the combined
    /// end-of-hand line names it once even across a split (D-098).
    private var dealerClauseSaid = false
    /// A split settles hand-by-hand at code speed. Speaking each result as its own
    /// announcement floods VoiceOver, which then drops every line after the first —
    /// on device, the whole "Mano 2 … Mano 3 … In tutto …" was lost (D-108). So for a
    /// multi-hand round the per-hand results are BUFFERED here and spoken as ONE
    /// combined line at round end — the D-098 atomic-line principle, extended to splits.
    private var settlementLines: [String] = []
    private var settlementDealerClause: String?

    public init(seed: UInt64? = nil,
                fastMode: Bool = false,
                audio: AudioServicing = NullAudioService(),
                mode: AppVoiceOverMode,
                rules: BlackjackTableRules = .riverwood,
                returnLabel: String,
                casinoAudio: CasinoAudio = .riverwood,
                tutorial: TutorialDirector? = nil,
                onDeclineTutorial: @escaping () -> Void = {},
                onLeave: @escaping (Int) -> Void = { _ in }) {
        // D-047: a fixed seed in tests, a genuinely random one in production.
        let rootSeed = seed ?? UInt64.random(in: .min ... .max)
        self.tutorial = tutorial
        let prepared = tutorial == nil ? nil : RiverwoodTutorialHands.blackjack
        self.preparedShoe = prepared

        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.casinoAudio = casinoAudio
        self.returnLabel = returnLabel
        self.onLeave = onLeave
        self.minimumBet = rules.minimumBet
        self.maximumBet = rules.maximumBet

        if let prepared {
            // The prepared shoe, and the table's own fiches: not the player's (D-142).
            self.session = OwnedSlot(prepared.makeDriver(rules: rules, provider: human))
        } else {
            self.session = OwnedSlot(BlackjackSessionDriver(chips: rules.buyIn,
                                                            rules: rules,
                                                            provider: human,
                                                            seed: seed))
        }
        self.audioDirector = BlackjackAudioDirector(audio: audio,
                                                    fastMode: fastMode,
                                                    seed: rootSeed,
                                                    ambient: casinoAudio.ambient(forGame: "blackjack"),
                                                    chipSet: TableChipSet.forNewSession(seed: rootSeed))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)

        // Seeded synchronously so the first frame is never empty.
        self.state = BlackjackTableState(chips: prepared?.chips ?? rules.buyIn,
                                         minimumBet: rules.minimumBet,
                                         maximumBet: rules.maximumBet)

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

    // MARK: - Lifecycle

    public func run() async {
        guard let driver = session.take() else { return }   // a session runs once
        let display = await driver.events(as: .spectator)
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

    private func relay(_ stream: AsyncStream<BlackjackSessionEvent>) async {
        for await event in stream {
            eventQueue.append(event.payload)
        }
        streamFinished = true
    }

    private func produce(_ driver: sending BlackjackSessionDriver) async {
        if let preparedShoe {
            // The tutorial's rounds, as many as the shoe was prepared for (D-142). After the
            // last one no wager is asked: the table stays until the player stands up.
            for _ in preparedShoe.rounds.indices {
                await gate.acquire()
                if Task.isCancelled || leaveRequested { break }
                guard let _ = try? await driver.playRound() else { break }
                if leaveRequested { break }
            }
            while !Task.isCancelled, !leaveRequested {
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            await driver.endSession()
            return
        }
        while !Task.isCancelled && driver.canDealNextRound {
            await gate.acquire()
            if Task.isCancelled || leaveRequested { break }
            guard let _ = try? await driver.playRound() else { break }
            if leaveRequested { break }
        }
        await driver.endSession()
    }

    private func consume() async {
        while !Task.isCancelled, !hasLeft {
            if !eventQueue.isEmpty {
                await present(eventQueue.removeFirst())
            } else if let context = await human.pendingTurn {
                // D-106: the emptiness of the queue was sampled BEFORE the actor
                // hop above, and the relay can have appended what just happened
                // during it. Offering the turn on that stale reading is how the
                // buttons went live over a hand the player had not been shown.
                guard await ConsumerHandoff.isCaughtUp({ self.eventQueue.isEmpty }) else { continue }
                await runTurn(context)
            } else if let context = await human.pendingBet {
                guard await ConsumerHandoff.isCaughtUp({ self.eventQueue.isEmpty }) else { continue }
                await runBet(context)
            } else if streamFinished {
                break
            } else {
                try? await Task.sleep(nanoseconds: 30_000_000)
            }
        }
    }

    // MARK: - Presenting

    /// The moment of the game an event is, for a tutorial that may be waiting for it.
    static func tutorialMoment(_ payload: BlackjackEventPayload) -> TutorialMoment {
        switch payload {
        case .roundBegan: return .handStarted
        case .dealt: return .dealt
        case .playerActed: return .acted
        case .dealerPlayed, .handSettled: return .showdown
        case .roundEnded: return .handEnded
        default: return .other
        }
    }

    private func present(_ payload: BlackjackEventPayload) async {
        // In a tutorial nothing is presented in the middle of a step: the consumer asks first (D-140).
        let moment = Self.tutorialMoment(payload)
        if let tutorial {
            await tutorial.hold(until: moment, unless: { self.hasLeft })
            if hasLeft { return }
        }
        defer { tutorial?.presented(moment) }
        diag("ui.present", ["event": String(describing: payload).prefix(200).description])
        switch payload {
        case .roundBegan:
            conductor.handBegan()
            dealerClauseSaid = false
            settlementLines.removeAll(); settlementDealerClause = nil
            // A new round is a new decision sequence: there is no previous action
            // for the next press to be a bounce of (D-106).
            readiness.reset()
            state = BlackjackTableReducer.reduce(state, payload)
            await pace(payload)

        case let .dealt(_, _, _, dealerUpCard, _):
            // TWO BEATS, not one (D-096/D-097). Everything used to land at once:
            // the hand appeared, VoiceOver focus landed on it and began reading
            // total and cards, and the deal announcement fired on top — so the
            // two talked over each other and the player had to swipe back to the
            // hand to hear the amount. Now the hand arrives ALONE and is read in
            // full; the dealer's card is turned only once that read is expected
            // to have finished (estimated from the hand line, D-097), into a
            // channel nobody else is using.
            state = BlackjackTableReducer.reduce(state, payload)
            state.dealerCards = []
            // D-109: the hand's total now exists — re-land VoiceOver focus on it, so the
            // player is never left stranded on the confirm button that just vanished. This
            // does not truncate: the channel is already quiet here (the round-begin event
            // is silent and the previous round drained under the D-108 pacing), and the
            // hand read happens in the quiet window BEFORE the dealer card is announced.
            dealFocusToken += 1
            if isListening, let hand = state.hands.first {
                // The focus-landing read is the TOTAL only (D-098) — short — so the
                // wait is short and the dealer follows promptly, without ever
                // cutting the read off partway through the cards.
                let read = BlackjackReadout.total(hand, index: 0, handCount: state.hands.count)
                await pause(BlackjackPacing.dealerRevealDelay(afterReading: read))
            }
            guard !hasLeft else { return }
            state.dealerCards = [dealerUpCard]
            speak(payload)
            await pace(payload)

        case let .handSettled(index, handCount, settledOutcome, _, bet, net):
            state = BlackjackTableReducer.reduce(state, payload)
            // ONE atomic end-of-hand line: WHY (the dealer) and WHAT (your
            // result), built together so nothing can split them and the whole
            // rapid account is heard as a unit (D-098). The dealer clause is said
            // once per round; a split's later hands add only their result.
            let cause = dealerClauseSaid ? nil : BlackjackSpeechMap.dealerClauseText(
                revealed: !state.holeCardHidden,
                total: state.dealerTotal,
                isSoft: BlackjackValue.total(state.dealerCards).isSoft,
                busted: state.dealerBusted,
                natural: state.dealerHasNatural)
            dealerClauseSaid = true
            let result = BlackjackSpeechMap.text(for: .settled(
                index: index, handCount: handCount, outcome: settledOutcome,
                amount: BlackjackSpeechMap.settlementAmount(settledOutcome, bet: bet, net: net)))
            if handCount > 1 {
                // Split: BUFFER, do not speak (D-108) — the combined line comes at round end.
                if let cause { settlementDealerClause = cause }
                settlementLines.append(result)
            } else {
                let line = [cause, result].compactMap { $0 }.joined(separator: " ")
                // The sting that reveals the result is SEQUENCED behind the line that
                // explains it, never in parallel, so it cannot spoil the outcome (D-085).
                conductor.say(lead: nil, synthesis: line,
                              trailing: sting(for: settledOutcome),
                              priority: .high, reason: "bj-settle")
            }
            await pace(payload)

        case let .roundEnded(_, net, _, handCount):
            state = BlackjackTableReducer.reduce(state, payload)
            if handCount > 1 {
                // The whole multi-hand result as ONE announcement: dealer clause, each
                // hand, then the net — no burst for VoiceOver to drop (D-108). One net
                // sting trails the line that explains it (D-085).
                let total = BlackjackSpeechMap.text(for: .roundNet(net: net))
                let line = ([settlementDealerClause] + settlementLines + [total])
                    .compactMap { $0 }.joined(separator: " ")
                let netSting = net > 0 ? SoundCatalog.fxWinHand
                             : (net < 0 ? SoundCatalog.fxLoseHand : SoundCatalog.fxHandNeutral)
                conductor.say(lead: nil, synthesis: line, trailing: netSting,
                              priority: .high, reason: "bj-round")
                settlementLines.removeAll(); settlementDealerClause = nil
            } else {
                speak(payload)   // single hand: silent (D-091)
            }
            if let tutorial {
                // The next round comes when the croupier has finished with this one.
                await pace(payload)
                tutorial.presented(.handEnded)
                await tutorial.hold(until: .nextDeal, unless: { self.hasLeft })
                await gate.release()
            } else {
                await gate.release()
                await pace(payload)
            }

        case .sessionEnded:
            state = BlackjackTableReducer.reduce(state, payload)
            finishSession()

        default:
            state = BlackjackTableReducer.reduce(state, payload)
            speak(payload)
            await pace(payload)
        }
    }

    private func sting(for outcome: BlackjackOutcome) -> SoundID {
        switch outcome {
        case .natural, .win:          return SoundCatalog.fxWinHand
        case .push:                   return SoundCatalog.fxHandNeutral
        case .lose, .bust, .surrender: return SoundCatalog.fxLoseHand
        }
    }

    // MARK: - Speaking

    private func speak(_ payload: BlackjackEventPayload, trailing: SoundID? = nil) {
        let plan = BlackjackSpeechMap.plan(for: payload)
        guard plan.croupier != nil || plan.synthesis != nil || plan.croupierFallback != nil
                || trailing != nil else { return }

        // The casino-palette resolution idiom (D-067): the croupier and its
        // register fallback both come from the place, not from the game.
        var (lead, fallbackKey) = casinoAudio.croupier(plan.croupier)
        // In a tutorial the table's own clip sounds only with the voice of the tutorial's
        // phrases (D-140); a cue with no file is VoiceOver's, and stays.
        if tutorial != nil, !casinoAudio.tableSpeaksInTutorials, let clip = lead, audio.isAvailable(clip) {
            lead = nil; fallbackKey = nil
        }
        let fallback = fallbackKey.map(uiLocalized) ?? plan.croupierFallback.map { BlackjackSpeechMap.text(for: $0) }

        conductor.say(lead: lead,
                      synthesis: plan.synthesis.map { BlackjackSpeechMap.text(for: $0) },
                      fallback: fallback,
                      trailing: trailing,
                      // At a tutorial's table every line is promised (D-140).
                      priority: plan.synthesis.map { tutorial != nil ? .high : BlackjackSpeechMap.priority(for: $0) } ?? .medium,
                      reason: "blackjack")
    }

    // MARK: - Pacing

    private func pace(_ payload: BlackjackEventPayload) async {
        announcements.pacedWhenSilent = mode.isEnabled || tutorial != nil
        // Wait for the channel whenever anyone is listening (iOS VoiceOver too), not only
        // the app toggle (D-108) — so the round is never rushed past its own narration. In a
        // tutorial always: the croupier speaks anyway.
        if isListening || tutorial != nil {
            await awaitSpokenChannelQuiet()
        } else {
            await pause(BlackjackPacing.seconds(for: payload))
        }
    }

    private func awaitSpokenChannelQuiet() async {
        _ = await SpokenChannelPacing.awaitQuiet(
            isQuiet: { self.conductor.isIdle && self.announcements.isQuiet },
            isCancelled: { Task.isCancelled },
            maxWait: SpokenChannelPacing.adaptiveMaxWait(channelRemaining: self.conductor.channelRemaining),
            label: "blackjack")
    }

    /// Whether anyone is actually hearing the spoken channel — iOS VoiceOver is
    /// running, or the app's own VoiceOver mode is on. The accessibility beats
    /// (D-097) apply only then: a fully sighted player sees the hand and the
    /// dealer at once and must not be made to sit through pauses meant for the ear.
    private var isListening: Bool {
        forceListeningForTests || mode.isEnabled || announcements.isVoiceOverRunning
    }

    /// A measurement can force the listening path on, since no VoiceOver runs under
    /// test and the end-of-round waiting must still be exercised (D-098).
    var forceListeningForTests = false

    /// Test seam (D-106): drives the safety belt from a controlled clock, so the
    /// difference between a finger bounce and a real second decision can be tested
    /// exactly rather than by sleeping and hoping.
    func setInputReadinessForTests(_ readiness: InputReadiness) { self.readiness = readiness }

    private func pause(_ seconds: Double) async {
        let effective = fastMode ? 0.01 : seconds
        try? await Task.sleep(nanoseconds: UInt64(effective * 1_000_000_000))
    }

    // MARK: - The two human suspensions

    private func runBet(_ context: BlackjackBetContext) async {
        if hasLeft { return }
        // Snapshot the channel as the round asks for the next wager: how much the
        // spoken channel still OWES here is the direct measure of whether the box is
        // about to open over the round's own explanation (D-098/D-107).
        diag("ui.suspend", ["kind": "bet.enter"])
        // THE ROUND MUST BE ALLOWED TO FINISH BEING EXPLAINED (D-096/D-097).
        // The wager box lands VoiceOver focus, and focus landing posts a
        // notification that INTERRUPTS whatever is being spoken. Every round
        // ended the same way: the dealer's total and the settlement line were
        // cut off by the next box, leaving the player with a win/lose sting and
        // no account of what had happened. So, only while someone is listening:
        // a floor beat first, so a just-enqueued settlement is actually in
        // flight and being heard, THEN wait for the whole channel to fall quiet
        // so the box never opens over it. Both cost a sighted player nothing.
        if isListening {
            await pause(BlackjackPacing.betBoxLeadIn)
            await awaitSpokenChannelQuiet()
        }
        if hasLeft { return }
        if let tutorial {
            // The box opens when the croupier has finished with what came before.
            await tutorial.hold(until: .boxOpened, unless: { self.hasLeft })
            if hasLeft { return }
        }
        // The instant the box actually opens: if the channel is not ~quiet here, the
        // box is interrupting a line the player has not finished hearing (D-098).
        diag("ui.suspend", ["kind": "bet.open", "listening": isListening])
        betBox = BlackjackBetBox(minimum: context.minimumBet,
                                 maximum: min(context.maximumBet, context.chips),
                                 opening: context.lastBet)
        if let tutorial, let box = betBox {
            // The box lands VoiceOver on its amount: declared now, so the phrase that explains
            // the box waits for that reading (D-122, D-128).
            AnnouncementQueue.landingAsked()
            tutorial.valueChanged(.amount(box.value))
            tutorial.presented(.boxOpened)
        }
        await withCheckedContinuation { betContinuation = $0 }
        betBox = nil
    }

    private func runTurn(_ context: BlackjackTurnContext) async {
        if hasLeft { return }
        if let tutorial {
            await tutorial.hold(until: .turn, unless: { self.hasLeft })
            if hasLeft { return }
        }
        turn = context
        state.activeHandIndex = context.handIndex
        diag("ui.suspend", ["kind": "turn", "handIndex": context.handIndex])
        // A time-critical prompt must not queue behind stale narration.
        conductor.flushPending()
        tutorial?.presented(.turn)
        await withCheckedContinuation { turnContinuation = $0 }
        turn = nil
    }

    // MARK: - Intents

    public func betPlus() {
        guard tutorialAllows(.betPlus), var box = betBox else { return }
        box.increase()
        betBox = box
        playUI(SoundCatalog.uiRaisePlus)
        announceBetValue(box)
        tutorial?.valueChanged(.amount(box.value))
    }

    public func betMinus() {
        guard tutorialAllows(.betMinus), var box = betBox else { return }
        box.decrease()
        betBox = box
        playUI(SoundCatalog.uiRaiseMinus)
        announceBetValue(box)
        tutorial?.valueChanged(.amount(box.value))
    }

    public func betMax() {
        guard tutorialAllows(.betMax), var box = betBox else { return }
        box.toMax()
        betBox = box
        playUI(SoundCatalog.uiAllInTrigger)
        announceBetValue(box)
        tutorial?.valueChanged(.amount(box.value))
    }

    public func confirmBet() {
        guard tutorialAllows(.betConfirm), let box = betBox, let continuation = betContinuation else { return }
        // The same belt on the other committing input (D-106): a wager is money.
        guard undeliveredCount == 0, readiness.isSettled else {
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("wager REFUSED (undelivered=\(undeliveredCount) settled=\(readiness.isSettled))")
            diag("ui.action", ["name": "confirmBet", "accepted": false,
                               "settled": readiness.isSettled])
            return
        }
        diag("ui.action", ["name": "confirmBet", "accepted": true, "value": box.value])
        tutorial?.accepted(.betConfirm)
        readiness.accept()
        betContinuation = nil
        betBox = nil
        tutorial?.valueChanged(nil)
        tutorial?.presented(.boxClosed)
        lastBet = box.value
        playUI(SoundCatalog.uiConfirm)
        Task {
            await human.submitBet(box.value)
            continuation.resume()
        }
    }

    public func hit()       { act(.hit) }
    public func stand()     { act(.stand) }
    public func double()    { act(.double) }
    public func split()     { act(.split) }
    public func surrender() { act(.surrender) }

    /// THE SAFETY BELT, correspondence half (D-106): the player may only act on a
    /// hand they are actually being SHOWN. Nothing narrated may still be
    /// undelivered, and the cards on the table must be the cards the decision is
    /// about — so a press can never draw a card against a hand the player has not
    /// seen. This is what the buttons gate on: it is derived entirely from
    /// published state, so the view re-renders with it.
    ///
    /// The temporal half deliberately does NOT live here. It is a clock, and a
    /// clock in a rendering gate would leave the buttons dead with nothing to
    /// wake the view; it is enforced in `act`, where refusing costs nothing.
    public var decisionIsShown: Bool {
        guard let turn, turnContinuation != nil else { return false }
        guard undeliveredCount == 0 else { return false }
        guard state.hands.indices.contains(turn.handIndex) else { return false }
        return state.hands[turn.handIndex].cards == turn.cards
    }

    /// The tutorial's name for a move.
    private static func control(for action: BlackjackAction) -> TutorialControl {
        switch action {
        case .hit: return .hit
        case .stand: return .stand
        case .double: return .double
        case .split: return .split
        case .surrender: return .surrender
        }
    }

    /// Whether the game may act on a press, in a tutorial (D-150). A dimmed control does not
    /// act: it says why. A choice is the tutorial's own press, and the game never sees it.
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

    /// What the element with this identifier reads right now (see the Texas table's).
    private func tutorialLabel(of identifier: String) -> String? {
        switch identifier {
        case "blackjack.dealer":
            return BlackjackReadout.dealer(cards: state.dealerCards, holeCardHidden: state.holeCardHidden,
                                           hasNatural: state.dealerHasNatural, didBust: state.dealerBusted)
        case "blackjack.stakes":
            return BlackjackReadout.stakes(chips: state.chips, atStake: state.totalAtStake)
        default:
            return nil
        }
    }

    private func act(_ action: BlackjackAction) {
        guard tutorialAllows(Self.control(for: action)) else { return }
        // Nothing on offer at all: silent, as before — this is an ordinary stray tap.
        guard turn != nil, turnContinuation != nil else { return }
        // Something IS on offer but is not safe to act on. Refuse, and say so with
        // the project's established rejection cue rather than silently: a press
        // that does nothing and sounds like nothing reads as a broken app, and a
        // blind player has no other way to tell the two apart.
        guard decisionIsShown, readiness.isSettled else {
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("input REFUSED (shown=\(decisionIsShown) settled=\(readiness.isSettled)) \(action)")
            diag("ui.action", ["name": "\(action)", "accepted": false,
                               "shown": decisionIsShown, "settled": readiness.isSettled])
            return
        }
        guard let continuation = turnContinuation else { return }
        diag("ui.action", ["name": "\(action)", "accepted": true])
        tutorial?.accepted(Self.control(for: action))
        turnContinuation = nil
        turn = nil
        readiness.accept()
        playUI(SoundCatalog.uiButtonTap)
        Task {
            await human.submitAction(action)
            continuation.resume()
        }
    }

    private func announceBetValue(_ box: BlackjackBetBox) {
        // The one deliberate interruption (D-020): a burst of taps announces
        // only the last value instead of queueing up.
        announcements.announceLiveValue(uiLocalized("blackjack.bet.value.a11y", box.value))
    }

    private func playUI(_ id: SoundID) { audio.play(id, category: .ui) }

    // MARK: - Diagnostics (D-107) — gated, no-op when recording is off

    /// A snapshot of the spoken channel + consumer state, for the trace. Only built
    /// when recording is enabled, so it is free during normal play.
    private var diagChannel: [String: Any] {
        ["game": "blackjack",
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

    // MARK: - Leaving (D-086)

    /// Leaving is a DECISION, not a request: it takes effect at once, with the
    /// natural cost of abandoning. Any wager already on the felt is forfeited —
    /// and that needs no special case, because the wager has ALREADY left the
    /// player's fiches, so cashing out what is left IS the forfeit.
    public func requestLeave() {
        guard !hasLeft else { return }
        hasLeft = true
        leaveRequested = true
        if let tutorial {
            // Leaving is always allowed. The fiches were the table's: nothing is cashed out (D-142).
            tutorial.accepted(.leave)
            tutorial.stop()
            Task { await human.abandon() }
            onLeave(0)
            return
        }
        let remaining = state.chips
        Task { await human.abandon() }
        onLeave(remaining)
    }

    public func returnToCasino() {
        onLeave(state.chips)
    }

    private func finishSession() {
        if leaveRequested { return }
        // A blackjack session ends one way: the player can no longer cover the
        // table minimum. There is no table to beat and so no victory overlay
        // to earn — winning is simply walking away richer.
        outcome = .lost
        conductor.say(lead: nil,
                      synthesis: BlackjackSpeechMap.text(for: .sessionLost),
                      priority: .high,
                      reason: "session-end")
    }
}
