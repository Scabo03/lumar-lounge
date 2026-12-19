// ChannelBudgetTests.swift
// =====================================================================
// What the spoken-channel budget drops, and what it never does.
//
// D-108 — it must drop the GLOBALLY lowest item. From the Phase-3 device trace: at
// the flop, the board content (MEDIUM) was dropped while two chatter lines (LOW)
// sat safely in the downstream queue — so the player heard "giocatore 2 passa" but
// not the flop. The budget was MEASURED across both stages (conductor + queue,
// D-085) but ENFORCED per-stage. Now the lower of the two stages' lowest droppable
// is dropped, so chatter always yields to the board.
//
// D-117 — it sheds a BACKLOG, and a line nobody is ahead of is not one. The
// end-to-end bench found the budget dropping a long line the instant it arrived,
// on an EMPTY channel, because the line's own estimate was above six seconds:
// "ha vinto lo Studente con doppia coppia, otto e sette, kicker fante".

import XCTest
@testable import UI
import Audio

@MainActor
final class ChannelBudgetTests: XCTestCase {

    /// VoiceOver is one, so what it is busy with is shared by every queue (D-122): a test
    /// that ran before this one, in the same process, may have left a landing on its way.
    override func setUp() async throws { AnnouncementQueue.forgetLandings() }

    /// A channel whose lines accumulate instead of being spoken at once, with every
    /// drop — from either stage — written down.
    @MainActor private final class Channel {
        let audio = RecordingAudioService()
        let queue = AnnouncementQueue()
        let conductor: SpeechConductor
        private(set) var drops: [(text: String, priority: AnnouncementPriority)] = []

        init() {
            conductor = SpeechConductor(audio: audio, queue: queue)
            queue.voiceOverOverride = true
            queue.dropObserver = { [weak self] text, priority in self?.drops.append((text, priority)) }
            conductor.dropObserver = { [weak self] text, priority in self?.drops.append((text, priority)) }
        }
        func dropped(_ fragment: String) -> Bool { drops.contains { $0.text.contains(fragment) } }
    }

    /// The lines the bench found missing, as the app renders them in Italian. Each one's
    /// own estimate is above the budget once its croupier clip is added.
    private let whoWon = "ha vinto lo Studente con doppia coppia, otto e sette, kicker fante"
    private let theMeld = "lo Studente rimaneggia il tavolo e cala scala di picche dal due al quattro, tris di re."

    // MARK: - The lowest of both stages yields first (D-108)

    func testChatterInTheQueueIsDroppedBeforeTheBoardAtTheConductor() {
        let channel = Channel()

        // The queue is full of LOW opponent chatter (first speaking, rest waiting).
        channel.queue.enqueue("giocatore 2 passa", priority: .low)
        channel.queue.enqueue("giocatore 1 passa", priority: .low)
        channel.queue.enqueue("giocatore 3 foulda", priority: .low)

        // The flop lands: MEDIUM board content, pushing the backlog over budget.
        channel.conductor.say(lead: nil, synthesis: "nove di quadri, otto di picche, asso di picche",
                              priority: .medium, reason: "flop")

        XCTAssertTrue(channel.dropped("giocatore"), "chatter (low) is dropped from the queue to make room")
        XCTAssertFalse(channel.dropped("nove di quadri"),
                       "the just-landed board (medium) is NOT dropped in favour of chatter")
    }

    func testAllHighNothingIsDropped() {
        let channel = Channel()
        // Several long HIGH lines: over budget, but high is never dropped (D-085 invariant).
        for i in 0..<5 {
            channel.conductor.say(lead: nil, synthesis: "riga alta molto lunga numero \(i) con parecchie parole",
                                  priority: .high, reason: "high")
        }
        XCTAssertTrue(channel.drops.isEmpty,
                      "high-priority lines are never dropped, however saturated the channel")
    }

    // MARK: - The only line owed is never dropped (D-117)

    /// THE defect: a line longer than the whole budget, handed to an empty channel.
    func testALineLongerThanTheBudgetIsSaidWhenNothingElseIs() async {
        for (text, priority) in [(whoWon, AnnouncementPriority.medium), (theMeld, .medium), (whoWon, .low)] {
            let channel = Channel()
            channel.audio.durations[SoundCatalog.voPotAwarded.rawValue] = 2.69
            var spoken: [String] = []
            channel.queue.synthesisObserver = { spoken.append($0) }

            channel.conductor.say(lead: SoundCatalog.voPotAwarded, synthesis: text, priority: priority, reason: "pot")

            XCTAssertGreaterThan(channel.conductor.channelRemaining, SpeechConductor.channelBudget,
                                 "the line must really be above the budget, or this proves nothing")
            XCTAssertTrue(channel.drops.isEmpty, "\(priority) «\(text)» was dropped with nothing else to say")
            for _ in 0..<100 where spoken.isEmpty { try? await Task.sleep(nanoseconds: 5_000_000) }
            XCTAssertEqual(spoken, [text], "and it must reach the queue whole")
        }
    }

    /// The same line arriving while another is finishing: it is the only one WAITING, so
    /// dropping it would still make room for nothing.
    func testALoneLineWaitingBehindAnotherIsNotDroppedForBeingLong() {
        let channel = Channel()
        channel.queue.enqueue("giocatore 1 chiama", priority: .low)      // being spoken
        channel.conductor.say(lead: nil, synthesis: whoWon + ", " + theMeld, priority: .medium, reason: "pot")
        XCTAssertGreaterThan(channel.conductor.backlog, SpeechConductor.channelBudget)
        XCTAssertTrue(channel.drops.isEmpty, "a single waiting line is not a backlog: \(channel.drops)")
    }

    /// A long line followed at once by others: it goes out, and what follows has the
    /// budget to itself — the long line is not charged to the lines behind it.
    func testLinesBehindALongOneAreNotChargedForIt() {
        let channel = Channel()
        channel.audio.durations[SoundCatalog.voPotAwarded.rawValue] = 2.69
        channel.conductor.say(lead: SoundCatalog.voPotAwarded, synthesis: whoWon, priority: .medium, reason: "pot")
        // What really follows a pot for a player who is only watching: the next hand's
        // call and their own role, two clips, while the pot's clip is still playing.
        channel.conductor.say(lead: SoundCatalog.voHandStart, priority: .medium, reason: "hand-start")
        channel.conductor.say(lead: SoundCatalog.voBlindSmall, priority: .medium, reason: "role")
        XCTAssertTrue(channel.drops.isEmpty, "two short lines behind a long one are no backlog: \(channel.drops)")
    }

    /// …and when what follows IS a burst, the budget does its original job (D-085): low
    /// yields, then medium, oldest first; the long line and the high one stay.
    func testABurstBehindALongLineIsStillShedFromTheBottom() {
        let channel = Channel()
        channel.audio.durations[SoundCatalog.voPotAwarded.rawValue] = 2.69
        channel.conductor.say(lead: SoundCatalog.voPotAwarded, synthesis: whoWon, priority: .medium, reason: "pot")
        for i in 1...6 {
            channel.conductor.say(lead: nil, synthesis: "giocatore \(i) rilancia a \(i * 100)", priority: .low, reason: "opp-action")
        }
        channel.conductor.say(lead: nil, synthesis: "nove di quadri, otto di picche, asso di picche", priority: .medium, reason: "flop")
        channel.conductor.say(lead: nil, synthesis: "le tue carte: asso di picche, re di cuori", priority: .high, reason: "hero-cards")

        XCTAssertFalse(channel.drops.isEmpty, "a real burst must be shed")
        XCTAssertFalse(channel.dropped("ha vinto"), "the line in flight is never dropped")
        XCTAssertFalse(channel.drops.contains { $0.priority == .high }, "nor is a high one")
        XCTAssertTrue(channel.drops.first?.text.contains("giocatore 1") == true,
                      "the stalest chatter goes first: \(channel.drops)")
        if let board = channel.drops.firstIndex(where: { $0.text.contains("nove di quadri") }) {
            XCTAssertEqual(channel.drops[..<board].filter { $0.priority == .low }.count, 6,
                           "the board yields only after every line of chatter has")
        }
        XCTAssertLessThanOrEqual(channel.conductor.backlog, SpeechConductor.channelBudget,
                                 "what waits is held inside the budget")
    }

    /// The queue's line that is only waiting out the settle gap between two
    /// announcements is the channel's head: it is about to be said, so it is not the
    /// one that makes room.
    func testTheLineAboutToBePostedIsTheHeadToo() async {
        let channel = Channel()
        channel.queue.interAnnouncementGap = 5       // hold the gap open
        channel.queue.enqueue("giocatore 1 chiama", priority: .high)
        channel.queue.enqueue(theMeld, priority: .low)
        try? await Task.sleep(nanoseconds: 450_000_000)
        channel.queue.announcementFinished(wasSuccessful: true)      // …and now it is the gap
        channel.conductor.say(lead: nil, synthesis: whoWon, priority: .medium, reason: "pot")
        channel.conductor.say(lead: nil, synthesis: whoWon, priority: .medium, reason: "pot")
        XCTAssertFalse(channel.dropped("rimaneggia"), "the next line was dropped just before being said")
    }
}
