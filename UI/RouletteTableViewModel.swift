// RouletteTableViewModel.swift
// =====================================================================
// Owns a roulette session and turns its code-speed event stream into a
// human-paced, observable table (D-103).
//
// It holds the ONE `RouletteBetSlip` (the single source of truth, D-102) that
// both zones — the selection table and the register band — edit through the SAME
// methods here. There is no bet logic in the views: they call `place`, `increase`,
// `decrease`, `remove` on this model, which forwards to the slip. Two interfaces,
// one state.
//
// It reuses the proven cross-cutting machinery: `AnnouncementQueue` +
// `SpeechConductor` for the one spoken channel (D-032/D-085), the app's VoiceOver
// mode for adaptive pacing (D-034), and the focus-landing discipline (D-092): after
// confirm and after the outcome, focus is placed on a live element, never left on a
// control that has changed under it.
//
// THE SPIN WAIT (D-103/D-104): the real wheel mp3 now fills the interval — the wait
// is sized to `audio.duration(of: wheel) ?? spinFloor`, and the BALL cue starts so it
// SETTLES exactly when the wait ends, closing the spin right before the outcome line
// (order carries information, D-085 — nothing anticipates the number). The roulette
// croupier was REMOVED with its synthesis fallback (D-104, user decision: no croupier
// voices for now); if the voices are ever produced, the cue is re-added as data.

import Foundation
import GameEngine
import GameWorld
import Audio

@MainActor
public final class RouletteTableViewModel: ObservableObject {

    @Published public private(set) var state: RouletteTableState
    /// THE single source of truth for the bets being composed (D-102).
    @Published public private(set) var slip: RouletteBetSlip
    /// Bumped when the betting opens and when the wheel starts, so the felt re-claims
    /// focus (D-092) — and not at the result, which has the voice to itself (D-122).
    @Published public private(set) var focusToken = 0 {
        didSet { AnnouncementQueue.landingAsked() }
    }
    /// Bumped when a symbol of the register band ceases to exist under the player's finger,
    /// so the band's total takes the cursor that was on it (D-092). Only then (D-127).
    @Published public private(set) var symbolRemovedToken = 0 {
        didSet { AnnouncementQueue.landingAsked() }
    }
    @Published public private(set) var outcome: GameOutcome? {
        // The overlay lands VoiceOver on its message: the session's last line waits for it
        // to be read instead of being cut by it (D-122).
        didSet { if outcome != nil { AnnouncementQueue.landingAsked() } }
    }
    /// True only while the driver is actually waiting for this round's bets — so the
    /// spin can't be confirmed before the betting suspension exists (the initial phase
    /// is `.betting` for display, but no round is open until the driver asks).
    @Published public private(set) var awaitingBets = false
    /// The effective duration of the current spin wait — the wheel mp3's length (or
    /// the short floor), what the VISUAL wheel animates over (D-105). Published before
    /// `state.spinTarget` changes, so the view reads it when the spin starts.
    @Published public private(set) var spinDuration: Double = 0

    public let returnLabel: String
    public let minimumBet: Int
    public let maximumBet: Int

    /// The session driver, kept here from the initializer until `run()` takes it
    /// out and becomes its one owner (D-116, see `OwnedSlot`).
    private let session: OwnedSlot<RouletteSessionDriver>
    private let human = HumanRouletteActionProvider()
    private let announcements = AnnouncementQueue()
    private let fastMode: Bool
    /// The safety belt (D-106). Zero settle under `-uiTesting`, where input
    /// comes from a program rather than a finger.
    private var readiness: InputReadiness
    private let audio: AudioServicing
    private let conductor: SpeechConductor
    private let mode: AppVoiceOverMode
    private let casinoAudio: CasinoAudio
    private let onLeave: (Int) -> Void

    /// The room's occasional between-rounds presence (D-104): the delivered
    /// `fx_roulette_presence_*` one-shots, ambient by category (missing → silence).
    private var presence: TablePresence

    private var eventQueue: [RouletteEventPayload] = []
    /// How much of what just happened the player has NOT been shown yet (D-106).
    var undeliveredCount: Int { eventQueue.count }
    private var streamFinished = false
    private var betContinuation: CheckedContinuation<Void, Never>?
    private var hasLeft = false
    private var leaveRequested = false

    public init(seed: UInt64? = nil,
                fastMode: Bool = false,
                audio: AudioServicing = NullAudioService(),
                mode: AppVoiceOverMode,
                rules: RouletteTableRules = .riverwood,
                returnLabel: String,
                casinoAudio: CasinoAudio = .riverwood,
                onLeave: @escaping (Int) -> Void = { _ in }) {
        self.fastMode = fastMode
        self.readiness = InputReadiness(settle: fastMode ? 0 : InputReadiness.defaultSettle)
        self.audio = audio
        self.mode = mode
        self.casinoAudio = casinoAudio
        self.returnLabel = returnLabel
        self.onLeave = onLeave
        self.minimumBet = rules.minimumBet
        self.maximumBet = rules.maximumBet

        self.session = OwnedSlot(RouletteSessionDriver(chips: rules.buyIn, rules: rules,
                                                       provider: human, seed: seed))
        // Seeded in tests, fresh per session in production (D-047).
        self.presence = TablePresence(repertoire: TablePresence.roulette,
                                      seed: seed ?? UInt64.random(in: .min ... .max))
        self.conductor = SpeechConductor(audio: audio, queue: announcements)
        self.slip = RouletteBetSlip(minimumBet: rules.minimumBet, maximumBet: rules.maximumBet)
        self.state = RouletteTableState(chips: rules.buyIn,
                                        minimumBet: rules.minimumBet,
                                        maximumBet: rules.maximumBet)
    }

    // MARK: - Lifecycle

    public func run() async {
        guard let driver = session.take() else { return }   // a session runs once
        let stream = await driver.events(as: .spectator)
        let beds = casinoAudio.ambient(forGame: "roulette")
        audio.startAmbient(audio.isAvailable(beds.calm1) ? beds.calm1 : beds.calm1Fallback)
        // The three parts of a session, side by side. They used to be the children of
        // a task group; `async let` is the same structured concurrency — same tasks,
        // same order, same cancellation — and it lets the driver, taken out of its
        // slot just above, be HANDED to the producer: its one owner from here on (D-116).
        async let relaying: Void = relay(stream)
        async let producing: Void = produce(driver)
        async let consuming: Void = consume()
        _ = await (relaying, producing, consuming)
    }

    private func relay(_ stream: AsyncStream<RouletteSessionEvent>) async {
        for await event in stream { eventQueue.append(event.payload) }
        streamFinished = true
    }

    private func produce(_ driver: sending RouletteSessionDriver) async {
        while !Task.isCancelled && driver.canSpinAgain {
            if leaveRequested { break }
            guard let _ = try? await driver.playRound() else { break }
            if leaveRequested { break }
        }
        await driver.endSession()
    }

    private func consume() async {
        while !Task.isCancelled, !hasLeft {
            if !eventQueue.isEmpty {
                await present(eventQueue.removeFirst())
            } else if await human.pending != nil {
                // D-106: the queue's emptiness was sampled BEFORE the actor hop
                // above; the relay can have appended what just happened during it.
                guard await ConsumerHandoff.isCaughtUp({ self.eventQueue.isEmpty }) else { continue }
                await runBetting()
            } else if streamFinished {
                break
            } else {
                try? await Task.sleep(nanoseconds: 30_000_000)
            }
        }
    }

    // MARK: - Presenting

    private func present(_ payload: RouletteEventPayload) async {
        diag("ui.present", ["event": String(describing: payload).prefix(200).description])
        switch payload {
        case .sessionBegan:
            state = RouletteTableReducer.reduce(state, payload)

        case .roundBegan:
            // No croupier voice (D-104): the wheel itself, right after, is the audible
            // signal that the betting is closed.
            state = RouletteTableReducer.reduce(state, payload)
            await pace(payload)

        case .wheelSpun:
            // The real wheel mp3 governs the wait (the short floor stands in only if the
            // file is somehow absent). The BALL bounces and settles over the wheel's tail,
            // timed so it ends WITH the wait — the spin closes right before the outcome.
            // The VISUAL wheel animates over the same effective wait (D-105): the duration
            // is published BEFORE the reduce, so it is set when `spinTarget` appears.
            let spin = audio.duration(of: SoundCatalog.fxRouletteWheelSpin) ?? RoulettePacing.spinFloor
            spinDuration = fastMode ? 0.01 : spin
            state = RouletteTableReducer.reduce(state, payload)
            audio.play(SoundCatalog.fxRouletteWheelSpin, category: .table)
            if let ball = audio.duration(of: SoundCatalog.fxRouletteBall), ball < spin {
                await pause(spin - ball)
                audio.play(SoundCatalog.fxRouletteBall, category: .table)
                await pause(ball)
            } else {
                await pause(spin)
            }

        case let .roundResolved(resolution, _):
            state = RouletteTableReducer.reduce(state, payload)
            // The compact outcome (HIGH — it carries money, never dropped, D-085), with the
            // win/lose sting SEQUENCED AFTER it, so no sound anticipates the result (D-085).
            conductor.say(lead: nil,
                          synthesis: RouletteSpeechMap.outcomeLine(for: resolution),
                          trailing: sting(for: resolution),
                          priority: RouletteSpeechMap.outcomePriority,
                          reason: "roulette-outcome")
            // No landing here (D-122). The cursor came home to the felt when the wheel
            // started; asking for it NOW, as this did, moved it there at the very instant
            // of the result — and the reading of the felt cut the result every spin.
            await pace(payload)

        case .roundEnded:
            state = RouletteTableReducer.reduce(state, payload)
            // Between one spin and the next the room occasionally makes itself heard —
            // never during a decision, never over a result (D-090/D-104).
            if let cue = presence.next() { audio.play(cue, category: .botVoice) }
            await pace(payload)

        case .sessionEnded:
            state = RouletteTableReducer.reduce(state, payload)
            finishSession()
        }
    }

    private func sting(for r: RouletteRoundResolution) -> SoundID {
        // `fx_roulette_win` is bundled as a copy of `tbl_chips_stack` — the poker call's
        // chip sound, the user's pick for the win (D-104): chips gathered, not a jingle.
        r.net > 0 ? SoundCatalog.fxRouletteWin
                  : (r.net < 0 ? SoundCatalog.fxRouletteLose : SoundCatalog.fxHandNeutral)
    }

    // MARK: - The betting suspension

    private func runBetting() async {
        if hasLeft { return }
        diag("ui.suspend", ["kind": "betSlip"])
        // A fresh composition each round.
        slip.clear()
        state.phase = .betting
        awaitingBets = true
        focusToken += 1   // focus lands on the status/total element (D-092)
        await withCheckedContinuation { betContinuation = $0 }
        awaitingBets = false
    }

    // MARK: - Pacing

    /// Pace to the ear whenever anyone is listening (iOS VoiceOver or app mode), D-108.
    private var isListening: Bool { mode.isEnabled || announcements.isVoiceOverRunning }

    private func pace(_ payload: RouletteEventPayload) async {
        announcements.pacedWhenSilent = mode.isEnabled
        if isListening { await awaitSpokenChannelQuiet() }
        else { await pause(RoulettePacing.seconds(for: payload)) }
    }

    private func awaitSpokenChannelQuiet() async {
        _ = await SpokenChannelPacing.awaitQuiet(
            isQuiet: { self.conductor.isIdle && self.announcements.isQuiet },
            isCancelled: { Task.isCancelled },
            maxWait: SpokenChannelPacing.adaptiveMaxWait(channelRemaining: self.conductor.channelRemaining),
            label: "roulette")
    }

    private func pause(_ seconds: Double) async {
        let effective = fastMode ? 0.01 : seconds
        try? await Task.sleep(nanoseconds: UInt64(effective * 1_000_000_000))
    }

    // MARK: - Bet editing — the ONE set of methods both zones call (D-102)

    public func placeMinimum(_ bet: RouletteBet) {
        stake { $0.place(bet) }
    }

    /// The sighted tap: place the minimum if empty, otherwise stack another minimum —
    /// the natural "keep dropping chips" gesture. Both branches call the slip.
    public func tapCell(_ bet: RouletteBet) {
        stake { $0.increase(bet) }
    }

    /// Puts chips on the felt — unless the TOTAL would then pass what the player has: such a
    /// bet is not placed at all, and the cell answers on the spot, with the refusal cue and
    /// the reason (D-163). The felt used to take any total, and the bank dropped the smallest
    /// bets when the wheel started: the player found out only then, from what was missing.
    ///
    /// One gate for the three ways of adding chips and for both zones (D-102): the cap is on
    /// the total, so it cannot be different from the table and from the band.
    private func stake(_ edit: (inout RouletteBetSlip) -> Void) {
        var next = slip
        edit(&next)
        if let reason = stakeBlockedReason(for: next) {
            playUI(SoundCatalog.uiCancel)
            diag("ui.blocked", ["name": "bet", "reason": reason])
            announcements.announceLiveValue(reason)
            return
        }
        slip = next
        playUI(SoundCatalog.fxRouletteChipPlace)
    }

    /// Why the felt cannot become this slip, or nil if it can: it would stake more than the
    /// player's chips. Taking chips OFF is never blocked. A fact, never advice (D-073).
    func stakeBlockedReason(for next: RouletteBetSlip) -> String? {
        guard next.totalStaked > slip.totalStaked, next.totalStaked > state.chips else { return nil }
        return uiLocalized("roulette.bet.blocked.chips")
    }

    /// A swipe-up on a cell/symbol. The new amount is read by VoiceOver from the
    /// element's accessibilityValue (the standard adjustable behaviour) — the state is
    /// legible right where the swipe happens, exactly as the sighted player sees the
    /// fiches grow on the felt.
    public func increase(_ bet: RouletteBet) {
        stake { $0.increase(bet) }
    }

    /// A swipe-down: remove a minimum, and REMOVE the bet outright once it reaches zero
    /// (the symbol's way of being cancelled, D-102).
    public func decrease(_ bet: RouletteBet) {
        let removing = slip.amount(on: bet) <= slip.minimumBet
        slip.decrease(bet)
        playUI(removing ? SoundCatalog.fxRouletteChipRemove : SoundCatalog.fxRouletteChipPlace)
    }

    /// The same swipe-down, made on the band's SYMBOL. At zero the symbol is gone, with the
    /// cursor on it: the total takes it (D-092). On the felt's CELL nothing of the kind
    /// happens — the cell stays where it is, and so does the player (D-127).
    public func decreaseFromTheBand(_ bet: RouletteBet) {
        decrease(bet)
        if !slip.contains(bet) { symbolRemovedToken += 1 }
    }

    public func remove(_ bet: RouletteBet) {
        slip.remove(bet)
        playUI(SoundCatalog.fxRouletteChipRemove)
    }

    // MARK: - Confirm / leave

    public var canConfirm: Bool { awaitingBets && slip.totalStaked > 0 }

    /// How long after the press the felt asks for the cursor.
    ///
    /// VoiceOver IGNORES such a request for about a second after the player has landed on an
    /// element, when that element is still there: measured, lost at 0.3, 0.6 and 0.85 s and
    /// heard from 1.1 s on. A practised player double-taps well within that second. (A box's
    /// buttons vanish with it, and there the request is heard at once, at 0.3 s too.) This
    /// is counted from the press, which comes after the landing, so it is always past; and
    /// the wheel turns for over five seconds, so the felt is read long before the result.
    /// Internal so tests can shrink it.
    var homecomingDelay: TimeInterval = 1.5

    /// The button just pressed has gone dead: the cursor comes home to the felt while the
    /// wheel turns, when nothing else is being said (D-092, D-122) — unless the player has
    /// moved it meanwhile: then it is where they want it.
    private func bringTheCursorHome() {
        let before = AnnouncementQueue.cursorArrivals
        Task {
            if !fastMode { try? await Task.sleep(nanoseconds: UInt64(homecomingDelay * 1_000_000_000)) }
            guard state.phase == .spinning, AnnouncementQueue.cursorArrivals == before else { return }
            focusToken += 1
        }
    }

    public func confirm() {
        guard canConfirm, let continuation = betContinuation else { return }
        // Confirming commits the whole slip — money on the felt (D-106).
        guard undeliveredCount == 0, readiness.isSettled else {
            diag("ui.action", ["name": "confirm", "accepted": false])
            playUI(SoundCatalog.uiCancel)
            SpokenLog.log("spin REFUSED (undelivered=\(undeliveredCount) settled=\(readiness.isSettled))")
            return
        }
        diag("ui.action", ["name": "confirm", "accepted": true])
        readiness.accept()
        betContinuation = nil
        let bets = slip.bets
        state.phase = .spinning
        bringTheCursorHome()
        playUI(SoundCatalog.uiConfirm)
        Task {
            await human.submit(bets)
            continuation.resume()
        }
    }

    /// Leaving early: roulette is like blackjack — the player is alone against chance, so
    /// walking away simply cashes out the chips in hand (D-090). Any bets on the felt are
    /// forfeit, and that needs no special case: the chips were already deducted at
    /// confirm, so cashing out what is left IS the forfeit.
    public func requestLeave() {
        guard !hasLeft else { return }
        hasLeft = true
        leaveRequested = true
        let remaining = state.chips
        // Resume any suspended betting so the consume loop can wind up.
        if let continuation = betContinuation { betContinuation = nil; continuation.resume() }
        Task { await human.abandon() }
        onLeave(remaining)
    }

    public func returnToCasino() { onLeave(state.chips) }

    private func finishSession() {
        if leaveRequested { return }
        // A roulette session ends one way: the player can no longer cover the minimum.
        outcome = .lost
        conductor.say(lead: nil,
                      synthesis: uiLocalized("roulette.session.broke"),
                      priority: .high, reason: "session-end")
    }

    private func playUI(_ id: SoundID) { audio.play(id, category: .ui) }

    // MARK: - Diagnostics (D-107) — gated, no-op when recording is off

    private var diagChannel: [String: Any] {
        ["game": "roulette",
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
}
