// SpeechConductor.swift
// =====================================================================
// The poker-aware narration director (D-029..D-032). It sequences each event's
// pre-recorded CROUPIER voice (an mp3) and feeds its VoiceOver SYNTHESIS to the
// shared `AnnouncementQueue`. It owns:
//  • once-per-hand de-dup of the showdown/pot/split croupier voices;
//  • the mp3 → synthesis FALLBACK when a file isn't bundled yet (D-030);
//  • flush of stale narration for the time-critical turn.
//
// The croupier and the synthesis are ONE spoken channel (D-032): while a croupier
// mp3 plays, the conductor HOLDS the announcement queue (`beginExternalSpeech`)
// and waits for any in-progress announcement first; then it resumes the queue.
// Synthesis is handed to the queue fire-and-forget, so a burst (opponent actions)
// lands there and the queue applies priority + dropping — the conductor never
// blocks on speech.

import Foundation
import Audio

@MainActor
public final class SpeechConductor {

    /// When a COLOUR sound gives up its turn (D-133). A colour is atmosphere: when its
    /// turn comes, after the line in progress has finished, it looks at what is waiting
    /// behind it and, if it would stand in front of something that matters, it is dropped.
    public enum Yield: String, Sendable {
        /// An ordinary item: it always plays.
        case never
        /// Plays unless a PROMISED (high) line is waiting — the colour of a bot's action.
        case toPromised
        /// Plays only on a channel with nothing else waiting — the reaction after the pot
        /// conclusion, the colour after a Machiavelli move.
        case toAnyLine
    }

    private struct Item {
        let lead: SoundID?
        let leadCategory: SoundCategory
        let synthesis: String?
        let fallback: String?
        /// A sound to play AFTER this item has spoken — for a cue whose ORDER carries
        /// information (the win/lose sting, D-085). Never before, never in parallel.
        let trailing: SoundID?
        let trailingCategory: SoundCategory
        let priority: AnnouncementPriority
        let reason: String
        let yield: Yield
        /// The item also waits for VoiceOver to finish the element the PLAYER has just landed
        /// on (D-140): a tutorial phrase. No other item asks, and none of them waits.
        var waitsForThePlayer = false
        /// Asked at the item's turn: true → whoever queued it no longer wants it said.
        var withdrawn: (() -> Bool)?
        /// Told the instant the item starts to sound, with the clip's length where there is one.
        var started: ((TimeInterval?) -> Void)?
        /// Told when it has been said — or when it turned out there was nothing to say.
        var finished: (() -> Void)?
    }

    private let audio: AudioServicing
    private let queue: AnnouncementQueue

    private var pending: [Item] = []
    private var isBusy = false
    private var busyEstimate: TimeInterval = 0
    private var oncePerHandPlayed: Set<String> = []

    /// THE CHANNEL BUDGET (D-085). Measured on device: the conductor used to be an
    /// UNBOUNDED FIFO in front of the queue, and because it hands items over ONE AT A
    /// TIME the queue's own Strategy C never engaged — through an 18.3 s showdown burst
    /// the queue's pending depth never exceeded 1. So all the backlog, and all the
    /// desync, accumulated HERE, invisible to the queue's priority/dropping.
    ///
    /// The BACKLOG of the whole spoken channel (this pending list + what waits in the
    /// queue) is now held under this many seconds of estimated speech; beyond it, low
    /// then medium are dropped exactly as in the queue. High is never dropped, so the
    /// player never loses their own cards, their turn, or their result.
    ///
    /// BACKLOG IS WHAT WAITS (D-117). The line being said — or, when nothing is, the one
    /// that goes next — is not backlog: it is neither counted against the budget nor
    /// ever dropped, however long it is. And ONE line waiting behind it is not a backlog
    /// either. Before, everything counted: the budget ran before the line just handed
    /// over could start, so a line whose own estimate exceeded these six seconds was
    /// dropped the instant it arrived, with nothing else to say — at the poker tables,
    /// who had won and with what. The queue has applied this rule to its own head since
    /// D-032; now the whole channel does.
    nonisolated public static let channelBudget: TimeInterval = 6.0

    /// Test seam: observes every item dropped to stay inside the channel budget.
    public var dropObserver: ((String, AnnouncementPriority) -> Void)?

    /// Test seam: observes every colour sound that gave up its turn (D-133), with what it
    /// would have stood in front of ("promised" or "line").
    public var yieldObserver: ((String, String) -> Void)?

    /// THE single declared list of croupier voices that represent a semantically
    /// UNIQUE moment of the hand, and so are spoken at most ONCE per hand even when
    /// the event that carries them is emitted several times (D-051, generalises the
    /// D-029/D-045 pot fix). To make a new voice once-per-hand, add it HERE — no
    /// per-event ad-hoc logic. On a repeat the croupier LEAD (its mp3, or the declared
    /// fallback) is suppressed; a per-call synthesis that legitimately differs each
    /// time (e.g. each player's hand read at showdown) still speaks.
    nonisolated public static let oncePerHandVoices: Set<SoundID> = [
        SoundCatalog.voShowdown,
        SoundCatalog.voPotAwarded,
        SoundCatalog.voSplitPot,
        SoundCatalog.voOpenersDisqualified,   // openers disqualification (D-051)
        SoundCatalog.voHighStakesDraw,        // decisive-hand cue (D-053)
        SoundCatalog.voSkyShowdown,           // Skypool Omaha showdown (D-066)
        SoundCatalog.voSkyPotAwarded,         // Skypool Omaha pot (D-066)
        SoundCatalog.voSkySplitPot,           // Skypool Omaha split pot (D-066)
        SoundCatalog.voTowerShowdown,         // ClockTower Stud showdown (D-077/D-080)
        SoundCatalog.voTowerPotAwarded,       // ClockTower Stud pot (D-077/D-080)
        SoundCatalog.voTowerSplitPot,         // ClockTower Stud split pot (D-080)
    ]
    nonisolated private static let oncePerHand: Set<String> = Set(oncePerHandVoices.map { $0.rawValue })

    public init(audio: AudioServicing, queue: AnnouncementQueue) {
        self.audio = audio
        self.queue = queue
    }

    /// Whether the conductor has nothing left to play or hand to the queue. Combined
    /// with `AnnouncementQueue.isQuiet` it tells the UI the spoken channel is idle,
    /// so the visual timeline can advance in step with the ear (D-034).
    public var isIdle: Bool { !isBusy && pending.isEmpty }

    /// Estimated seconds of speech the WHOLE spoken channel still owes: this
    /// conductor's queued items, whatever it is playing now, and the announcement
    /// queue behind it. The UI sizes its adaptive wait on this instead of a fixed cap,
    /// so legitimate long narration is waited out while a genuine hang trips fast (D-085).
    ///
    /// When anything at all is owed, the focus landing it will wait for is owed too (D-122):
    /// left out, the adaptive wait at a table's entry was a second too short, and the game
    /// moved on over its own first line.
    public var channelRemaining: TimeInterval {
        let lines = linesRemaining
        return lines > 0 ? lines + queue.voiceOwed : 0
    }

    /// The lines alone: what this conductor holds, and what the queue does.
    private var linesRemaining: TimeInterval {
        busyEstimate + pending.reduce(0) { $0 + estimate($1) } + queue.linesRemaining
    }

    /// The estimated speaking cost of an item: its mp3 (real bundled duration when we
    /// can read it) plus its synthesis line.
    private func estimate(_ item: Item) -> TimeInterval {
        var total: TimeInterval = 0
        if let lead = item.lead {
            if audio.isAvailable(lead) { total += audio.duration(of: lead) ?? 1.5 }
            else if let fallback = item.fallback, item.leadCategory.fallsBackToSynthesis {
                total += AnnouncementQueue.speakTime(fallback)
            }
        }
        if let synthesis = item.synthesis { total += AnnouncementQueue.speakTime(synthesis) }
        return total
    }

    /// Resets the per-hand de-dup at the start of each hand.
    public func handBegan() { oncePerHandPlayed.removeAll() }

    /// Test seam: observes every item a `flushPending` CONSIDERS, with its priority.
    /// A flush used to be a silent sweep — invisible to both drop observers — which
    /// is how it went unnoticed that it was discarding high-priority lines (D-106).
    public var flushObserver: ((String, AnnouncementPriority) -> Void)?

    /// Drops queued-but-not-started narration (conductor and queue) so a following
    /// time-critical cue plays promptly.
    ///
    /// D-106: HIGH-priority lines are KEPT. Strategy C's founding invariant is that
    /// high is never dropped — "the player never loses their own cards, their turn,
    /// or their result" (D-085) — but this flush swept the list unconditionally, so
    /// the very announcement of the card the player had just drawn could be destroyed
    /// by the prompt asking them what to do about it. The time-critical cue is itself
    /// high and lands behind them in FIFO order, which is the correct sequence anyway.
    public func flushPending() {
        // Reports EVERY item the flush considers, with its priority — so a
        // measurement can count exactly what the old unconditional sweep destroyed.
        for item in pending {
            flushObserver?(item.synthesis ?? item.fallback ?? item.reason, item.priority)
            Diagnostics.shared.record("c.flush",
                ["reason": item.reason, "prio": "\(item.priority)",
                 "text": item.synthesis ?? item.fallback ?? "", "kept": item.priority == .high])
        }
        pending.removeAll { $0.priority != .high }
        queue.flushPending()
    }

    /// Enqueues a spoken item: a LEAD sound (croupier/vob) then a SYNTHESIS line
    /// (either optional), with an optional mp3-missing fallback and a priority.
    ///
    /// The last four parameters are for a TUTORIAL PHRASE (D-140) and change nothing for any
    /// other item: `waitsForThePlayer` holds the item until VoiceOver has read the element
    /// the player moved to; `withdrawn` lets the caller take it back before its turn;
    /// `started` and `finished` report when it sounds.
    public func say(lead: SoundID?, leadCategory: SoundCategory = .croupier,
                    synthesis: String? = nil, fallback: String? = nil,
                    trailing: SoundID? = nil, trailingCategory: SoundCategory = .effect,
                    priority: AnnouncementPriority = .medium, reason: String = "",
                    yield: Yield = .never,
                    waitsForThePlayer: Bool = false,
                    withdrawn: (() -> Bool)? = nil,
                    started: ((TimeInterval?) -> Void)? = nil,
                    finished: (() -> Void)? = nil) {
        var lead = lead
        var dedupSuppressed = false
        if let c = lead, leadCategory == .croupier, Self.oncePerHand.contains(c.rawValue) {
            if oncePerHandPlayed.contains(c.rawValue) { lead = nil; dedupSuppressed = true }
            else { oncePerHandPlayed.insert(c.rawValue) }
        }
        guard lead != nil || synthesis != nil || fallback != nil || trailing != nil else { return }
        Diagnostics.shared.record("c.say",
            ["reason": reason, "prio": "\(priority)",
             "lead": lead?.rawValue ?? "", "leadCat": leadCategory.rawValue,
             "synthesis": synthesis ?? "", "fallback": fallback ?? "",
             "trailing": trailing?.rawValue ?? "", "dedupSuppressed": dedupSuppressed,
             "channelOwes": channelRemaining, "yield": yield.rawValue])
        pending.append(Item(lead: lead, leadCategory: leadCategory, synthesis: synthesis,
                            fallback: fallback, trailing: trailing, trailingCategory: trailingCategory,
                            priority: priority, reason: reason, yield: yield,
                            waitsForThePlayer: waitsForThePlayer, withdrawn: withdrawn,
                            started: started, finished: finished))
        enforceChannelBudget()
        pump()
    }

    /// The HEAD of the spoken channel: the line being said or, when nothing is, the one
    /// that goes next. Everything else is backlog (D-117).
    ///
    /// The order of the checks is the order in which the stages speak: the queue's own
    /// head, then the item this conductor has in hand, then — on a channel that owes
    /// nothing else — the first item waiting here, which is the one `pump()` is about
    /// to take.
    private var head: (estimate: TimeInterval, isFirstPending: Bool) {
        if let spokenNow = queue.headEstimate { return (spokenNow, false) }
        if isBusy { return (busyEstimate, false) }
        return (pending.first.map(estimate) ?? 0, !pending.isEmpty)
    }

    /// Seconds of estimated speech waiting BEHIND the channel's head. A focus landing the
    /// head is waiting for is no backlog: no line could be dropped to shorten it.
    var backlog: TimeInterval { max(0, linesRemaining - head.estimate) }

    /// How many lines wait behind the channel's head, across both stages. The item this
    /// conductor has in hand is one of them while the queue is still speaking.
    private var linesWaiting: Int {
        let inHand = isBusy && queue.headEstimate != nil ? 1 : 0
        return pending.count - (head.isFirstPending ? 1 : 0) + inHand + queue.waitingBehindHead
    }

    /// Holds the channel's backlog under `channelBudget` seconds of estimated speech,
    /// dropping the GLOBALLY lowest-priority waiting item first — across BOTH this
    /// conductor's pending AND the downstream announcement queue (D-108). The budget was
    /// always measured across both stages (D-085) but enforced only HERE, so a valuable
    /// item arriving at the conductor (the just-landed flop, MEDIUM) was dropped while
    /// lower-priority chatter (LOW) sat safely in the queue. Now the lower of the two
    /// stages' lowest droppable is dropped, so chatter always yields to the board.
    ///
    /// It sheds a BACKLOG, so it stops at the last waiting line: a single line is never
    /// dropped for being long (D-117) — the queue's own rule, `pending.count > 1`.
    private func enforceChannelBudget() {
        while backlog > Self.channelBudget, linesWaiting > 1 {
            let condIndex = lowestDroppableIndex()
            let condPrio = condIndex.map { pending[$0].priority }
            let queuePrio = queue.lowestPendingPriority()
            guard condPrio != nil || queuePrio != nil else { break }   // all high: nothing to drop

            // Drop wherever the globally lowest sits; on a tie prefer the downstream queue
            // (its items are older and closer to being spoken already).
            let dropFromQueue: Bool
            if let q = queuePrio, let c = condPrio { dropFromQueue = q <= c }
            else { dropFromQueue = queuePrio != nil }

            if dropFromQueue {
                queue.dropLowestPending()
            } else if let index = condIndex {
                let dropped = pending.remove(at: index)
                SpokenLog.log("CHANNEL DROP [\(dropped.priority)] \(dropped.reason) \(dropped.synthesis ?? "")")
                Diagnostics.shared.record("c.drop",
                    ["reason": dropped.reason, "prio": "\(dropped.priority)",
                     "text": dropped.synthesis ?? dropped.fallback ?? "",
                     "channelOwes": channelRemaining, "backlog": backlog, "budget": Self.channelBudget])
                dropObserver?(dropped.synthesis ?? dropped.fallback ?? dropped.reason, dropped.priority)
                // A trailing cue is INFORMATION-ORDERED, never dropped silently.
                if let trailing = dropped.trailing { audio.play(trailing, category: dropped.trailingCategory) }
            } else { break }
        }
    }

    /// The waiting item to drop first: lowest priority, oldest first; never a high one,
    /// and never the channel's head.
    ///
    /// NOTE how this differs from the queue's identical-looking rule (D-085): there,
    /// index 0 is always the item about to be SPOKEN, so it always skips the head. Here
    /// `pump()` has normally ALREADY removed the in-flight item from `pending`, and
    /// every element in this array is genuinely waiting. Copying the queue's
    /// `dropFirst()` across left almost nothing droppable (the list rarely holds more
    /// than one item) and the budget silently never bit — measured: the burst still
    /// took 18.26 s. So index 0 is skipped in ONE case only: when nothing is being said
    /// or held anywhere in the channel, and the item is therefore its head (D-117).
    private func lowestDroppableIndex() -> Int? {
        let droppable = pending.enumerated()
            .dropFirst(head.isFirstPending ? 1 : 0)
            .filter { $0.element.priority != .high }
        guard let lowest = droppable.map({ $0.element.priority }).min() else { return nil }
        return droppable.first { $0.element.priority == lowest }?.offset
    }

    /// Test hook: whether a once-per-hand voice would still be admitted now.
    public func admits(_ id: SoundID) -> Bool {
        !(Self.oncePerHand.contains(id.rawValue) && oncePerHandPlayed.contains(id.rawValue))
    }

    private func pump() {
        guard !isBusy, !pending.isEmpty else { return }
        isBusy = true
        let item = pending.removeFirst()
        busyEstimate = estimate(item)
        guard let lead = item.lead, audio.isAvailable(lead) else {
            // The ordinary road, untouched: an item that does not ask to wait for the player
            // is handed on exactly as it always was (D-116).
            guard item.waitsForThePlayer else {
                Task { await self.process(item) }
                return
            }
            let queue = queue
            Task { [weak self] in
                await Self.waitForThePlayer(of: queue, before: item) { self == nil }
                await self?.process(item)
            }
            return
        }
        let queue = queue
        Task { [weak self] in
            // Croupier/vob mp3: hold the announcement queue and let any in-progress
            // announcement finish, then play, then resume (D-032).
            await queue.beginExternalSpeech()
            // And let VoiceOver finish reading what the app has just put under its cursor
            // (D-128), as a line does (D-122). Where nothing is being read this costs not
            // even a turn of the runloop. Held WEAKLY: a player who stands up meanwhile
            // must not hear this table's croupier in the lobby.
            if queue.voiceOwed > 0 { await Self.waitForTheReading(of: queue, before: item) { self == nil } }
            // A tutorial phrase waits for the element the PLAYER landed on, too (D-140).
            if item.waitsForThePlayer { await Self.waitForThePlayer(of: queue, before: item) { self == nil } }
            // Taken back while it waited: the player has already done what it was about to ask.
            if let self, item.withdrawn?() == true {
                self.withdraw(item)
                return
            }
            // A colour gives up its turn rather than stand in front of what matters (D-133).
            // Judged NOW, when the line before it has finished: what waits now is what it
            // would delay.
            if let self, let waiting = self.mustYield(item) {
                self.yieldTurn(item, waiting: waiting)
                return
            }
            await self?.process(item)
        }
    }

    /// What a colour item would stand in front of, if it must give up its turn; nil → it plays.
    private func mustYield(_ item: Item) -> String? {
        switch item.yield {
        case .never:
            return nil
        case .toPromised:
            return pending.contains { $0.priority == .high } || queue.hasPromisedLineWaiting ? "promised" : nil
        case .toAnyLine:
            return !pending.isEmpty || queue.hasLinesWaiting ? "line" : nil
        }
    }

    /// Drops a colour item at its turn: the queue resumes, the next item goes.
    private func yieldTurn(_ item: Item, waiting: String) {
        SpokenLog.log("COLOUR YIELDS [\(waiting)] \(item.lead?.rawValue ?? "")")
        Diagnostics.shared.record("c.yield",
            ["id": item.lead?.rawValue ?? "", "reason": item.reason, "to": waiting,
             "pending": pending.count])
        yieldObserver?(item.lead?.rawValue ?? "", waiting)
        queue.endExternalSpeech()
        isBusy = false
        busyEstimate = 0
        pump()
    }

    /// Waits, before a clip, until VoiceOver has read the focus landing in play. The queue's
    /// own rule for a line (`speakWhenTheVoiceIsFree`), with its own cap: it looks again
    /// every few hundredths of a second, because how long a reading takes is known only
    /// once the cursor has arrived.
    private static func waitForTheReading(of queue: AnnouncementQueue, before item: Item,
                                          unless gone: () -> Bool) async {
        let began = DispatchTime.now().uptimeNanoseconds
        let cap = UInt64(AnnouncementQueue.longestHold * 1_000_000_000)
        Diagnostics.shared.record("c.wait.landing",
            ["id": item.lead?.rawValue ?? "", "reason": item.reason,
             "arrived": !AnnouncementQueue.landingIsPending, "upTo": queue.voiceOwed])
        while !gone(), queue.voiceOwed > 0, DispatchTime.now().uptimeNanoseconds &- began < cap {
            try? await Task.sleep(nanoseconds: 40_000_000)
        }
    }

    /// Waits, before a tutorial phrase, until VoiceOver has read the element its cursor last
    /// arrived on — whoever moved it there (D-140). The same shape and the same cap as the wait
    /// for a landing: it looks again every few hundredths of a second, because the player
    /// may move on meanwhile, and past the cap the phrase starts anyway (principle 6).
    private static func waitForThePlayer(of queue: AnnouncementQueue, before item: Item,
                                         unless gone: () -> Bool) async {
        guard queue.isVoiceOverRunning, AnnouncementQueue.cursorReadingLeft > 0 else { return }
        let began = DispatchTime.now().uptimeNanoseconds
        let cap = UInt64(AnnouncementQueue.longestHold * 1_000_000_000)
        Diagnostics.shared.record("c.wait.player",
            ["id": item.lead?.rawValue ?? "", "reason": item.reason, "upTo": AnnouncementQueue.cursorReadingLeft])
        while !gone(), AnnouncementQueue.cursorReadingLeft > 0, item.withdrawn?() != true,
              DispatchTime.now().uptimeNanoseconds &- began < cap {
            try? await Task.sleep(nanoseconds: 40_000_000)
        }
    }

    /// Drops an item its caller has taken back, at its turn: the queue resumes, the next goes.
    private func withdraw(_ item: Item) {
        Diagnostics.shared.record("c.withdrawn", ["id": item.lead?.rawValue ?? "", "reason": item.reason])
        queue.endExternalSpeech()
        isBusy = false
        busyEstimate = 0
        pump()
    }

    private func process(_ item: Item) async {
        if item.withdrawn?() == true, item.lead.map(audio.isAvailable) != true {
            // A phrase with no clip, taken back before it was handed to VoiceOver.
            isBusy = false
            busyEstimate = 0
            pump()
            return
        }
        if let lead = item.lead {
            if audio.isAvailable(lead) {
                let nominal = audio.duration(of: lead) ?? -1
                item.started?(nominal >= 0 ? nominal : nil)
                let started = DispatchTime.now().uptimeNanoseconds
                Diagnostics.shared.record("c.lead.start",
                    ["id": lead.rawValue, "cat": item.leadCategory.rawValue,
                     "reason": item.reason, "nominal": nominal])
                await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                    audio.play(lead, category: item.leadCategory) { cont.resume() }
                }
                let elapsed = Double(DispatchTime.now().uptimeNanoseconds &- started) / 1_000_000_000
                Diagnostics.shared.record("c.lead.end",
                    ["id": lead.rawValue, "elapsed": elapsed, "nominal": nominal,
                     "overhead": nominal >= 0 ? elapsed - nominal : -1])
                queue.endExternalSpeech()
                item.finished?()
            } else if let fallback = item.fallback, item.leadCategory.fallsBackToSynthesis {
                Diagnostics.shared.record("c.lead.fallback",
                    ["id": lead.rawValue, "fallback": fallback, "reason": item.reason])
                // The mp3 isn't in the bundle yet → speak the declared fallback (D-030),
                // but ONLY for INFORMATIVE voices (croupier). An AMBIENT voice (bot
                // colour) falls back to SILENCE, never synthesis (D-066): a missing
                // colour line must never become an intrusive announcement.
                item.started?(nil)
                queue.enqueue(fallback, priority: item.priority, completion: item.finished)
            } else {
                item.finished?()
            }
        }
        // ORDER CARRIES INFORMATION (D-085): a trailing cue — the win/lose sting —
        // must land AFTER the line that says what happened, never before it. So it is
        // sequenced on the SPOKEN channel via the queue's completion, not fired off in
        // parallel by an independent consumer with its own clock.
        if let synthesis = item.synthesis {
            let trailing = item.trailing
            let category = item.trailingCategory
            queue.enqueue(synthesis, priority: item.priority) { [weak self] in
                if let trailing { self?.audio.play(trailing, category: category) }
            }
        } else if let trailing = item.trailing {
            audio.play(trailing, category: item.trailingCategory)
        }
        isBusy = false
        busyEstimate = 0
        pump()
    }
}
