// LandingIsSpeechTests.swift
// =====================================================================
// D-122 — VoiceOver reading the element the app has just moved its cursor to is the
// third voice of the spoken channel, and it has its turn like the other two.
//
// Under `swift test` there is no VoiceOver, so the two facts that drive the rule are
// supplied by hand: the app asks for a landing (`landingAsked`) and the cursor arrives
// on an element (`cursorArrived(on:)`) — exactly what the system notification reports.

import XCTest
@testable import UI
import Audio

@MainActor
final class LandingIsSpeechTests: XCTestCase {

    override func setUp() async throws { AnnouncementQueue.forgetLandings() }
    override func tearDown() async throws { AnnouncementQueue.forgetLandings() }

    private func makeQueue() -> (AnnouncementQueue, () -> [String]) {
        let queue = AnnouncementQueue()
        queue.voiceOverOverride = true
        queue.retryDelay = 0.02
        queue.interAnnouncementGap = 0.01
        var spoken: [String] = []
        queue.synthesisObserver = { spoken.append($0) }
        return (queue, { spoken })
    }
    private func sleep(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1e9)) }
    private func wait(_ seconds: Double, for condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while !condition() {
            if Date() > deadline { return false }
            await sleep(0.005)
        }
        return true
    }

    // MARK: - The rule

    /// The defect and its cure in one: a line posted a tenth of a second after a landing is
    /// asked for used to start at once and be cut when the cursor arrived. It waits — for
    /// the arrival, then for the reading — and is said whole.
    func testALineWaitsForTheLandingToBeRead() async {
        let (queue, spoken) = makeQueue()
        AnnouncementQueue.landingAsked()
        queue.enqueue("tutti versano l'ante", priority: .medium)
        await sleep(0.2)
        XCTAssertEqual(spoken(), [], "posted before the cursor had even arrived")
        XCTAssertFalse(queue.isQuiet, "a line that waits still counts: the game must wait with it")

        AnnouncementQueue.cursorArrived(on: "eco")      // a short element: 0.89 s with its margin
        await sleep(0.4)
        XCTAssertEqual(spoken(), [], "posted while the element was being read")
        let said = await wait(1.5) { spoken() == ["tutti versano l'ante"] }
        XCTAssertTrue(said, "once the element has been read the line must go out")
    }

    /// Nothing changes for a channel with no landing in play: the post is immediate and
    /// synchronous, as it has always been (D-116: an `await` more would move the rhythm).
    func testWithNoLandingInPlayNothingWaits() {
        let (queue, spoken) = makeQueue()
        queue.enqueue("giocatore 1 chiama", priority: .low)
        XCTAssertEqual(spoken(), ["giocatore 1 chiama"])
    }

    /// The PLAYER moving the cursor holds nothing up: it is theirs to move (D-108 stands).
    func testThePlayersOwnMovesHoldNothingUp() {
        let (queue, spoken) = makeQueue()
        AnnouncementQueue.cursorArrived(on: "le tue carte: asso di picche, re di cuori")
        queue.enqueue("giocatore 1 chiama", priority: .low)
        XCTAssertEqual(spoken(), ["giocatore 1 chiama"])
    }

    /// With VoiceOver off nobody reads the element, so there is nothing to wait for: the
    /// player who is only watching is not slowed down (D-097).
    func testWithVoiceOverOffALandingHoldsNothingUp() {
        let (queue, spoken) = makeQueue()
        queue.voiceOverOverride = false
        AnnouncementQueue.landingAsked()
        queue.enqueue("giocatore 1 chiama", priority: .low)
        XCTAssertEqual(spoken(), ["giocatore 1 chiama"])
        XCTAssertEqual(queue.estimatedRemaining, 0)
    }

    // MARK: - The edges the probe showed

    /// A landing can arrive LATE — the wager confirmed the instant the box opens, two
    /// landings back to back. The line waits for the real arrival, not for a guess.
    func testALateLandingIsStillWaitedFor() async {
        let (queue, spoken) = makeQueue()
        AnnouncementQueue.landingAsked()
        await sleep(0.1)
        AnnouncementQueue.landingAsked()                 // the box closed: the hand is claimed
        queue.enqueue("Banco: fante.", priority: .high)
        await sleep(1.2)                                 // later than it ever arrives in practice
        XCTAssertEqual(spoken(), [])
        AnnouncementQueue.cursorArrived(on: "eco")
        await sleep(0.4)
        XCTAssertEqual(spoken(), [], "the late reading was cut by the line it came before")
        let said = await wait(1.5) { !spoken().isEmpty }
        XCTAssertTrue(said)
    }

    /// The cursor was already there, so it never arrives: the wait has a ceiling (D-056).
    func testALandingThatNeverArrivesDoesNotHoldTheChannelForEver() async {
        let (queue, spoken) = makeQueue()
        let cap = AnnouncementQueue.landingArrivalCap
        AnnouncementQueue.landingArrivalCap = 0.25
        defer { AnnouncementQueue.landingArrivalCap = cap }
        AnnouncementQueue.landingAsked()
        queue.enqueue("Esce il 12, rosso.", priority: .high)
        let said = await wait(2) { !spoken().isEmpty }
        XCTAssertTrue(said, "a landing that never comes froze the channel")
    }

    /// A landing that never came is over once its time is up: the player's next move, however
    /// much later, is the player's, and holds nothing up.
    func testALandingThatExpiredDoesNotClaimThePlayersNextMove() async {
        let (queue, spoken) = makeQueue()
        let cap = AnnouncementQueue.landingArrivalCap
        AnnouncementQueue.landingArrivalCap = 0.1
        defer { AnnouncementQueue.landingArrivalCap = cap }
        AnnouncementQueue.landingAsked()                      // the cursor was already there
        await sleep(0.2)
        AnnouncementQueue.cursorArrived(on: "Stand, pulsante, un'etichetta piuttosto lunga")
        queue.enqueue("Il banco sballa con 22. Vinci 20.", priority: .high)
        XCTAssertEqual(spoken(), ["Il banco sballa con 22. Vinci 20."], "a line waited for a move the player made")
    }

    /// …and so does a cursor that keeps moving: one line is never held beyond the ceiling.
    func testACursorThatKeepsMovingDoesNotHoldALineForEver() async {
        let (queue, spoken) = makeQueue()
        let cap = AnnouncementQueue.longestHold
        AnnouncementQueue.longestHold = 0.5
        defer { AnnouncementQueue.longestHold = cap }
        AnnouncementQueue.landingAsked()
        queue.enqueue("giocatore 1 chiama", priority: .high)
        for _ in 0..<12 where spoken().isEmpty { AnnouncementQueue.cursorArrived(on: "un altro elemento"); await sleep(0.1) }
        XCTAssertFalse(spoken().isEmpty, "a moving cursor froze the channel")
    }

    /// The reading is an estimate. Where it falls short VoiceOver discards the line at zero
    /// seconds — and a lesser line, which is never re-posted otherwise, must not be lost to
    /// our own arithmetic.
    func testALesserLineHeldTooShortlyIsPostedAgain() async {
        let (queue, spoken) = makeQueue()
        AnnouncementQueue.landingAsked()
        queue.enqueue("Hai in mano 13 carte.", priority: .medium)
        AnnouncementQueue.cursorArrived(on: "eco")
        _ = await wait(2) { spoken().count == 1 }
        queue.announcementFinished(wasSuccessful: false)     // discarded at once: still reading
        let again = await wait(1) { spoken().count == 2 }
        XCTAssertTrue(again, "the first line of the table was lost")
    }

    /// Chatter that waited for nothing is still not re-posted: the exception is one line
    /// per landing, not the obsessive repetition of D-108.
    func testChatterWithNoLandingIsStillNotRepeated() async {
        let (queue, spoken) = makeQueue()
        queue.enqueue("giocatore 1 passa", priority: .low)
        queue.announcementFinished(wasSuccessful: false)
        await sleep(0.1)
        XCTAssertEqual(spoken().count, 1)
    }

    /// A held line cut short AFTER it began was heard in part, and something else the
    /// player did has the voice: it is not repeated either.
    func testAHeldLineCutAfterItBeganIsNotRepeated() async {
        let (queue, spoken) = makeQueue()
        AnnouncementQueue.landingAsked()
        queue.enqueue("Hai in mano 13 carte.", priority: .medium)
        AnnouncementQueue.cursorArrived(on: "eco")
        _ = await wait(2) { spoken().count == 1 }
        await sleep(0.5)
        queue.announcementFinished(wasSuccessful: false)
        await sleep(0.1)
        XCTAssertEqual(spoken().count, 1)
    }

    // MARK: - The neighbours on the channel

    /// A croupier's clip does not overtake the line that is waiting for the landing.
    func testACroupierClipDoesNotOvertakeALineThatWaits() async {
        let (queue, spoken) = makeQueue()
        let audio = RecordingAudioService()
        let conductor = SpeechConductor(audio: audio, queue: queue)
        AnnouncementQueue.landingAsked()
        conductor.say(lead: nil, synthesis: "tutti versano l'ante", priority: .medium)
        await sleep(0.05)
        conductor.say(lead: SoundCatalog.voYourTurn, priority: .high)
        AnnouncementQueue.cursorArrived(on: "eco")
        await sleep(0.3)
        XCTAssertTrue(audio.log.isEmpty, "the clip played over the landing, ahead of the line")
        _ = await wait(2) { !spoken().isEmpty }
        await sleep(0.45)
        queue.announcementFinished(wasSuccessful: true)
        let played = await wait(1) { audio.log.map(\.id) == [SoundCatalog.voYourTurn] }
        XCTAssertTrue(played)
    }

    // MARK: - The croupier waits too (D-128)

    private func makeCroupier() -> (RecordingAudioService, AnnouncementQueue, SpeechConductor, () -> [String]) {
        let (queue, spoken) = makeQueue()
        let audio = RecordingAudioService()
        return (audio, queue, SpeechConductor(audio: audio, queue: queue), spoken)
    }

    /// Entering a poker table: the first clip used to start a tenth of a second after the
    /// landing was asked for, and VoiceOver read the stack over it. It waits like a line, and
    /// what follows it waits behind it: the landing, the clip, the line.
    func testAClipWaitsForTheLandingToBeRead() async {
        let (audio, queue, conductor, spoken) = makeCroupier()
        AnnouncementQueue.landingAsked()
        conductor.say(lead: SoundCatalog.voHandStart, synthesis: "le tue carte: asso di picche, re di cuori", priority: .high)
        await sleep(0.2)
        XCTAssertTrue(audio.log.isEmpty, "the clip started before the cursor had even arrived")
        XCTAssertFalse(conductor.isIdle, "a clip that waits still counts: the game must wait with it")
        XCTAssertGreaterThan(conductor.channelRemaining, 1.5 + AnnouncementQueue.speakTime("le tue carte: asso di picche, re di cuori"),
                             "what is owed must include the reading the clip waits for")
        AnnouncementQueue.cursorArrived(on: "eco")           // 0.89 s with its margin
        await sleep(0.4)
        XCTAssertTrue(audio.log.isEmpty, "the clip started while the element was being read")
        XCTAssertEqual(spoken(), [])
        let played = await wait(1.5) { audio.log.map(\.id) == [SoundCatalog.voHandStart] }
        XCTAssertTrue(played, "once the element has been read the clip must play")
        let said = await wait(1) { spoken().count == 1 }
        XCTAssertTrue(said, "and its line after it")
        _ = queue
    }

    /// A channel with no landing in play plays its clip as promptly as it always did.
    func testWithNoLandingInPlayAClipDoesNotWait() async {
        let (audio, _, conductor, _) = makeCroupier()
        AnnouncementQueue.cursorArrived(on: "una mossa del giocatore, che è sua")
        conductor.say(lead: SoundCatalog.voYourTurn, priority: .high)
        let played = await wait(0.1) { !audio.log.isEmpty }
        XCTAssertTrue(played)
    }

    /// Who only watches is not slowed down: with VoiceOver off nobody reads the element.
    func testWithVoiceOverOffAClipDoesNotWait() async {
        let (audio, queue, conductor, _) = makeCroupier()
        queue.voiceOverOverride = false
        AnnouncementQueue.landingAsked()
        conductor.say(lead: SoundCatalog.voYourTurn, priority: .high)
        let played = await wait(0.1) { !audio.log.isEmpty }
        XCTAssertTrue(played)
    }

    /// A landing that never arrives — the cursor was already there — has its ceiling here
    /// as well (D-056).
    func testALandingThatNeverArrivesDoesNotSilenceTheCroupier() async {
        let (audio, _, conductor, _) = makeCroupier()
        let cap = AnnouncementQueue.landingArrivalCap
        AnnouncementQueue.landingArrivalCap = 0.25
        defer { AnnouncementQueue.landingArrivalCap = cap }
        AnnouncementQueue.landingAsked()
        conductor.say(lead: SoundCatalog.voYourTurn, priority: .high)
        let played = await wait(2) { !audio.log.isEmpty }
        XCTAssertTrue(played, "a landing that never comes silenced the croupier")
    }

    /// The player stands up while the clip is waiting: the table is gone, and its croupier
    /// is not heard in the lobby.
    func testAClipThatWaitsDiesWithItsTable() async {
        let (queue, _) = makeQueue()
        let audio = RecordingAudioService()
        var conductor: SpeechConductor? = SpeechConductor(audio: audio, queue: queue)
        AnnouncementQueue.landingAsked()
        conductor?.say(lead: SoundCatalog.voHandStart, priority: .high)
        await sleep(0.1)
        conductor = nil
        AnnouncementQueue.forgetLandings()                   // the way is free: nothing holds it but the table
        await sleep(0.3)
        XCTAssertTrue(audio.log.isEmpty, "the croupier of a table that is gone was heard")
    }

    /// The wait is not backlog: it never makes the budget drop a line (D-117).
    func testAWaitForALandingNeverDropsALine() async {
        let (queue, _) = makeQueue()
        let conductor = SpeechConductor(audio: RecordingAudioService(), queue: queue)
        var drops = 0
        conductor.dropObserver = { _, _ in drops += 1 }
        queue.dropObserver = { _, _ in drops += 1 }
        AnnouncementQueue.landingAsked()
        conductor.say(lead: nil, synthesis: "tutti versano l'ante", priority: .medium)
        await sleep(0.05)
        conductor.say(lead: nil, synthesis: "nove di quadri, otto di picche, asso di picche", priority: .medium)
        XCTAssertEqual(drops, 0)
        XCTAssertGreaterThan(conductor.channelRemaining, conductor.backlog + 3,
                             "the adaptive wait must know about the landing, the budget must not")
    }
}
