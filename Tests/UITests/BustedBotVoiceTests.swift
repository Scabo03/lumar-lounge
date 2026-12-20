import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio

/// A busted bot must go acoustically silent (D-058). The reported bug: the novice's
/// reaction kept firing in hands AFTER its elimination, because the selector compared
/// against a session-start snapshot — and `handEnded.chips` still lists a busted seat (at
/// 0) while `handBegan.seats` does not. The hand-end reactions now live in `BotColour`
/// (D-133), which keeps the rule: only the seats of the current hand are ever voiced.
@MainActor
final class BustedBotVoiceTests: XCTestCase {

    private let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]

    func testBustedNoviceEmitsNoReactionInLaterHands() {
        let c = BotColour(heroSeatID: 0, characters: characters, seed: 7, voices: .fixture, odds: .always)
        c.handBegan(seats: [(0, 1000), (1, 20), (2, 1000), (3, 1000)])
        _ = c.handEnded(chips: [0: 1020, 1: 0, 2: 1000, 3: 1000])        // the novice busts here
        var after = 0
        for _ in 2...12 {
            c.handBegan(seats: [(0, 1000), (2, 1000), (3, 1000)])
            if c.handEnded(chips: [0: 1000, 1: 0, 2: 1000, 3: 1000]) != nil { after += 1 }
        }
        XCTAssertEqual(after, 0, "a busted novice reacts in later hands (D-058)")
    }

    func testActiveNoviceStillReactsToLosingHands() {
        let c = BotColour(heroSeatID: 0, characters: characters, seed: 7, voices: .fixture, odds: .standard)
        var reactions = 0
        for _ in 1...60 {
            c.handBegan(seats: [(0, 1000), (1, 500), (2, 1000), (3, 1000)])
            if c.handEnded(chips: [0: 1050, 1: 450, 2: 1000, 3: 1000]) != nil { reactions += 1 }
        }
        XCTAssertGreaterThan(reactions, 0, "an active novice still reacts (no over-filtering)")
    }
}
