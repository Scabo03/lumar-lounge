// MachiavelliTurnTests.swift
// =====================================================================
// What the Machiavelli table shows and says when the turn is NOT the player's
// (D-119).

import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio

@MainActor
final class MachiavelliTurnTests: XCTestCase {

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
    /// is being spoken. Every line before it is let through at once.
    private func drawAndHearTheOpponent(_ model: MachiavelliTableViewModel, said: @escaping () -> [String]) async -> String? {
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
        guard await wait(40, for: { said().count > before }) else { XCTFail("the opponent's move was never announced"); return nil }
        return said().last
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
            for key in ["machiavelli.blocked.turn", "machiavelli.blocked.turn.of", "machiavelli.draw.blocked"] {
                let text = try XCTUnwrap(strings[key], "\(language): missing \(key)")
                for advice in ["conviene", "dovresti", "devi", "should", "you must"] {
                    XCTAssertFalse(text.lowercased().contains(advice), "\(key) advises: \(text)")
                }
            }
        }
    }
}
