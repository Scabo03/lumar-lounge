import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio

/// Tests for the authoritative Five-Card Draw event → speech mapping (D-044): each
/// event has a single responsible source, croupier fallbacks are declared for the
/// not-yet-produced mp3s, and rendering never yields an empty string.
final class DrawSpeechMapTests: XCTestCase {

    private let names = [0: "Tu", 1: "Il Novizio", 2: "Il Sasso", 3: "L'Aggressivo"]
    private func c(_ r: Rank, _ s: Suit) -> Card { Card(r, s) }

    func testAnteHasCroupierWithFallback() {
        let plan = DrawSpeechMap.plan(for: .handBegan(handNumber: 0, buttonPosition: 0, buttonSeatID: 0,
                                                      ante: 10, smallBet: 20, bigBet: 40, carriedPot: 0, seats: []),
                                      heroSeatID: 0, names: names)
        XCTAssertEqual(plan.croupier, SoundCatalog.voAnte)
        XCTAssertEqual(plan.croupierFallback, .ante)     // mp3 not produced yet (D-030)
    }

    func testHeroCardsAreSynthesisAndPrivate() {
        let mine = [c(.ace, .spades), c(.king, .spades), c(.two, .hearts), c(.seven, .clubs), c(.nine, .diamonds)]
        let heroPlan = DrawSpeechMap.plan(for: .privateCards(seatID: 0, cards: mine), heroSeatID: 0, names: names)
        XCTAssertEqual(heroPlan.synthesis, .heroCards(mine))
        // Another seat's private cards are not this hero's business → silent.
        let otherPlan = DrawSpeechMap.plan(for: .privateCards(seatID: 1, cards: mine), heroSeatID: 0, names: names)
        XCTAssertEqual(otherPlan, .silent)
    }

    func testOpponentActionAndDrawAreSynthesisedButHeroIsSilent() {
        let oppAct = DrawSpeechMap.plan(for: .playerActed(seatID: 2, action: .raised(amount: 40, isAllIn: false), round: .second),
                                        heroSeatID: 0, names: names)
        XCTAssertEqual(oppAct.synthesis, .opponentAction(seat: 2, action: .raised(amount: 40, isAllIn: false)))
        let heroAct = DrawSpeechMap.plan(for: .playerActed(seatID: 0, action: .raised(amount: 40, isAllIn: false), round: .second),
                                         heroSeatID: 0, names: names)
        XCTAssertEqual(heroAct, .silent)

        let oppDraw = DrawSpeechMap.plan(for: .playerDrew(seatID: 3, discardCount: 2), heroSeatID: 0, names: names)
        XCTAssertEqual(oppDraw.synthesis, .opponentDrew(seat: 3, count: 2))
        let heroDraw = DrawSpeechMap.plan(for: .playerDrew(seatID: 0, discardCount: 2), heroSeatID: 0, names: names)
        XCTAssertEqual(heroDraw, .silent)   // the hero drew it themselves; new cards are announced separately
    }

    func testPassAndOutAndDisqualificationHaveCroupierWithFallback() {
        let passed = DrawSpeechMap.plan(for: .passedIn(carriedPot: 40, consecutivePassed: 1), heroSeatID: 0, names: names)
        XCTAssertEqual(passed.croupier, SoundCatalog.voPassAndOut)
        XCTAssertEqual(passed.croupierFallback, .passedIn)

        // Disqualification: ONE spoken line — croupier + its fallback, NO separate
        // synthesis (which used to duplicate the fallback text, the repeat bug D-051).
        let dq = DrawSpeechMap.plan(for: .openersDisqualified(seatID: 3), heroSeatID: 0, names: names)
        XCTAssertEqual(dq.croupier, SoundCatalog.voOpenersDisqualified)
        XCTAssertEqual(dq.croupierFallback, .openersDisqualified(seat: 3))
        XCTAssertNil(dq.synthesis, "no synthesis: the fallback already carries the whole line")

        // The decisive-hand cue: croupier + "mano decisiva" fallback (D-053).
        let decisive = DrawSpeechMap.plan(for: .decisiveHandStarted(smallBet: 40, bigBet: 80, maxRaises: 5),
                                          heroSeatID: 0, names: names)
        XCTAssertEqual(decisive.croupier, SoundCatalog.voHighStakesDraw)
        XCTAssertEqual(decisive.croupierFallback, .decisiveHand)
        XCTAssertNil(decisive.synthesis)
    }

    /// A recorded phrase cannot know an amount or a seat (D-151): when the croupier's clip
    /// sounds, VoiceOver adds only what it could not say; when there is no file the fallback
    /// says the whole line — and never both, which would be the repeat of D-051.
    func testTheTwoCuesAClipCannotSayWholeAddOnlyWhatIsMissing() {
        let dq = DrawSpeechMap.plan(for: .openersDisqualified(seatID: 3), heroSeatID: 0, names: names)
        XCTAssertEqual(dq.afterClip, .disqualifiedWho(seat: 3))
        XCTAssertEqual(dq.synthesis(clipSounds: true), .disqualifiedWho(seat: 3))
        XCTAssertNil(dq.synthesis(clipSounds: false), "with no file the fallback is the whole line")

        let carried = DrawSpeechMap.carriedPotPlan(amount: 50)
        XCTAssertEqual(carried.croupier, SoundCatalog.voCarriedPot)
        XCTAssertEqual(carried.croupierFallback, .carriedPot(50))
        XCTAssertEqual(carried.synthesis(clipSounds: true), .carriedAmount(50))
        XCTAssertNil(carried.synthesis(clipSounds: false))

        // Both are promised, whichever way they are said.
        for line in [DrawSynthLine.carriedAmount(50), .disqualifiedWho(seat: 3), .carriedPot(50), .openersDisqualified(seat: 3)] {
            XCTAssertEqual(DrawSpeechMap.priority(for: line), .high)
        }
        // The part and the whole are different texts.
        XCTAssertNotEqual(DrawSpeechMap.text(for: .carriedAmount(50)), DrawSpeechMap.text(for: .carriedPot(50)))
        XCTAssertNotEqual(DrawSpeechMap.text(for: .disqualifiedWho(seat: 3)), DrawSpeechMap.text(for: .openersDisqualified(seat: 3)))

        // A plan with its own synthesis keeps it, clip or no clip.
        let shown = DrawSpeechMap.plan(for: .handShown(seatID: 2, cards: [], category: .pair, bestFive: []),
                                       heroSeatID: 0, names: names)
        XCTAssertEqual(shown.synthesis(clipSounds: true), shown.synthesis)
        XCTAssertEqual(shown.synthesis(clipSounds: false), shown.synthesis)
    }

    func testPotAwardedPicksSplitVsSingleAndHeroVsOther() {
        let heroWins = DrawSpeechMap.plan(for: .potAwarded(potIndex: 0, amount: 100, winnerSeatIDs: [0]),
                                          heroSeatID: 0, names: names)
        XCTAssertEqual(heroWins.croupier, SoundCatalog.voPotAwarded)
        XCTAssertEqual(heroWins.synthesis, .heroWon(category: nil, bestFive: nil))

        let split = DrawSpeechMap.plan(for: .potAwarded(potIndex: 0, amount: 100, winnerSeatIDs: [1, 2]),
                                       heroSeatID: 0, names: names)
        XCTAssertEqual(split.croupier, SoundCatalog.voSplitPot)
        if case .otherWon = split.synthesis {} else { XCTFail("expected otherWon") }
    }

    func testEverySynthLineRendersNonEmpty() {
        let lines: [DrawSynthLine] = [
            .ante, .carriedPot(80), .heroCards([c(.ace, .spades)]), .heroDrewCards([c(.two, .clubs)]),
            .opponentAction(seat: 1, action: .bet(amount: 20, isAllIn: false)),
            .opponentAction(seat: 1, action: .called(amount: 20, isAllIn: true)),
            .opponentDrew(seat: 2, count: 0), .opponentDrew(seat: 2, count: 3),
            .yourTurnContext(toCall: 20, pot: 100), .drawPhase, .passedIn,
            .shown(who: "Il Sasso", category: .pair, bestFive: fullFive),
            .openersDisqualified(seat: 3),
            .heroWon(category: nil, bestFive: nil), .heroWon(category: .flush, bestFive: fullFive),
            .otherWon(who: "Tu", category: nil, bestFive: nil), .otherWon(who: "Tu", category: .straight, bestFive: fullFive),
            .splitWon(who: "Tu, Il Sasso", category: .pair, bestFive: fullFive), .splitWon(who: "Tu, Il Sasso", category: nil, bestFive: nil),
            .sessionWon, .sessionLost,
        ]
        for line in lines {
            XCTAssertFalse(DrawSpeechMap.text(for: line).isEmpty, "empty render for \(line)")
        }
    }

    private var fullFive: [Card] {
        [c(.ace, .spades), c(.king, .hearts), c(.queen, .diamonds), c(.seven, .clubs), c(.three, .spades)]
    }

    func testDrawShowdownUsesSharedCombinationDescription() {
        // The Draw layer reuses SpeechMap.handDescription (D-045) — no card-by-card.
        let five = [c(.nine,.hearts), c(.nine,.spades), c(.four,.hearts), c(.four,.clubs), c(.king,.diamonds)]
        let text = DrawSpeechMap.text(for: .shown(who: "Il Sasso", category: .twoPair, bestFive: five))
        XCTAssertEqual(text, uiLocalized("announce.shown", "Il Sasso",
                                         SpeechMap.handDescription(category: .twoPair, bestFive: five)))
    }

    func testPrioritiesFollowStrategyC() {
        XCTAssertEqual(DrawSpeechMap.priority(for: .heroCards([])), .high)
        XCTAssertEqual(DrawSpeechMap.priority(for: .openersDisqualified(seat: 1)), .high)
        XCTAssertEqual(DrawSpeechMap.priority(for: .passedIn), .high)
        XCTAssertEqual(DrawSpeechMap.priority(for: .opponentAction(seat: 1, action: .checked)), .medium)
        XCTAssertEqual(DrawSpeechMap.priority(for: .opponentDrew(seat: 1, count: 2)), .medium)
    }
}
