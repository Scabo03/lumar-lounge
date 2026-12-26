// AnnouncementRetryTests.swift
// =====================================================================
// D-108 — the core fix, from the Phase-2 device trace.
//
// On device, VoiceOver DROPS an announcement when it is busy (speaking the button
// the player just activated, or not yet settled after the previous line in a
// rapid burst) and fires `announcementDidFinishNotification` INSTANTLY with
// `wasSuccessful == false`. The queue used to advance on that and discard the line
// — measured: 42% of blackjack lines lost, including the player's own action
// result, their split confirmations, and the entire multi-hand settlement. The
// queue now RE-POSTS a line that did not actually render, rather than losing it.
//
// These tests drive the queue's finish path directly (VoiceOver is off under
// `swift test`, so the real notification never comes) with the retry delay shrunk,
// exercising the exact decision the device makes.

import XCTest
@testable import UI

@MainActor
final class AnnouncementRetryTests: XCTestCase {

    /// VoiceOver is one, so what it is busy with is shared by every queue (D-122): a test
    /// that ran before this one, in the same process, may have left a landing on its way.
    override func setUp() async throws { AnnouncementQueue.forgetLandings() }

    private func makeQueue() -> AnnouncementQueue {
        let q = AnnouncementQueue()
        q.voiceOverOverride = true   // take the posting path (current + awaited token)
        q.retryDelay = 0.02
        q.interAnnouncementGap = 0.01
        return q
    }

    /// Low/medium chatter is NEVER retried (D-108, revised): retrying it re-posted
    /// "giocatore 1 passa" obsessively and fed the flood. Only HIGH is worth re-posting.
    func testChatterIsNotRetried() async throws {
        let q = makeQueue()
        var spoken: [String] = []; q.synthesisObserver = { spoken.append($0) }
        var completed = 0
        q.enqueue("giocatore 1 passa", priority: .low) { completed += 1 }
        XCTAssertEqual(spoken.count, 1)
        q.announcementFinished(wasSuccessful: false)     // VoiceOver dropped it
        XCTAssertEqual(completed, 1, "a dropped chatter line is given up at once, not retried")
        try await Task.sleep(nanoseconds: 60_000_000)
        XCTAssertEqual(spoken.count, 1, "it is never re-posted")
    }

    /// A line iOS reports as NOT spoken is re-posted and eventually delivered — never lost.
    func testADroppedLineIsRetriedNotLost() async throws {
        let q = makeQueue()
        var spoken: [String] = []; q.synthesisObserver = { spoken.append($0) }
        var completed = 0
        q.enqueue("Il banco: 20. Mano 1: Perdi 400.", priority: .high) { completed += 1 }
        XCTAssertEqual(spoken.count, 1, "posted once")

        q.announcementFinished(wasSuccessful: false)     // VoiceOver dropped it
        XCTAssertEqual(completed, 0, "a dropped line is NOT completed — it is retried")
        XCTAssertTrue(q.pendingSnapshot().contains { $0.0.hasPrefix("Il banco") },
                      "the line is re-queued for retry, not discarded")

        try await Task.sleep(nanoseconds: 80_000_000)    // let the retry re-post
        XCTAssertEqual(spoken.count, 2, "the line was re-posted")

        // Now it genuinely renders: a real successful finish arrives after real airtime.
        try await Task.sleep(nanoseconds: 450_000_000)
        q.announcementFinished(wasSuccessful: true)
        XCTAssertEqual(completed, 1, "delivered after a successful retry")
    }

    /// An implausibly EARLY finish (near-zero airtime for a multi-word line) is treated
    /// as a drop even without the flag — the 0.00–0.09 s finishes seen on device.
    func testAnInstantFinishIsTreatedAsADrop() async throws {
        let q = makeQueue()
        var spoken: [String] = []; q.synthesisObserver = { spoken.append($0) }
        q.enqueue("In tutto: meno 1200.", priority: .high)
        q.announcementFinished(wasSuccessful: nil)       // notification with no flag, instant
        try await Task.sleep(nanoseconds: 80_000_000)
        XCTAssertEqual(spoken.count, 2, "an instant finish triggers a retry")
    }

    /// Retries are bounded: after the cap the line is given up (completion fires) so it
    /// can never loop forever — even with the exponential backoff between re-posts.
    func testRetriesAreBounded() async throws {
        let q = makeQueue()
        q.retryDelay = 0.005                       // tiny base; backoff stays sub-second
        var completed = 0
        var posts = 0; q.synthesisObserver = { _ in posts += 1 }
        q.enqueue("A te la parola.", priority: .high) { completed += 1 }
        // Drop it repeatedly; each drop must re-post (until the cap) or give up.
        for _ in 0...AnnouncementQueue.maxRetries {
            let before = posts
            q.announcementFinished(wasSuccessful: false)
            if completed > 0 { break }              // gave up
            // Wait for the (backoff-delayed) re-post before dropping again.
            var waited = 0
            while posts == before, waited < 100 { try await Task.sleep(nanoseconds: 10_000_000); waited += 1 }
        }
        XCTAssertEqual(completed, 1, "after the retry cap the line is given up exactly once")
        XCTAssertEqual(posts, AnnouncementQueue.maxRetries + 1,
                       "posted once, then re-posted exactly maxRetries times")
    }

    /// A normal, real finish completes once and is not retried.
    func testANormalFinishIsNotRetried() async throws {
        let q = makeQueue()
        var spoken: [String] = []; q.synthesisObserver = { spoken.append($0) }
        var completed = 0
        q.enqueue("le tue carte: asso di picche, re di cuori", priority: .high) { completed += 1 }
        try await Task.sleep(nanoseconds: 450_000_000)      // real airtime passes
        q.announcementFinished(wasSuccessful: true)
        XCTAssertEqual(completed, 1)
        XCTAssertEqual(spoken.count, 1, "spoken once, no retry")
        XCTAssertFalse(q.pendingSnapshot().contains { $0.0.hasPrefix("le tue carte") })
    }

    /// A stale/duplicate finish after the item already resolved is a no-op (D-108 token
    /// guard) — it must not fire a spurious retry.
    func testADuplicateFinishIsIgnored() async throws {
        let q = makeQueue()
        var completed = 0
        q.enqueue("Vinci 400.", priority: .high) { completed += 1 }
        try await Task.sleep(nanoseconds: 450_000_000)
        q.announcementFinished(wasSuccessful: true)         // resolved
        XCTAssertEqual(completed, 1)
        let pendingBefore = q.pendingSnapshot().count
        q.announcementFinished(wasSuccessful: false)        // stale duplicate
        XCTAssertEqual(completed, 1, "a duplicate finish does not re-complete")
        XCTAssertEqual(q.pendingSnapshot().count, pendingBefore, "and causes no spurious retry")
    }
}

// MARK: - Whose finish it is (D-137)

/// The other half of D-108. A finish belongs to ONE post, and iOS says which: taken for the
/// line in progress when it was an earlier one's, it made the queue post again a line
/// VoiceOver was in the middle of saying.
extension AnnouncementRetryTests {

    private func queue(_ spoken: @escaping (String) -> Void) -> AnnouncementQueue {
        let q = AnnouncementQueue()
        q.voiceOverOverride = true
        q.retryDelay = 0.02
        q.interAnnouncementGap = 0.01
        q.synthesisObserver = spoken
        return q
    }
    private func finish(_ text: String?, _ ok: Bool?) { AnnouncementQueue.voiceOverFinished(text, wasSuccessful: ok) }
    private func pause(_ seconds: Double) async throws { try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }

    /// The chain of the phone's trace: iOS still owes the finish of the last amount when the
    /// line is posted, and delivers it then. The line is said once.
    func testAFinishOfAnAmountDoesNotRepeatTheLineThatCutIt() async throws {
        var spoken: [String] = []; var completed = 0
        let q = queue { spoken.append($0) }
        for amount in ["195 fiches", "245 fiches", "345 fiches"] { q.announceLiveValue(amount) }
        AnnouncementQueue.forgetLiveValueWait()
        q.enqueue("giocatore 1 chiama", priority: .high) { completed += 1 }
        finish("195 fiches", false); finish("245 fiches", false); finish("345 fiches", false)
        try await pause(0.45)
        XCTAssertEqual(spoken.filter { $0 == "giocatore 1 chiama" }.count, 1, "said once: none of those finishes was its own")
        XCTAssertEqual(completed, 0, "and still being said")
        finish("giocatore 1 chiama", true)
        XCTAssertEqual(completed, 1)
    }

    /// D-108 stands: VoiceOver turning the line itself down is still cured by a re-post.
    func testALinesOwnRefusalStillRePostsIt() async throws {
        var spoken: [String] = []
        let q = queue { spoken.append($0) }
        q.enqueue("Il banco: 18. Perdi 2000.", priority: .high)
        finish("Il banco: 18. Perdi 2000.", false)
        try await pause(0.08)
        XCTAssertEqual(spoken.count, 2)
    }

    /// A finish that names nothing, or words nobody posted, is the line in progress's, as it
    /// always was: better twice than never.
    func testAnUnnamedOrUnknownFinishIsTreatedAsBefore() async throws {
        for named in [nil, "parole di un altro"] as [String?] {
            AnnouncementQueue.forgetLandings()
            var spoken: [String] = []
            let q = queue { spoken.append($0) }
            q.enqueue("a te la parola", priority: .high)
            finish(named, false)
            try await pause(0.08)
            XCTAssertEqual(spoken.count, 2, "named: \(named ?? "nothing")")
        }
    }

    /// Two tables' queues at once: each finish goes to the queue whose line it names.
    func testAFinishGoesToTheQueueThatPostedIt() async throws {
        var left: [String] = []; var entered: [String] = []; var leftDone = 0
        let leaving = queue { left.append($0) }
        let arriving = queue { entered.append($0) }
        leaving.enqueue("ha vinto Il Novizio con doppia coppia", priority: .medium) { leftDone += 1 }
        arriving.enqueue("le tue quattro carte: nove e sei di picche", priority: .high)
        finish("ha vinto Il Novizio con doppia coppia", false)
        try await pause(0.08)
        XCTAssertEqual(leftDone, 1, "the line that was cut is closed in its own queue")
        XCTAssertEqual(entered.count, 1, "and the player's cards are not posted over themselves")
    }

    /// The same words posted twice, the first closed by its cap with its finish still owed:
    /// finishes come in the order of the posts, so the first is the first post's.
    func testTheSameWordsAreToldApartByTheirOrder() async throws {
        var spoken: [String] = []
        let q = queue { spoken.append($0) }
        q.enqueue("Carta.", priority: .high)
        q.announcementFinished(wasSuccessful: nil)          // refused at once: posted again…
        try await pause(0.08)
        XCTAssertEqual(spoken.count, 2)
        finish("Carta.", false)                             // …and this is the FIRST post's finish
        try await pause(0.08)
        XCTAssertEqual(spoken.count, 2, "the second is being said")
        finish("Carta.", true)
    }

    /// A finish that never came is not waited for: once a later post has had its own, the old
    /// entry is gone, and cannot take the refusal of the same words said again.
    func testAFinishThatNeverCameTakesNobodyElses() async throws {
        var spoken: [String] = []
        let q = queue { spoken.append($0) }
        q.enqueue("sì", priority: .medium)
        q.announcementFinished(wasSuccessful: nil)          // closed by its cap: no finish ever comes
        try await pause(0.05)
        q.enqueue("Carta.", priority: .medium)
        try await pause(0.45)
        finish("Carta.", true)
        try await pause(0.05)
        q.enqueue("sì", priority: .high)
        finish("sì", false)                                 // its own refusal, not the old post's
        try await pause(0.08)
        XCTAssertEqual(spoken, ["sì", "Carta.", "sì", "sì"])
    }

    /// Heard for more than half, twice: it has been said, whatever iOS reports.
    func testALineHeardForHalfTwiceIsNotSaidAThirdTime() async throws {
        var spoken: [String] = []; var completed = 0
        let q = queue { spoken.append($0) }
        q.enqueue("sì", priority: .high) { completed += 1 }      // estimate 0.64 s: half is 0.32
        for hearing in 1...2 {
            try await pause(0.45)
            finish("sì", false)
            try await pause(0.08)
            XCTAssertEqual(spoken.count, 2, "after hearing \(hearing)")
        }
        XCTAssertEqual(completed, 1)
    }
}
