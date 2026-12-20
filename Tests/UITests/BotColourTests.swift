import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio

/// The opponents' colour at the poker tables (D-133): which sound, and above all when not.
/// The mechanism is proved with stand-in sounds (`BotVoices.fixture`); what the real
/// palettes contain is pinned in `BotColourPaletteTests`.
@MainActor
final class BotColourTests: XCTestCase {

    private let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
    private func seats(_ chips: Int = 1000) -> [(seatID: Int, chips: Int)] { (0...3).map { ($0, chips) } }

    private func colour(seed: UInt64 = 7, odds: BotColourOdds = .certain) -> BotColour {
        BotColour(heroSeatID: 0, characters: characters, seed: seed, voices: .fixture, odds: odds)
    }

    // MARK: - The rhythm: one per hand, then two silent hands

    func testAtMostOneSoundPerHandThenTwoSilentHands() {
        let c = colour()
        var heard: [Int] = []
        for hand in 1...9 {
            c.handBegan(seats: seats())
            var thisHand = 0
            for _ in 0..<6 {
                for seat in 1...3 where c.action(seat: seat, kind: .betOrRaise(amount: 20), answering: false) != nil { thisHand += 1 }
            }
            if c.handEnded(chips: [1: 1100, 2: 900, 3: 1000]) != nil { thisHand += 1 }
            XCTAssertLessThanOrEqual(thisHand, 1, "hand \(hand): more than one colour sound")
            if thisHand > 0 { heard.append(hand) }
        }
        XCTAssertEqual(heard, [1, 4, 7], "after a sound the table is silent for two hands")
    }

    // MARK: - When never

    func testNeverOnTheAnswerToThePlayer() {
        let c = colour()
        c.handBegan(seats: seats())
        XCTAssertNil(c.action(seat: 3, kind: .betOrRaise(amount: 40), answering: true), "the answer is a promised line (D-120)")
        XCTAssertNotNil(c.action(seat: 3, kind: .betOrRaise(amount: 40), answering: false))
    }

    func testNeverOnAnAllInNorAFoldNorForTheHero() {
        let c = colour()
        c.handBegan(seats: seats())
        XCTAssertNil(c.action(seat: 3, kind: .allIn(amount: 1000), answering: false), "the croupier speaks on an all-in")
        XCTAssertNil(c.action(seat: 2, kind: .fold, answering: false))
        let hero = BotColour(heroSeatID: 0, characters: [0: .aggressor], seed: 1, voices: .fixture, odds: .certain)
        hero.handBegan(seats: seats())
        XCTAssertNil(hero.action(seat: 0, kind: .betOrRaise(amount: 40), answering: false))
    }

    func testNeverWhenTheActionIsNotNarrated() {
        let c = colour()
        c.handBegan(seats: seats())
        XCTAssertNil(c.action(seat: 3, kind: .betOrRaise(amount: 40), answering: false, audible: false),
                     "fast-forward (D-087): nothing is said, so nothing is coloured")
    }

    func testNeverTheSameFileTwiceInARow() {
        let c = BotColour(heroSeatID: 0, characters: characters, seed: 3, voices: .fixture, odds: .always)
        var last: SoundID?
        for _ in 0..<40 {
            c.handBegan(seats: seats())
            for seat in 1...3 {
                guard let s = c.action(seat: seat, kind: .check, answering: false) else { continue }
                XCTAssertNotEqual(s, last, "the same file twice in a row")
                last = s
            }
        }
        XCTAssertNotNil(last)
    }

    /// A bot that busted is absent from later hands, so it is never voiced again, not even
    /// at the end of a hand whose chips still list it at zero (D-058).
    func testABustedBotIsNeverVoicedAgain() {
        let c = BotColour(heroSeatID: 0, characters: characters, seed: 5, voices: .fixture, odds: .always)
        c.handBegan(seats: [(0, 1000), (2, 1000), (3, 1000)])          // the novice (1) is gone
        XCTAssertNil(c.action(seat: 1, kind: .betOrRaise(amount: 20), answering: false))
        let reaction = c.handEnded(chips: [0: 1000, 1: 0, 2: 1000, 3: 1000])
        XCTAssertNil(reaction, "the busted novice reacted to a hand it did not play")
    }

    // MARK: - Moments

    func testABigCallIsTheNovicesNervousMoment() {
        let c = colour()
        c.handBegan(seats: seats())
        XCTAssertEqual(c.action(seat: 1, kind: .call(amount: 400), answering: false), SoundID("vob_test_novice_nervous"))
    }

    func testTheHandEndReactsToTheBotsOwnResult() {
        let won = colour()
        won.handBegan(seats: seats())
        XCTAssertEqual(won.handEnded(chips: [0: 900, 1: 1000, 2: 1000, 3: 1100]), SoundID("vob_test_aggressor_won"))
        let lost = colour()
        lost.handBegan(seats: seats())
        XCTAssertEqual(lost.handEnded(chips: [0: 1100, 1: 900, 2: 1000, 3: 1000]), SoundID("vob_test_novice_lost"))
        let even = colour()
        even.handBegan(seats: seats())
        XCTAssertNil(even.handEnded(chips: [0: 1000, 1: 1000, 2: 1000, 3: 1000]))
    }

    func testDeterministicGivenSeed() {
        func run(_ seed: UInt64) -> [String] {
            let c = BotColour(heroSeatID: 0, characters: characters, seed: seed, voices: .fixture, odds: .standard)
            var out: [String] = []
            for _ in 0..<200 {
                c.handBegan(seats: seats())
                for seat in 1...3 {
                    if let s = c.action(seat: seat, kind: .check, answering: false) { out.append(s.rawValue) }
                    if let s = c.action(seat: seat, kind: .betOrRaise(amount: 20), answering: false) { out.append(s.rawValue) }
                }
                if let s = c.handEnded(chips: [1: 900, 2: 1000, 3: 1100]) { out.append(s.rawValue) }
            }
            return out
        }
        XCTAssertEqual(run(11), run(11))
        XCTAssertFalse(run(11).isEmpty)
    }
}

/// The Machiavelli opponents' colour (D-133).
@MainActor
final class MachiavelliColourTests: XCTestCase {

    private func colour(_ odds: MachiavelliColourOdds = .always) -> MachiavelliColour {
        MachiavelliColour(heroSeatID: 0, characters: [1: .professor, 2: .student], seed: 3,
                          voices: .fixture, odds: odds)
    }

    func testTheProfessorsMasterstrokeIsARearrangement() {
        let c = colour()
        c.handBegan()
        XCTAssertNil(c.moved(seat: 1, placed: true, rearranged: false), "a plain meld is not his moment")
        XCTAssertEqual(c.moved(seat: 1, placed: true, rearranged: true), SoundID("vob_test_professor_shift"))
    }

    func testWhoClosedReactsAfterTheScoresOnly() {
        let c = colour()
        c.handBegan()
        c.wentOut(seat: 1)
        XCTAssertEqual(c.handEnded(), SoundID("vob_test_professor_out"))
        c.handBegan()
        c.wentOut(seat: 0)
        XCTAssertNil(c.handEnded(), "the player closing is not an opponent's moment")
    }

    func testTheShippingRhythmAllowsOneSoundPerHand() {
        let odds = MachiavelliColourOdds(chances: [.professor: [.rearranged: 1.0]], silentHandsAfter: 2)
        let two = MachiavelliVoices([.professor: [.rearranged: [SoundID("vob_test_a"), SoundID("vob_test_b")]]])
        let c = MachiavelliColour(heroSeatID: 0, characters: [1: .professor], seed: 3, voices: two, odds: odds)
        c.handBegan()
        let first = c.moved(seat: 1, placed: true, rearranged: true)
        XCTAssertNotNil(first)
        XCTAssertNil(c.moved(seat: 1, placed: true, rearranged: true), "one per hand")
        c.handBegan(); XCTAssertNil(c.moved(seat: 1, placed: true, rearranged: true))
        c.handBegan(); XCTAssertNil(c.moved(seat: 1, placed: true, rearranged: true))
        c.handBegan()
        let second = c.moved(seat: 1, placed: true, rearranged: true)
        XCTAssertNotNil(second, "after two silent hands")
        XCTAssertNotEqual(first, second, "never the same file twice in a row")
    }

    /// With ONE file, a character cannot repeat until another sound has played in between:
    /// the rule is "never the same file twice in a row", not "a character speaks again".
    func testASingleFileDoesNotRepeatOnItsOwn() {
        let odds = MachiavelliColourOdds(chances: [.professor: [.rearranged: 1.0]], silentHandsAfter: 2)
        let c = colour(odds)
        c.handBegan()
        XCTAssertNotNil(c.moved(seat: 1, placed: true, rearranged: true))
        for _ in 0..<6 {
            c.handBegan()
            XCTAssertNil(c.moved(seat: 1, placed: true, rearranged: true))
        }
    }
}
