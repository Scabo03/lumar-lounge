// AnnouncementQueue.swift
// =====================================================================
// The project-wide, game-agnostic serial channel for VoiceOver announcements
// (D-032). Every spoken announcement in the app goes through here — there is no
// direct `UIAccessibility.post` in application code any more. Reusable by any
// future game (blackjack, roulette) and any spoken part of the project.
//
// Strategy C (chosen from real data — see D-032): a FIFO queue with PRIORITY and
// DROPPING. Measurement of a representative poker session showed the serial
// speaker over-saturated at ~147% (154 s of speech in a 105 s session), almost all
// of it medium (opponent actions) and low (card content); a strict FIFO would fall
// ~50 s behind. But the HIGH-priority personal announcements are only ~2% of the
// load. So: high-priority items are never dropped and bump ahead; low then medium
// are dropped when the backlog would otherwise delay them.
//
// Rules:
//  • No announcement is ever truncated by another: a started one always finishes.
//  • Completion is detected via `announcementDidFinishNotification`; a per-item
//    cap (estimated duration + 1 s max pause) is the fallback if it never arrives.
//  • Coexists with the croupier voices (`SpeechConductor`) as ONE spoken channel:
//    while a croupier mp3 plays the queue holds; the croupier waits for the
//    in-progress announcement before playing.

import Foundation
#if canImport(UIKit)
import UIKit
#endif
import Audio

/// Announcement importance (D-032). Personal/critical = high (never dropped);
/// opponent info = medium; secondary description (card content) = low.
public enum AnnouncementPriority: Int, Comparable, Sendable {
    case low = 0, medium = 1, high = 2
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

@MainActor
public final class AnnouncementQueue {

    private struct Item {
        let text: String
        let priority: AnnouncementPriority
        /// Fires when this item has been SPOKEN — or when it is dropped, so a caller
        /// sequencing something after it (an outcome effect, D-085) is never stranded.
        let completion: (() -> Void)?
        /// Retries left when VoiceOver drops the post because it is busy (D-108).
        var retriesLeft: Int = maxRetries
        /// The line was held back while VoiceOver read a focus landing (D-122).
        var waitedForLanding = false
        /// How many times it was on air for at least half of its length and still reported
        /// unsaid (D-137).
        var longHearings = 0
    }

    /// Two hearings of at least half of a line are enough: it is not said a third time
    /// (D-137). One is not — what was cut may have been the figure that mattered.
    nonisolated static let enoughLongHearings = 2
    /// How many times a dropped announcement is re-posted before giving up (D-108).
    /// VoiceOver drops a post when it is busy — speaking the button the player just
    /// activated, or not yet settled after the previous line in a rapid burst — and
    /// reports it "finished" instantly. Retries with a GROWING settle recover the line
    /// once VoiceOver is free; the cap stops a runaway loop.
    nonisolated static let maxRetries = 6
    /// BASE delay before re-posting a dropped announcement (D-108). The effective delay
    /// grows exponentially with consecutive channel drops (`retryDelay · 2^n`, capped),
    /// because when VoiceOver is FLOODED it rejects everything for a while and re-posting
    /// at a fixed short rate just feeds the flood — measured on device: a round-end bust
    /// line plus the settlement retried each other into oblivion. Growing gaps give
    /// VoiceOver a real quiet window to drain. Internal so tests can shrink it.
    var retryDelay: TimeInterval = 0.4
    private let maxRetryDelay: TimeInterval = 2.0
    /// The settle gap between one announcement finishing and the next being posted, so the
    /// next is never posted inside the previous one's finish callback (which iOS drops).
    /// Internal so tests can shrink it.
    var interAnnouncementGap: TimeInterval = 0.15
    /// Consecutive dropped announcements on the channel, reset by any spoken line. Drives
    /// the exponential backoff so a flood is met with widening gaps, not a fixed hammer.
    private var consecutiveDrops = 0

    private var pending: [Item] = []
    private var current: Item?
    private var currentToken = 0
    /// The token whose finish (notification or timeout) we are still awaiting, so a
    /// stale/duplicate finish for an already-resolved post can never fail the current
    /// one (D-108). -1 = nothing awaited.
    private var awaitingFinishToken = -1
    /// Monotonic start of the item being spoken, so the trace can report its REAL
    /// duration on finish (D-107), not just its estimate.
    private var currentSpeakStart: UInt64 = 0
    private var externalSpeechActive = false
    private var idleWaiters: [CheckedContinuation<Void, Never>] = []
    #if canImport(UIKit)
    /// Hears VoiceOver's cursor arrive on an element (D-122). A target-action observer and
    /// not a block: what the element says may be read only on the main actor, where this
    /// notification is posted, and a block is not on it as far as the compiler can tell.
    private let cursorListener = CursorListener()

    @MainActor private final class CursorListener: NSObject {
        override init() {
            super.init()
            NotificationCenter.default.addObserver(self, selector: #selector(cursorMoved(_:)),
                                                   name: UIAccessibility.elementFocusedNotification, object: nil)
        }
        /// The instant the cursor arrives on an element IS the instant VoiceOver starts
        /// reading it. The notification comes twice, first with no element: only the one
        /// that carries something to read counts.
        @objc private func cursorMoved(_ note: Notification) {
            let element = note.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? NSObject
            let read = [element?.accessibilityLabel, element?.accessibilityValue]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
            // WHICH element, where it says so (D-140): a tutorial step that asks the player to
            // find something goes on when the cursor gets there.
            let identifier = (element as? UIAccessibilityIdentification)?.accessibilityIdentifier
            if !read.isEmpty { AnnouncementQueue.cursorArrived(on: read, identifier: identifier) }
        }
    }
    #endif

    /// Max estimated backlog (seconds of speech) kept for non-high items; beyond
    /// this, low then medium are dropped so high stays timely (Strategy C).
    private let maxBacklog: TimeInterval = 2.0
    /// Max pause after an announcement's expected end before advancing anyway.
    private let maxPause: TimeInterval = 1.0

    /// Test seam: observes every announcement actually spoken (VoiceOver posting is
    /// a no-op off-device). Also fires for live values.
    public var synthesisObserver: ((String) -> Void)?
    /// Test seam: observes every dropped announcement (Strategy C).
    public var dropObserver: ((String, AnnouncementPriority) -> Void)?
    /// Test seam: override the VoiceOver-running state (nil = ask the system).
    public var voiceOverOverride: Bool?
    /// When true, announcements take their ESTIMATED speaking time even if nobody
    /// is listening (iOS VoiceOver off) — so the app's own VoiceOver mode can pace
    /// the visuals to the theoretical announcement durations (D-034).
    public var pacedWhenSilent = false

    /// Whether the spoken channel is idle: nothing speaking, nothing queued, and no
    /// croupier mp3 holding it. Lets the UI advance the visual timeline in step with
    /// the ear when the app's VoiceOver mode is on (D-034).
    public var isQuiet: Bool { current == nil && pending.isEmpty && !externalSpeechActive }
    /// Estimated seconds of speech still owed by this queue: what is being spoken now
    /// plus everything queued behind it — and, while a line waits for a focus landing to
    /// be read, that reading too (D-122). The UI uses it to size its wait ADAPTIVELY
    /// instead of against a fixed cap (D-085).
    public var estimatedRemaining: TimeInterval {
        let lines = linesRemaining
        return lines > 0 ? lines + voiceOwed : 0
    }

    /// The lines alone, without the landing they may be waiting for.
    var linesRemaining: TimeInterval {
        (current.map { Self.speakTime($0.text) } ?? 0) + pending.reduce(0) { $0 + Self.speakTime($1.text) }
    }

    /// Whether the first waiting item is this queue's HEAD: nothing is being spoken and no
    /// croupier holds the channel, so it is the line that goes next — it is only waiting
    /// out the settle gap. It is never dropped, like a line already started (D-117).
    private var headIsWaiting: Bool { current == nil && !externalSpeechActive && !pending.isEmpty }

    /// Estimated seconds of this queue's head — the line being spoken or, when nothing
    /// is, the one that goes next — or nil when it has neither. The conductor takes it
    /// off what the channel owes to know how much is BACKLOG (D-117).
    var headEstimate: TimeInterval? {
        if let current { return Self.speakTime(current.text) }
        return headIsWaiting ? pending.first.map { Self.speakTime($0.text) } : nil
    }

    /// How many items wait behind this queue's head.
    var waitingBehindHead: Int { pending.count - (headIsWaiting ? 1 : 0) }

    /// Whether any line is waiting to be said (D-133): a colour sound that yields to
    /// everything plays only when this is false.
    var hasLinesWaiting: Bool { !pending.isEmpty }

    /// Whether a PROMISED line — the player's own cards, turn, result, the answer to their
    /// move — is waiting (D-133): no colour sound goes in front of one.
    var hasPromisedLineWaiting: Bool { pending.contains { $0.priority == .high } }

    /// The waiting items the channel budget may drop, oldest first: never a high one,
    /// never the head.
    private var droppableForTheBudget: [(offset: Int, element: Item)] {
        pending.enumerated().dropFirst(headIsWaiting ? 1 : 0).filter { $0.element.priority != .high }
    }

    /// Test seam: the currently queued (not-yet-started) items.
    public func pendingSnapshot() -> [(String, AnnouncementPriority)] { pending.map { ($0.text, $0.priority) } }

    /// The lowest priority among this queue's DROPPABLE (non-high) pending items, or
    /// nil if none. Lets the conductor compare it against its own pending and drop the
    /// GLOBALLY lowest item across the whole spoken channel (D-108) — because the budget
    /// is measured across both stages but was being ENFORCED per-stage, so a valuable
    /// item arriving at the conductor was dropped while lower-priority chatter sat here.
    public func lowestPendingPriority() -> AnnouncementPriority? {
        droppableForTheBudget.map { $0.element.priority }.min()
    }

    /// Drops this queue's single lowest-priority (oldest among ties) non-high pending
    /// item, firing its completion so nothing sequenced behind it is stranded (D-108).
    /// Returns true if one was dropped. Called by the conductor's channel-budget pass.
    @discardableResult
    public func dropLowestPending() -> Bool {
        guard let minPrio = lowestPendingPriority(),
              let idx = droppableForTheBudget.first(where: { $0.element.priority == minPrio })?.offset
        else { return false }
        let dropped = pending.remove(at: idx)
        SpokenLog.log("CHANNEL DROP (queue) [\(dropped.priority)] \(dropped.text)")
        Diagnostics.shared.record("q.drop",
            ["text": dropped.text, "prio": "\(dropped.priority)", "reason": "channelBudget"])
        dropObserver?(dropped.text, dropped.priority)
        dropped.completion?()
        return true
    }

    public init() {
        #if canImport(UIKit)
        _ = Self.finishListener
        #endif
    }

    // MARK: - Whose announcement has finished (D-137)

    #if canImport(UIKit)
    /// Hears every finish, once, for all the queues: VoiceOver is one, and a finish belongs
    /// to one post. When each queue listened for itself, one finish was taken by them all.
    private static let finishListener: NSObjectProtocol = NotificationCenter.default.addObserver(
        forName: UIAccessibility.announcementDidFinishNotification, object: nil, queue: .main
    ) { note in
        // D-108: iOS reports whether the announcement was ACTUALLY spoken. When
        // VoiceOver is busy it fires this immediately with wasSuccessful=false —
        // the line was dropped, not spoken. Carry the flag so the queue can retry.
        let ok = note.userInfo?[UIAccessibility.announcementWasSuccessfulUserInfoKey] as? Bool
        let named = note.userInfo?[UIAccessibility.announcementStringValueUserInfoKey]
        let text = named as? String ?? (named as? NSAttributedString)?.string
        Task { @MainActor in AnnouncementQueue.voiceOverFinished(text, wasSuccessful: ok) }
    }
    #endif

    /// Something handed to VoiceOver that it has not yet reported finished.
    private struct Post {
        let text: String
        /// When, for the trace alone: whose a finish is does not depend on time.
        let at: UInt64
        /// The queue whose line this is, and the line's token; no token for a live value,
        /// which nothing waits for.
        weak var queue: AnnouncementQueue?
        let token: Int?
    }
    /// Oldest first, from every queue.
    private static var posts: [Post] = []

    /// VoiceOver has finished something: finds WHOSE it was, and tells that queue.
    ///
    /// iOS says which text it means, and nobody was reading it. An announcement that did not
    /// end by itself — cut by a focus landing, or by another post — keeps its finish until
    /// the NEXT post, and gets it then: at once, unsuccessful, and naming the EARLIER line.
    /// The queue took it for the line it had just posted, which VoiceOver was in fact
    /// saying, and posted it again: that cut it, its own finish was taken for the new post's,
    /// and so on up to seven times. That is how the player came to hear the same line three
    /// times over (D-137). Seen happening on the simulator, finish by finish.
    ///
    /// Every post gets one finish, in the order they were made (measured: 89 out of 89). So
    /// where the same words were posted twice the older one's comes first, and once a post
    /// has had its own nothing is still to come for those before it.
    ///
    /// A finish that names no text, or one nobody posted, is treated as it always was: it is
    /// the line in progress. Losing a line is worse than hearing it twice (D-108).
    static func voiceOverFinished(_ text: String?, wasSuccessful: Bool?) {
        let waiting = queuesAwaitingAFinish
        var post: Post?
        if let index = posts.firstIndex(where: { $0.text == text }) {
            post = posts[index]
            posts.removeSubrange(...index)
        }
        let owner = post.flatMap { post in waiting.first { $0 === post.queue && $0.currentToken == post.token } }
        Diagnostics.shared.record("q.finish",
            ["text": text ?? "", "ok": wasSuccessful.map { "\($0)" } ?? "unsaid",
             "of": post == nil ? "unknown" : owner != nil ? "current" : post?.token == nil ? "live" : "earlier",
             "after": post.map { Double(Self.now &- $0.at) / 1_000_000_000 } ?? -1,
             "awaiting": waiting.map { $0.current?.text ?? "" }.joined(separator: " | ")])
        if post == nil {
            for queue in waiting { queue.announcementFinished(wasSuccessful: wasSuccessful) }
        } else {
            owner?.announcementFinished(wasSuccessful: wasSuccessful)
        }
    }

    /// The queues with a line at VoiceOver whose finish has not come. Each is in `posts`: a
    /// line enters it as it is posted, and leaves with its finish.
    private static var queuesAwaitingAFinish: [AnnouncementQueue] {
        var found: [AnnouncementQueue] = []
        for queue in posts.compactMap(\.queue)
        where queue.current != nil && queue.awaitingFinishToken == queue.currentToken && !found.contains(where: { $0 === queue }) {
            found.append(queue)
        }
        return found
    }

    public var isVoiceOverRunning: Bool { voiceOverOverride ?? Self.isVoiceOverOn }

    /// Whether iOS VoiceOver is on, for whoever has no queue at hand.
    static var isVoiceOverOn: Bool {
        #if canImport(UIKit)
        return UIAccessibility.isVoiceOverRunning
        #else
        return false
        #endif
    }

    // MARK: - Public API

    /// Enqueues an announcement. Serial, never truncating; low/medium may be
    /// dropped under backlog to keep high-priority timely (Strategy C).
    public func enqueue(_ text: String, priority: AnnouncementPriority,
                        completion: (() -> Void)? = nil) {
        guard !text.isEmpty else { completion?(); return }
        insert(Item(text: text, priority: priority, completion: completion))
        enforceBacklog()
        SpokenLog.log("enqueue [\(priority)] \(text)  (pending=\(pending.count))")
        Diagnostics.shared.record("q.enqueue",
            ["text": text, "prio": "\(priority)", "pending": pending.count,
             "speaking": current != nil, "voRunning": isVoiceOverRunning])
        process()
    }

    /// A live-adjusting value (the Raise box): the ONE deliberate interruption — a
    /// new value replaces the previous so a burst of +/- collapses to the latest.
    public func announceLiveValue(_ text: String) {
        guard !text.isEmpty else { return }
        SpokenLog.log("live \(text)")
        // The live value is the ONE deliberate interruption: if something is being
        // spoken it truncates it. Record both so the trace shows the cut and its cause.
        if let victim = current, awaitingFinishToken == currentToken {
            Diagnostics.shared.record("q.truncate",
                ["victim": victim.text, "by": text, "cause": "liveValue"])
        }
        Diagnostics.shared.record("q.live", ["text": text])
        synthesisObserver?(text)
        // It has the voice until it is over: a line of this queue waits for it (D-120).
        // The one it cut, if it mattered, comes back after it rather than on top of it.
        Self.liveValueEnds = Self.reading(text, from: Self.now)
        post(text, interrupting: true, token: nil)
    }

    /// Drops queued-but-not-started announcements so a following time-critical cue
    /// (the human turn) plays promptly.
    ///
    /// D-106: HIGH-priority announcements are KEPT. Strategy C's founding invariant
    /// is that high is never dropped — the player never loses their own cards, their
    /// turn, or their result — but this flush swept the list unconditionally, so a
    /// line the player was entitled to could be destroyed by the prompt that came
    /// after it. The time-critical cue is itself high and simply queues behind them,
    /// which is the right order anyway: hear your cards, then be asked to act.
    public func flushPending() {
        for item in pending {
            Diagnostics.shared.record("q.flush",
                ["text": item.text, "prio": "\(item.priority)", "kept": item.priority == .high])
        }
        let dropped = pending.filter { $0.priority != .high }
        pending.removeAll { $0.priority != .high }
        for item in dropped { item.completion?() }
    }

    /// Asks VoiceOver to re-scan a newly appeared screen/modal and move focus (the
    /// focus-landing pattern, D-057). This is NOT an announcement, but VoiceOver
    /// posting lives ONLY here (the single-point rule, D-032), so focus landing routes
    /// through this one method rather than posting directly.
    public static func postScreenChanged() {
        // A `.screenChanged` INTERRUPTS whatever VoiceOver is currently speaking and
        // re-reads the focused element — the very mechanism behind "the box cut off
        // the line". Recorded so the trace can correlate the cut with the post (D-107).
        Diagnostics.shared.record("focus.screenChanged")
        landingAsked()
        #if canImport(UIKit)
        UIAccessibility.post(notification: .screenChanged, argument: nil)
        #endif
    }

    /// Tells VoiceOver that part of the CURRENT screen changed (D-092). This is the
    /// quiet sibling of `postScreenChanged`: it is what a modal DISMISSAL needs, where
    /// the screen did not change — an element vanished out from under the cursor. A
    /// `.screenChanged` here would re-announce the whole table every single hand.
    /// Posting still lives only in this file (the single-point rule, D-032).
    public static func postLayoutChanged() {
        // `.layoutChanged` moves focus without a full re-scan; it too re-reads the
        // focused element and can talk over the queue (D-092/D-107).
        Diagnostics.shared.record("focus.layoutChanged")
        landingAsked()
        #if canImport(UIKit)
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
        #endif
    }

    // MARK: - The third voice of the channel: VoiceOver reading what the app put under it (D-122)

    /// WHAT THIS IS FOR. The channel has three voices, not two: the announcements, the
    /// croupier's clips, and VoiceOver reading the element the app has just moved its
    /// cursor to (D-096 listed them; nothing coordinated the third). Measured on the
    /// simulator and confirmed in the phone's traces: the cursor arrives 0.77 s after
    /// the app asks, and at that instant whatever announcement is being spoken is cut —
    /// every one of the lines the bench saw die or be re-posted: at a table's entry,
    /// after a box, at every roulette result. While the element is being read a new post
    /// either cuts the reading short (simulator) or is discarded at zero seconds (phone).
    ///
    /// So a landing is speech on this channel, and it has its turn like any other: a line
    /// waits until it has been read. Nothing else changes — a channel with no landing in
    /// play posts exactly when it did before.
    ///
    /// It covers the landings the APP asks for. Where the player moves the cursor on their
    /// own that is their choice, and the rules of D-108 stand.
    private enum Landing {
        case none
        /// Asked for at this instant; VoiceOver has not arrived yet.
        case asked(UInt64)
        /// Arrived: reading the element until about this instant.
        case reading(until: UInt64)
    }
    /// VoiceOver is one, whatever queue is speaking, so these are shared by all of them.
    private static var landing: Landing = .none
    /// Until when a live value (`announceLiveValue`) has the voice (D-120).
    private static var liveValueEnds: UInt64 = 0
    /// How many times VoiceOver's cursor has arrived somewhere. Whoever means to move it a
    /// little later can tell whether the player has moved it first.
    private(set) static var cursorArrivals = 0

    /// How long to wait for a landing to ARRIVE before giving it up. Five times what it
    /// takes (0.77 s measured), because a landing can be late: two close together, or a
    /// phone under load. One that never comes — the cursor was already there — must not
    /// hold the channel for ever (D-056).
    static var landingArrivalCap: TimeInterval = 4.0
    /// How much longer than the estimate the reading of a landing is given. On the
    /// phone's traces VoiceOver takes 1.09 times the estimate on the median and up to
    /// 1.38 at the ninetieth percentile; a line posted a moment too early is discarded,
    /// one posted a moment late costs a breath.
    static let landingReadMargin = 1.25
    /// The longest one line is ever held for all this, whatever keeps happening (D-056).
    static var longestHold: TimeInterval = 10.0

    private static var now: UInt64 { DispatchTime.now().uptimeNanoseconds }
    private static func reading(_ text: String, from start: UInt64) -> UInt64 {
        start &+ UInt64(speakTime(text) * landingReadMargin * 1_000_000_000)
    }

    /// The app is about to move VoiceOver's cursor, or has just asked to. A view model
    /// calls it the moment it changes the state that will cause the landing — a box
    /// closing, the end-of-session overlay — because the view asks VoiceOver only when it
    /// next renders, and a line said in between would be posted ahead of its own landing.
    static func landingAsked() { landing = .asked(now) }

    /// VoiceOver's cursor has arrived somewhere: the instant it starts reading. If the app
    /// asked for a landing and it is still on its way, this is it. If that landing was still
    /// being read, the cursor has moved on and the reading starts again from the new
    /// element. Otherwise the player moved, and nothing waits — after a landing that never
    /// came, too: once its time is up it has no claim on what the player does later.
    static func cursorArrived(on text: String, identifier: String? = nil) {
        cursorArrivals += 1
        let asked = landingIsPending
        var stillReading = false
        if case let .reading(until) = landing { stillReading = until > now }
        Diagnostics.shared.record("focus.landed", ["text": text, "ours": asked, "estDur": speakTime(text),
                                                   "id": identifier ?? ""])
        // A live value cannot be interrupted once started: the reading comes after it.
        let readUntil = reading(text, from: max(now, liveValueEnds))
        landing = asked || stillReading ? .reading(until: readUntil) : .none
        // Whoever moved it, VoiceOver is reading this element until about then (D-140). Nothing
        // of the ordinary channel looks at this: only an item that asks to wait for the player.
        cursorReadingEnds = readUntil
        cursorElement = (identifier, text)
        cursorObserver?(identifier, text, asked || stillReading)
    }

    // MARK: - What the PLAYER put under the cursor (D-140)

    /// WHAT THIS IS FOR. The wait above covers the landings the APP asks for; where the player
    /// moves the cursor on their own, a line is posted when it always was (D-122). A tutorial
    /// phrase asks for more: VoiceOver must never talk over the croupier, so the phrase waits
    /// for the element the player has just landed on to be read. This is that second deadline,
    /// estimated like the first — and only an item that asks for it looks at it
    /// (`SpeechConductor.say(waitsForThePlayer:)`). Every table without a tutorial posts and
    /// plays exactly when it did before.
    private static var cursorReadingEnds: UInt64 = 0
    /// The element VoiceOver's cursor is on, as far as the app can tell: its accessibility
    /// identifier, where the notification carries one, and what it reads.
    private(set) static var cursorElement: (identifier: String?, text: String)?
    /// Told of every arrival of the cursor: the element's identifier, what it reads, and
    /// whether the app itself had asked for that landing. One listener: the tutorial in play.
    static var cursorObserver: ((_ identifier: String?, _ text: String, _ ours: Bool) -> Void)?

    /// Seconds for which VoiceOver is still reading the element its cursor last arrived on.
    static var cursorReadingLeft: TimeInterval {
        let now = now
        return cursorReadingEnds > now ? Double(cursorReadingEnds - now) / 1_000_000_000 : 0
    }

    /// Whether the last landing asked for is still on its way.
    static var landingIsPending: Bool {
        if case let .asked(at) = landing { return Double(now &- at) / 1_000_000_000 < landingArrivalCap }
        return false
    }

    /// Seconds for which a line posted now would meet VoiceOver saying something of ours:
    /// the rest of the wait for a landing to arrive, or of its reading, or of a live value.
    static var voiceTaken: TimeInterval {
        let now = now
        func left(until end: UInt64) -> TimeInterval { end > now ? Double(end - now) / 1_000_000_000 : 0 }
        let live = left(until: liveValueEnds)
        switch landing {
        case .none:                return live
        case let .asked(at):       return max(live, landingArrivalCap - Double(now &- at) / 1_000_000_000)
        case let .reading(until):  return max(live, left(until: until))
        }
    }

    /// Test seam: forget whatever is in play, so one test cannot hold up the next.
    static func forgetLandings() {
        landing = .none; liveValueEnds = 0; posts = []
        cursorReadingEnds = 0; cursorElement = nil
    }
    /// Test seam: no line waits for the live values said so far, though VoiceOver is still
    /// saying them — what happens when their estimate runs short (D-137).
    static func forgetLiveValueWait() { liveValueEnds = 0 }

    /// What that adds to this queue's account. Nothing when VoiceOver is off: nobody reads
    /// the element then.
    var voiceOwed: TimeInterval { isVoiceOverRunning ? Self.voiceTaken : 0 }

    // MARK: - Croupier coordination (one spoken channel)

    /// The croupier is about to play an mp3: hold new announcements and wait for any
    /// in-progress one to finish first.
    public func beginExternalSpeech() async {
        externalSpeechActive = true
        Diagnostics.shared.record("q.hold.begin", ["waiting": current != nil])
        if current != nil { await withCheckedContinuation { idleWaiters.append($0) } }
    }
    /// The croupier mp3 finished: resume the queue.
    public func endExternalSpeech() {
        externalSpeechActive = false
        Diagnostics.shared.record("q.hold.end")
        process()
    }

    // MARK: - Ordering & dropping

    private func insert(_ item: Item) {
        if item.priority == .high {
            let idx = (pending.lastIndex { $0.priority == .high }).map { $0 + 1 } ?? 0
            pending.insert(item, at: idx)   // bump ahead of medium/low, FIFO among highs
        } else {
            pending.append(item)
        }
    }

    /// The pending item to drop first: lowest priority (low before medium), oldest
    /// first; never a high-priority one and never the head (which plays next).
    private func lowestDroppableIndex() -> Int? {
        let droppable = pending.enumerated().dropFirst().filter { $0.element.priority != .high }
        guard let minPrio = droppable.map({ $0.element.priority }).min() else { return nil }
        return droppable.first { $0.element.priority == minPrio }?.offset
    }

    private func enforceBacklog() {
        // Backlog = the items WAITING behind the next one (the head always plays,
        // so a lone announcement — however long — is never dropped).
        func backlog() -> TimeInterval { pending.dropFirst().reduce(0) { $0 + Self.speakTime($1.text) } }
        while pending.count > 1, backlog() > maxBacklog, let idx = lowestDroppableIndex() {
            let dropped = pending.remove(at: idx)
            SpokenLog.log("DROP [\(dropped.priority)] \(dropped.text)")
            Diagnostics.shared.record("q.drop",
                ["text": dropped.text, "prio": "\(dropped.priority)",
                 "backlog": backlog(), "reason": "queueBacklog"])
            dropObserver?(dropped.text, dropped.priority)
            dropped.completion?()      // never strand a caller sequenced behind it
        }
    }

    // MARK: - Serial processing

    private func process() {
        guard current == nil, !externalSpeechActive, !pending.isEmpty else { return }
        let item = pending.removeFirst()
        current = item
        currentToken += 1
        let token = currentToken
        // VoiceOver is reading what the app has just put under its cursor, or is about to:
        // this line is next, and waits its turn (D-122). It already counts as the line in
        // progress, so a croupier clip waits for it and nothing overtakes it.
        if voiceOwed > 0 { speakWhenTheVoiceIsFree(token); return }
        speak(item, token: token)
    }

    /// Holds the current line until VoiceOver has read the landing in play, then speaks it.
    /// Looks again every few hundredths of a second, because how long the reading takes is
    /// known only once the cursor has arrived, and the cursor may move again meanwhile.
    private func speakWhenTheVoiceIsFree(_ token: Int) {
        current?.waitedForLanding = true
        Diagnostics.shared.record("q.wait.landing",
            ["text": current?.text ?? "", "prio": current.map { "\($0.priority)" } ?? "",
             "arrived": !Self.landingIsPending, "upTo": voiceOwed])
        let giveUp = Self.now &+ UInt64(Self.longestHold * 1_000_000_000)
        Task { [weak self] in
            while let queue = self, queue.currentToken == token, queue.voiceOwed > 0, Self.now < giveUp {
                try? await Task.sleep(nanoseconds: 40_000_000)
            }
            guard let self, self.currentToken == token, let item = self.current else { return }
            self.speak(item, token: token)
        }
    }

    /// Posts the current line to VoiceOver — or, with nobody listening, times it.
    private func speak(_ item: Item, token: Int) {
        currentSpeakStart = DispatchTime.now().uptimeNanoseconds
        synthesisObserver?(item.text)
        SpokenLog.log("SPEAK [\(item.priority)] \(item.text)")
        Diagnostics.shared.record("q.speak.start",
            ["text": item.text, "prio": "\(item.priority)", "token": token,
             "estDur": Self.speakTime(item.text), "voRunning": isVoiceOverRunning,
             "pendingBehind": pending.count])
        guard isVoiceOverRunning else {
            // Nobody is listening. Either simulate the duration (app mode ON, so the
            // visuals still pace to it, D-034) or advance at once (mode OFF).
            if pacedWhenSilent { awaitingFinishToken = token; scheduleAdvance(after: Self.speakTime(item.text), token: token) }
            else { finishCurrent() }
            return
        }
        post(item.text, interrupting: false, token: token)
        // Fallback: advance if the finish notification never arrives. The cap is the
        // estimated speech time plus the 1 s max pause, so it never truncates.
        awaitingFinishToken = token
        scheduleAdvance(after: Self.speakTime(item.text) + maxPause, token: token)
    }

    /// Advances to the next item after `seconds`, unless the current one already
    /// finished (token mismatch). Used for the finish-notification cap and for the
    /// silent-but-paced simulation (D-034).
    private func scheduleAdvance(after seconds: TimeInterval, token: Int) {
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard let self, self.currentToken == token, self.current != nil else { return }
            // The notification never came within the cap: treat as spoken (nil).
            self.announcementFinished(wasSuccessful: nil)
        }
    }

    /// Handles the end of the current announcement — from the OS finish notification
    /// (carrying `wasSuccessful`) or the fallback timeout (`nil`, i.e. assume spoken).
    ///
    /// D-108 — THE CORE FIX. VoiceOver drops a post when it is BUSY (speaking the
    /// button the player just activated, or not yet settled after the previous line in
    /// a rapid burst) and reports it "finished" INSTANTLY with `wasSuccessful == false`.
    /// The queue used to advance on that and discard the line — so the player's own
    /// action result, their split confirmations and their settlement were never spoken
    /// (measured: 42% of blackjack lines on device). Now a line that did not actually
    /// render — reported unsuccessful, or "finished" implausibly early for its length —
    /// is RE-POSTED once VoiceOver has settled, rather than lost.
    func announcementFinished(wasSuccessful: Bool?) {
        // Ignore a stale/duplicate finish for a post already resolved (by the other of
        // notification/timeout, or by a previous finish): only the awaited token counts.
        guard let item = current, awaitingFinishToken == currentToken else { return }
        awaitingFinishToken = -1

        let airtime = Double(DispatchTime.now().uptimeNanoseconds &- currentSpeakStart) / 1_000_000_000
        // A multi-word line cannot render in a few hundredths of a second: an
        // implausibly early finish means VoiceOver dropped it, even if it didn't say so.
        let failThreshold = min(0.4, 0.5 * Self.speakTime(item.text))
        let dropped = (wasSuccessful == false) || (airtime < failThreshold)

        // Retry ONLY high-priority lines (D-108, revised from the device trace). Retrying
        // low/medium chatter re-posted "giocatore 1 passa" eleven times — the obsessive
        // repetition the player heard — and fed the flood. Chatter is expendable (that is
        // why it is low); only the player's own cards/turn/result are worth re-posting.
        //
        // One other line is: a line this queue itself held back for a focus landing, if it
        // was discarded before it began (D-122). The length of that reading is an estimate;
        // where it fell short, VoiceOver was still on the element, and the line the player
        // waited for would be lost to our own arithmetic. There is at most one per landing.
        let heldTooShortly = item.waitedForLanding && airtime < failThreshold
        // Heard for at least half of its length, twice: it has been said (D-137). On the
        // phone the second hearing of such a line reached from three quarters to nine tenths
        // of it, and what a third one gave the player was the same words again.
        let mostlyHeard = dropped && airtime >= 0.5 * Self.speakTime(item.text)
        let longHearings = item.longHearings + (mostlyHeard ? 1 : 0)
        let heardEnough = longHearings >= Self.enoughLongHearings
        if dropped, !heardEnough, item.priority == .high || heldTooShortly, item.retriesLeft > 0 {
            consecutiveDrops += 1
            // Exponential backoff: widen the gap as the flood persists so VoiceOver drains.
            let delay = min(maxRetryDelay, retryDelay * pow(2, Double(consecutiveDrops - 1)))
            Diagnostics.shared.record("q.retry",
                ["text": item.text, "prio": "\(item.priority)", "airtime": airtime,
                 "retriesLeft": item.retriesLeft - 1, "delay": delay, "streak": consecutiveDrops,
                 "reason": wasSuccessful == false ? "unsuccessful" : "instant"])
            SpokenLog.log("RETRY [\(item.priority)] \(item.text) (airtime=\(airtime) delay=\(delay))")
            var retry = item; retry.retriesLeft -= 1; retry.longHearings = longHearings
            current = nil
            pending.insert(retry, at: 0)     // next up, ahead of everything
            // A croupier waiting via beginExternalSpeech must not hang on the retry:
            // let it proceed; the retried line is at the head for after (endExternalSpeech).
            let waiters = idleWaiters; idleWaiters.removeAll()
            for w in waiters { w.resume() }
            // Re-post after the (growing) settle so VoiceOver is free; do NOT fire
            // completion — the line has not been delivered yet.
            scheduleRetry(after: delay)
            return
        }
        finishCurrent(spokenOK: !dropped || heardEnough)
    }

    /// Re-posts the head (a retried item) after `delay`, once VoiceOver has settled.
    private func scheduleRetry(after delay: TimeInterval) {
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard let self else { return }
            if !self.externalSpeechActive { self.process() }
        }
    }

    private func finishCurrent(spokenOK: Bool = true) {
        // A line that actually spoke means VoiceOver has drained: reset the flood streak
        // so the next isolated drop retries promptly again (D-108).
        if spokenOK { consecutiveDrops = 0 }
        let finished = current
        if let finished {
            let dur = Double(DispatchTime.now().uptimeNanoseconds &- currentSpeakStart) / 1_000_000_000
            Diagnostics.shared.record("q.speak.end",
                ["text": finished.text, "prio": "\(finished.priority)",
                 "actualDur": dur, "estDur": Self.speakTime(finished.text), "spokenOK": spokenOK])
        }
        current = nil
        finished?.completion?()
        let waiters = idleWaiters; idleWaiters.removeAll()
        for w in waiters { w.resume() }
        // A SETTLE GAP before the next post (D-108): iOS drops an announcement posted
        // synchronously inside the previous one's finish notification — the settlement
        // posted the instant the prior line finished was rejected every time, then its
        // identical retries were suppressed as duplicates. Deferring the next post off
        // the callback, onto a fresh runloop after a short beat, lets VoiceOver accept it
        // first try — so it need not be retried at all.
        if !externalSpeechActive { scheduleNextAfterSettle() }
    }

    /// Posts the next queued item after a short settle gap, off the finish callback (D-108).
    private func scheduleNextAfterSettle() {
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64((self?.interAnnouncementGap ?? 0.15) * 1_000_000_000))
            guard let self else { return }
            if self.current == nil, !self.externalSpeechActive { self.process() }
        }
    }

    // MARK: - Posting (the ONLY UIAccessibility.post in the app)

    private func post(_ text: String, interrupting: Bool, token: Int?) {
        // Written down so its finish can be told from everybody else's (D-137).
        if isVoiceOverRunning { Self.posts.append(Post(text: text, at: Self.now, queue: self, token: token)) }
        #if canImport(UIKit)
        guard UIAccessibility.isVoiceOverRunning else { return }
        if interrupting {
            var attributed = AttributedString(text)
            attributed.accessibilitySpeechAnnouncementPriority = .high
            // Bridge to NSAttributedString or the priority is dropped (D-027).
            UIAccessibility.post(notification: .announcement, argument: NSAttributedString(attributed))
        } else {
            UIAccessibility.post(notification: .announcement, argument: text)
        }
        #endif
    }

    /// Estimated Italian VoiceOver speaking time for a phrase (drop/cap heuristic).
    static func speakTime(_ text: String) -> TimeInterval { 0.5 + Double(text.count) * 0.07 }
}
