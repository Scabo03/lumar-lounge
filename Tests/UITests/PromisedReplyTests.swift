// PromisedReplyTests.swift
// =====================================================================
// D-120 — the first thing an opponent does after the player's own action always
// arrives, and nothing else about the chatter changes.
//
// The bench found that line dying once per session at every poker table. It is LOW,
// and LOW is never re-posted — by design, because re-posting it all once made the
// player hear "giocatore 1 passa" eleven times (D-108). So the promise is made to ONE
// line per player action, by the map, which is the authority on priority (D-094).

import XCTest
@testable import UI
import GameWorld
import GameEngine

final class PromisedReplyTests: XCTestCase {

    // MARK: - Once per player action

    func testOnlyTheFirstOpponentActionAfterThePlayersOwnIsTheAnswer() {
        var watch = ReplyWatch()
        XCTAssertFalse(watch.opponentActed(), "before the player has acted nobody is answering them")
        watch.playerActed()
        XCTAssertTrue(watch.opponentActed(), "the first opponent after the player answers them")
        XCTAssertFalse(watch.opponentActed(), "the second one does not")
        XCTAssertFalse(watch.opponentActed())
        watch.playerActed()
        XCTAssertTrue(watch.opponentActed(), "a new player action opens a new question")
    }

    func testANewHandClosesTheQuestion() {
        var watch = ReplyWatch()
        watch.playerActed()
        watch.handBegan()
        XCTAssertFalse(watch.opponentActed(), "the next hand's first action answers nothing the player did")
    }

    // MARK: - The map promises that one line, at every poker table

    func testTheAnswerIsHighAndTheRestOfTheChatterStaysWhereItWas() {
        let texas = SynthLine.opponentAction(seat: 1, action: .called(amount: 20, isAllIn: false))
        XCTAssertEqual(SpeechMap.priority(for: texas, answeringThePlayer: true), .high)
        XCTAssertEqual(SpeechMap.priority(for: texas, answeringThePlayer: false), .low)
        XCTAssertEqual(SpeechMap.priority(for: texas), .low)

        let omaha = OmahaSynthLine.opponentAction(seat: 1, action: .called(amount: 20, isAllIn: false))
        XCTAssertEqual(OmahaSpeechMap.priority(for: omaha, answeringThePlayer: true), .high)
        XCTAssertEqual(OmahaSpeechMap.priority(for: omaha, answeringThePlayer: false), .low)

        let stud = StudSynthLine.opponentAction(who: "lo Studente", action: .called(amount: 20, isAllIn: false))
        XCTAssertEqual(StudSpeechMap.priority(for: stud, answeringThePlayer: true), .high)
        XCTAssertEqual(StudSpeechMap.priority(for: stud, answeringThePlayer: false), .low)

        let draw = DrawSynthLine.opponentAction(seat: 1, action: .called(amount: 20, isAllIn: false))
        XCTAssertEqual(DrawSpeechMap.priority(for: draw, answeringThePlayer: true), .high)
        XCTAssertEqual(DrawSpeechMap.priority(for: draw, answeringThePlayer: false), .medium)
    }

    /// The promise is about an opponent's ACTION. Any other line keeps its own rank even
    /// while an answer is awaited — the board does not become unmissable by accident.
    func testNoOtherLineIsPromotedWhileAnAnswerIsAwaited() {
        let board = SynthLine.communityCards([Card(.ace, .spades)])
        XCTAssertEqual(SpeechMap.priority(for: board, answeringThePlayer: true), .medium)
        let other = SynthLine.otherWon(who: "giocatore 1", category: nil, bestFive: nil)
        XCTAssertEqual(SpeechMap.priority(for: other, answeringThePlayer: true), .medium)
    }

    /// An all-in keeps the rank it has always had at these two tables; it used to be
    /// pinned at the call site, where the map could not see it (D-094).
    func testAnAllInStillOutranksTheChatter() {
        XCTAssertEqual(SpeechMap.priority(for: .opponentAction(seat: 2, action: .bet(to: 500, amount: 500, isAllIn: true))), .medium)
        XCTAssertEqual(OmahaSpeechMap.priority(for: .opponentAction(seat: 2, action: .bet(to: 500, amount: 500, isAllIn: true))), .medium)
    }

    /// At Machiavelli an opponent's move is not chatter: one per opponent per turn, and
    /// the turn comes back only once it has been said.
    func testAnOpponentsMoveAtMachiavelliIsPromised() {
        XCTAssertEqual(MachiavelliSpeechMap.opponentMovePriority, .high)
    }

    // MARK: - The promise survives an explanation

    /// A blocked button explaining itself has the voice until it is over, and VoiceOver
    /// discards whatever is posted meanwhile. So the opponent's move it cut comes back AFTER
    /// it. Posted again on top of it, the line used up its six attempts at zero seconds each
    /// and was never said — seen on the bench.
    @MainActor
    func testALineCutByAnExplanationComesBackAfterIt() async {
        AnnouncementQueue.forgetLandings()
        defer { AnnouncementQueue.forgetLandings() }
        let queue = AnnouncementQueue()
        queue.voiceOverOverride = true
        queue.retryDelay = 0.02
        queue.interAnnouncementGap = 0.01
        var spoken: [String] = []
        queue.synthesisObserver = { spoken.append($0) }
        func sleep(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1e9)) }

        queue.enqueue("lo Studente pesca dal tallone.", priority: .high)
        await sleep(0.1)
        queue.announceLiveValue("No.")                        // 0.89 s with its margin
        queue.announcementFinished(wasSuccessful: false)      // and the opponent's move is cut
        await sleep(0.5)
        XCTAssertEqual(spoken, ["lo Studente pesca dal tallone.", "No."], "the line came back over the explanation")
        for _ in 0..<150 where spoken.count < 3 { await sleep(0.01) }
        XCTAssertEqual(spoken, ["lo Studente pesca dal tallone.", "No.", "lo Studente pesca dal tallone."],
                       "the line the explanation cut must come back")
    }
}
