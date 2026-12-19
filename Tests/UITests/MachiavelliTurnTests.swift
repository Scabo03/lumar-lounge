// MachiavelliTurnTests.swift
// =====================================================================
// What the Machiavelli table shows and says when the turn is NOT the player's
// (D-119), and the numbers it must never say before they are true.

import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio

@MainActor
final class MachiavelliTurnTests: XCTestCase {

    /// VoiceOver is one, so what it is busy with is shared by every queue (D-122): a test
    /// that ran before this one, in the same process, may have left a landing on its way.
    override func setUp() async throws { AnnouncementQueue.forgetLandings() }

    private func c(_ r: Rank, _ s: Suit) -> Card { Card(r, s) }

    private func dealt(_ hand: [Card]) -> MachiavelliTableState {
        let seats = [MachiavelliSeatSnapshot(seatID: 0, position: 0, handCount: hand.count),
                     MachiavelliSeatSnapshot(seatID: 1, position: 1, handCount: hand.count)]
        var state = MachiavelliTableState(heroSeatID: 0)
        for event: MachiavelliEventPayload in [
            .sessionBegan(seats: seats, handSize: hand.count),
            .handBegan(handNumber: 0, seats: seats, firstToActSeatID: 0, stockCount: 50),
            .privateHand(seatID: 0, cards: hand),
        ] { state = MachiavelliTableReducer.reduce(state, event) }
        return state
    }

    // MARK: - The hand never shows what it no longer holds

    /// The cards the player lays leave their hand at once. They used to stay in it —
    /// shown, and counted aloud — until the player's next turn, because nothing took
    /// them out when the table changed.
    func testLaidCardsLeaveTheHandAtOnce() {
        let run = [c(.five, .spades), c(.six, .spades), c(.seven, .spades)]
        var state = dealt(run + [c(.king, .hearts), c(.two, .clubs)])
        XCTAssertEqual(state.heroHand?.count, 5)
        state = MachiavelliTableReducer.reduce(
            state, .tableChanged(seatID: 0, table: [run], placed: run, rearrangedExisting: false))
        XCTAssertEqual(state.heroHand.map(Set.init), [c(.king, .hearts), c(.two, .clubs)])
    }

    /// Two decks: laying ONE of two identical cards leaves the other in the hand.
    func testLayingOneOfTwoIdenticalCardsKeepsTheOther() {
        let run = [c(.five, .spades), c(.six, .spades), c(.seven, .spades)]
        var state = dealt(run + [c(.five, .spades)])
        state = MachiavelliTableReducer.reduce(
            state, .tableChanged(seatID: 0, table: [run], placed: run, rearrangedExisting: false))
        XCTAssertEqual(state.heroHand, [c(.five, .spades)])
    }

    /// An opponent's meld takes nothing from the player's hand, even a card they hold too.
    func testAnOpponentsMeldLeavesTheHandAlone() {
        let run = [c(.five, .spades), c(.six, .spades), c(.seven, .spades)]
        var state = dealt(run)
        state = MachiavelliTableReducer.reduce(
            state, .tableChanged(seatID: 1, table: [run], placed: run, rearrangedExisting: false))
        XCTAssertEqual(state.heroHand?.count, 3)
    }

    // MARK: - A real match, driven from the outside

    /// A table played with a VoiceOver that does what the test says: lines are posted and
    /// stay "being spoken" until the test reports how they ended.
    private func table(seed: UInt64) -> MachiavelliTableViewModel {
        let store = UserDefaults(suiteName: "d119.\(UUID().uuidString)")!
        let model = MachiavelliTableViewModel(seed: seed, fastMode: true, audio: NullAudioService(),
                                              mode: AppVoiceOverMode(store: store), returnLabel: "back")
        model.announcements.voiceOverOverride = true
        model.announcements.retryDelay = 0.02
        model.announcements.interAnnouncementGap = 0.01
        return model
    }

    private func wait(_ seconds: Double, for condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while !condition() {
            if Date() > deadline { return false }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
        return true
    }

    /// Plays to the player's first turn, then draws, and returns the opponent's line as it
    /// is being spoken. Every line before it is let through at once — the player's own card,
    /// which comes first, included.
    private func drawAndHearTheOpponent(_ model: MachiavelliTableViewModel, said: @escaping () -> [String]) async -> String? {
        guard let card = await drawAndHearTheCard(model, said: said) else { return nil }
        XCTAssertTrue(card.hasPrefix("machiavelli.say.you.drew"), "expected the player's own card, heard \(card)")
        let before = said().count
        try? await Task.sleep(nanoseconds: 450_000_000)
        model.announcements.announcementFinished(wasSuccessful: true)
        guard await wait(40, for: { said().count > before }) else { XCTFail("the opponent's move was never announced"); return nil }
        return said().last
    }

    /// Plays to the player's first turn, then draws, and returns the first line said after
    /// the press, as it is being spoken.
    private func drawAndHearTheCard(_ model: MachiavelliTableViewModel, said: @escaping () -> [String]) async -> String? {
        let pump = Task { @MainActor in      // lets every line through until the player's turn
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 420_000_000)
                if !Task.isCancelled { model.announcements.announcementFinished(wasSuccessful: true) }
            }
        }
        let arrived = await wait(20) { model.decisionIsShown }
        pump.cancel()
        guard arrived else { XCTFail("the player's turn never came"); return nil }
        let before = said().count
        model.drawTurn()
        guard await wait(10, for: { said().count > before }) else { XCTFail("nothing was said after the draw"); return nil }
        return said()[before]
    }

    // MARK: - The card the player draws (D-126)

    /// The card is said first, it is said until it has been HEARD, and the opponent's turn
    /// is not even shown before that: the card, then the opponent's move.
    func testTheDrawnCardIsHeardBeforeTheOpponentPlays() async throws {
        let model = table(seed: 1_047_628_763)
        var said: [String] = []
        model.announcements.synthesisObserver = { said.append($0) }
        let run = Task { await model.run() }
        defer { run.cancel() }

        guard let card = await drawAndHearTheCard(model, said: { said }) else { return }
        XCTAssertTrue(card.hasPrefix("machiavelli.say.you.drew"), "expected the player's own card, heard \(card)")
        let drawn = said.count
        let hand = try XCTUnwrap(model.state.heroHand)
        XCTAssertEqual(hand.count, 14, "the card is in the hand as soon as it is named")

        // While it is being said the game stands still: the opponent has played (bots run at
        // code speed), and nothing of it is shown or said.
        try await Task.sleep(nanoseconds: 450_000_000)
        XCTAssertEqual(said.count, drawn, "something was said over the player's own card: \(said.suffix(2))")
        XCTAssertGreaterThan(model.undeliveredCount, 0, "the opponent's turn was presented before the card was heard")

        // VoiceOver drops it — it was still reading the button. It is posted again, and the
        // opponent still waits: this is what makes it a line the player never loses.
        model.announcements.announcementFinished(wasSuccessful: false)
        let reposted = await wait(2) { said.count > drawn }
        XCTAssertTrue(reposted, "a dropped card must be said again")
        XCTAssertEqual(said.last, card)

        try await Task.sleep(nanoseconds: 450_000_000)
        model.announcements.announcementFinished(wasSuccessful: true)
        let after = said.count
        let answered = await wait(40) { said.count > after }
        XCTAssertTrue(answered, "the opponent's move was never announced")
        XCTAssertTrue(said.last?.hasPrefix("machiavelli.say.opp") ?? false, "after the card comes the opponent's move, heard \(said.last ?? "")")
    }

    /// The line that ships, in both languages: the card in full, rendered like every other
    /// card at the table.
    func testTheDrawnCardIsNamedInFull() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        defer { UIStrings.override = nil }
        for (language, expected) in ["it": "Hai pescato: donna di cuori.", "en": "You drew the queen of hearts."] {
            let url = root.appendingPathComponent("Resources/\(language).lproj/Localizable.strings")
            UIStrings.override = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
            XCTAssertEqual(MachiavelliSpeechMap.youDrew(c(.queen, .hearts)), expected)
        }
    }

    /// THE DECISION of D-120: the turn comes back only once what the opponent did has been
    /// SAID. When the opponent merely drew, their turn lasted milliseconds, and a second
    /// activation of Draw a second and a half later drew a second card.
    func testTheTurnComesBackOnlyAfterTheOpponentsMoveHasBeenSaid() async throws {
        let model = table(seed: 1_047_628_763)
        var said: [String] = []
        model.announcements.synthesisObserver = { said.append($0) }
        let run = Task { await model.run() }
        defer { run.cancel() }

        guard let line = await drawAndHearTheOpponent(model, said: { said }) else { return }
        XCTAssertTrue(line.hasPrefix("machiavelli.say.opp"), "expected the opponent's move, heard \(line)")
        XCTAssertNil(model.workspace, "the turn came back while the opponent's move was still being said")

        // VoiceOver drops it — busy, or cut by something else. It is posted again, and
        // the turn still waits: a dropped line has told the player nothing.
        let posts = said.count
        model.announcements.announcementFinished(wasSuccessful: false)
        let reposted = await wait(2) { said.count > posts }
        XCTAssertTrue(reposted, "a dropped opponent's move must be posted again")
        XCTAssertEqual(said.last, line)
        XCTAssertNil(model.workspace, "the turn came back on a line nobody heard")

        // Said at last: now the turn is the player's.
        try await Task.sleep(nanoseconds: 450_000_000)
        model.announcements.announcementFinished(wasSuccessful: true)
        let handedBack = await wait(5) { model.workspace != nil }
        XCTAssertTrue(handedBack, "once the move has been said the turn must come back")
    }

    /// D-119: out of turn the three buttons are there, they say why they are blocked, and
    /// they never act.
    func testABlockedButtonExplainsItselfAndNeverActs() async throws {
        let model = table(seed: 1_047_628_763)
        var said: [String] = []
        model.announcements.synthesisObserver = { said.append($0) }

        // Before the match even starts there is no turn to take.
        XCTAssertEqual(model.notYourTurnReason, "machiavelli.blocked.turn")
        for press in [model.openBox, model.passTurn, model.drawTurn] { press() }
        XCTAssertEqual(said, Array(repeating: "machiavelli.blocked.turn", count: 3), "every blocked press is answered")
        XCTAssertNil(model.box, "a box must not open out of turn")

        AnnouncementQueue.forgetLandings()      // not what this test is about: do not wait them out
        said.removeAll()
        let run = Task { await model.run() }
        defer { run.cancel() }
        guard let line = await drawAndHearTheOpponent(model, said: { said }) else { return }
        XCTAssertFalse(line.isEmpty)

        // The opponent is playing: the reason names them, and a press changes nothing.
        XCTAssertEqual(model.notYourTurnReason, "machiavelli.blocked.turn.of")
        let hand = model.state.heroHand
        for press in [model.openBox, model.passTurn, model.drawTurn] { press() }
        XCTAssertEqual(said.suffix(3), Array(repeating: "machiavelli.blocked.turn.of", count: 3)[...])
        XCTAssertNil(model.box)
        XCTAssertNil(model.workspace)
        XCTAssertEqual(model.state.heroHand, hand, "a press out of turn must not draw a card")
    }

    /// On the player's own turn nothing is blocked but what the rules block.
    func testOnThePlayersTurnOnlyPassIsBlockedUntilSomethingIsLaid() async throws {
        let model = table(seed: 1_047_628_763)
        let run = Task { await model.run() }
        defer { run.cancel() }
        let pump = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 420_000_000)
                if !Task.isCancelled { model.announcements.announcementFinished(wasSuccessful: true) }
            }
        }
        defer { pump.cancel() }
        let arrived = await wait(20) { model.decisionIsShown }
        XCTAssertTrue(arrived, "the player's turn never came")
        XCTAssertNil(model.notYourTurnReason)
        XCTAssertNil(model.drawBlockedReason)
        XCTAssertEqual(model.passBlockedReason, "machiavelli.pass.blocked.nothing")
    }

    /// Every reason a blocked button can give exists in both languages, and describes.
    func testTheReasonsShipInBothLanguagesAndNeverAdvise() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for language in ["it", "en"] {
            let url = root.appendingPathComponent("Resources/\(language).lproj/Localizable.strings")
            let strings = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
            for key in ["machiavelli.blocked.turn", "machiavelli.blocked.turn.of", "machiavelli.draw.blocked",
                        "machiavelli.hand.header.undealt", "machiavelli.hand.header.a11y.undealt"] {
                let text = try XCTUnwrap(strings[key], "\(language): missing \(key)")
                for advice in ["conviene", "dovresti", "devi", "should", "you must"] {
                    XCTAssertFalse(text.lowercased().contains(advice), "\(key) advises: \(text)")
                }
            }
            // Before the deal there is no number to say — that is the whole point (D-121).
            XCTAssertFalse(strings["machiavelli.hand.header.a11y.undealt"]?.contains("%") ?? true)
        }
    }
}
