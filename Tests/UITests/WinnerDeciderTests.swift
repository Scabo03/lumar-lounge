// WinnerDeciderTests.swift
// =====================================================================
// D-136, D-138 — the winner's line says WHY, when the words alone do not: it names the
// kickers down to the one that decided.
//
// Found on the phone: an ace on the board, everybody "carta alta asso", an opponent
// wins and nothing says it was the king. Every hand here is dealt on purpose and
// judged by the real evaluator, and the lines are the shipped Italian and English.

import XCTest
@testable import UI
import GameEngine

final class WinnerDeciderTests: XCTestCase {

    private let hero = 0
    private let names = [0: "Tu", 1: "giocatore 1", 2: "giocatore 2", 3: "giocatore 3"]

    private static func strings(_ language: String) -> [String: String]? {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let file = root.appendingPathComponent("Resources/\(language).lproj/Localizable.strings")
        return NSDictionary(contentsOf: file) as? [String: String]
    }
    override func setUpWithError() throws { UIStrings.override = try XCTUnwrap(Self.strings("it")) }
    override func tearDown() { UIStrings.override = nil }

    // MARK: - Dealing on purpose

    /// "A♦ 10♣" → cards, found by the way a card describes itself.
    private static let pack = Dictionary(uniqueKeysWithValues: Deck().cards.map { ($0.description, $0) })
    private func cards(_ text: String) -> [Card] { text.split(separator: " ").map { Self.pack[String($0)]! } }

    /// The showdown of these hands: what each seat showed, and who the ENGINE says won.
    private func showdown(_ hands: [Int: HandRank]) -> (shown: ShownHands, winners: [Int]) {
        var shown = ShownHands()
        for (seat, hand) in hands { shown.show(seat: seat, category: hand.category, bestFive: hand.cards) }
        let best = hands.values.max()!
        return (shown, hands.filter { $0.value == best }.keys.sorted())
    }

    private func texas(board: String, _ holes: [Int: String]) -> String {
        let (shown, winners) = showdown(holes.mapValues { HandEvaluator.evaluate(cards($0) + cards(board)) })
        return SpeechMap.text(for: SpeechMap.potLine(winners: winners, shown: shown, heroSeatID: hero, names: names)!)
    }

    // MARK: - The cases that were silent

    /// The very hand of the report: the ace is on the board, the king decides.
    func testTheReportedHand_AceOnTheBoard_TheKingDecides() {
        XCTAssertEqual(texas(board: "A♦ Q♣ 10♣ 7♥ 2♠", [0: "4♠ 9♣", 2: "8♠ K♥"]),
                       "ha vinto giocatore 2 con carta alta asso, kicker re")
    }

    /// The description already names the first kicker: the word is not said twice.
    func testTheSamePairIsDecidedByTheSecondKicker_AndThePlayerWins() {
        XCTAssertEqual(texas(board: "A♦ K♣ 7♠ 5♥ 2♠", [0: "A♠ 9♦", 1: "A♥ 8♦"]),
                       "hai vinto con coppia di assi, kicker re e nove")
    }

    /// The other hand found in the phone's trace.
    func testAFeminineCardNeedsNoArticle() {
        XCTAssertEqual(texas(board: "3♠ 3♥ A♠ J♠ 2♦", [1: "Q♥ 5♦", 2: "10♣ 6♠"]),
                       "ha vinto giocatore 1 con coppia di tre, kicker asso e donna")
    }

    func testAFlushWithTheSameTopCard() {
        XCTAssertEqual(texas(board: "A♥ J♥ 4♥ 2♠ 9♣", [2: "K♥ 3♥", 3: "Q♥ 6♥"]),
                       "ha vinto giocatore 2 con colore all'asso, kicker re")
        // The jack is on the board, so it is level: it is named, and the eight decides.
        XCTAssertEqual(texas(board: "A♥ J♥ 4♥ 2♠ 9♣", [0: "8♥ 3♥", 3: "7♥ 6♥"]),
                       "hai vinto con colore all'asso, kicker fante e otto")
    }

    func testFourOfAKindOnTheBoardIsDecidedByTheKicker() {
        XCTAssertEqual(texas(board: "7♠ 7♥ 7♦ 7♣ 2♠", [0: "K♠ Q♦", 1: "A♠ 3♦"]),
                       "ha vinto giocatore 1 con poker di sette, kicker asso")
        XCTAssertEqual(texas(board: "K♠ K♥ K♦ K♣ 2♠", [0: "Q♠ J♦", 3: "A♠ 3♦"]),
                       "ha vinto giocatore 3 con poker di re, kicker asso")
    }

    func testThreeOfAKindOnTheBoardIsDecidedByTheSecondKicker() {
        XCTAssertEqual(texas(board: "5♠ 5♥ 5♦ K♣ 2♠", [0: "J♠ 9♦", 1: "10♠ 9♣"]),
                       "hai vinto con tris di cinque, kicker re e fante")
    }

    /// Every kicker down to the one that decides, the level ones included: three…
    func testThreeKickers() {
        XCTAssertEqual(texas(board: "A♦ K♣ Q♠ 5♥ 2♠", [0: "A♠ 9♦", 1: "A♥ 8♦"]),
                       "hai vinto con coppia di assi, kicker re, donna e nove")
        XCTAssertEqual(texas(board: "A♦ K♣ Q♠ 5♥ 2♠", [0: "9♠ 3♦", 1: "8♥ 4♦"]),
                       "hai vinto con carta alta asso, kicker re, donna e nove")
    }

    /// …and all four, when only the last card of a flush or of a high card differs.
    func testFourKickers() {
        XCTAssertEqual(texas(board: "A♥ K♥ Q♥ 9♥ 2♠", [0: "8♥ 3♣", 2: "7♥ 3♦"]),
                       "hai vinto con colore all'asso, kicker re, donna, nove e otto")
        XCTAssertEqual(texas(board: "A♦ K♣ Q♠ 9♥ 2♠", [1: "8♠ 3♦", 2: "7♥ 4♦"]),
                       "ha vinto giocatore 1 con carta alta asso, kicker re, donna, nove e otto")
    }

    /// Among several losers it is the CLOSEST one the winner had to beat.
    func testTheCardIsTheOneThatBeatsTheClosestLosingHand() {
        XCTAssertEqual(texas(board: "A♦ Q♣ 9♣ 7♥ 2♠", [0: "K♠ J♦", 1: "K♥ 10♦", 2: "J♠ 3♦"]),
                       "hai vinto con carta alta asso, kicker re, donna e fante")
    }

    // MARK: - The lines that do not change

    func testDifferentDescriptionsNeedNoReason() {
        XCTAssertEqual(texas(board: "A♦ Q♣ 9♣ 7♥ 2♠", [0: "Q♠ J♦", 1: "K♥ 10♦"]),
                       "hai vinto con coppia di donne, kicker asso")
        // The same pair, but the kicker that was said already tells them apart.
        XCTAssertEqual(texas(board: "A♦ A♣ 9♣ 7♥ 2♠", [0: "Q♠ J♦", 1: "K♥ 10♦"]),
                       "ha vinto giocatore 1 con coppia di assi, kicker re")
    }

    /// A loser described alike counts even when another, described differently, is there.
    func testAThirdHandDescribedDifferentlyDoesNotHideTheReason() {
        XCTAssertEqual(texas(board: "A♦ Q♣ 9♣ 7♥ 2♠", [0: "A♠ K♦", 1: "A♥ J♦", 3: "K♥ 10♦"]),
                       "hai vinto con coppia di assi, kicker re")
        XCTAssertEqual(texas(board: "A♦ K♣ 9♣ 7♥ 2♠", [0: "A♠ Q♦", 1: "A♥ J♦", 3: "Q♥ 10♦"]),
                       "hai vinto con coppia di assi, kicker re e donna")
    }

    func testIdenticalHandsAreASplitWithItsOwnLine() {
        XCTAssertEqual(texas(board: "A♦ K♣ Q♠ J♥ 10♠", [0: "2♠ 3♦", 1: "4♥ 5♦"]),
                       "pareggio tra Tu, giocatore 1, entrambi scala all'asso")
    }

    func testAPotNobodyWasCalledForHasNoReason() {
        let line = SpeechMap.potLine(winners: [2], shown: ShownHands(), heroSeatID: hero, names: names)
        XCTAssertEqual(SpeechMap.text(for: line!), "ha vinto giocatore 2")
    }

    /// The players' own showdown lines stay as they were (D-045).
    func testTheShownLinesAreUntouched() {
        let hand = HandEvaluator.evaluate(cards("4♠ 9♣ A♦ Q♣ 10♣ 7♥ 2♠"))
        XCTAssertEqual(SpeechMap.text(for: .shown(who: "Tu", category: hand.category, bestFive: hand.cards)),
                       "Tu: carta alta asso")
    }

    // MARK: - The other three games, each through its own map

    func testOmahaSaysItToo() {
        // Two from the hand and three from the board: both make ace-high clubs.
        let board = cards("A♣ 9♣ 4♣ K♦ 2♥")
        let (shown, winners) = showdown([0: HandEvaluator.evaluateOmaha(hole: cards("Q♣ 3♣ 8♦ 7♠"), board: board),
                                         2: HandEvaluator.evaluateOmaha(hole: cards("J♣ 10♣ 8♠ 7♦"), board: board)])
        let line = OmahaSpeechMap.potLine(winners: winners, shown: shown, heroSeatID: hero, names: names)
        XCTAssertEqual(OmahaSpeechMap.text(for: line!), "hai vinto con colore all'asso, kicker donna")
    }

    func testDrawSaysItToo() {
        let (shown, winners) = showdown([0: HandEvaluator.evaluate(cards("A♥ Q♥ J♠ 5♥ 4♣")),
                                         1: HandEvaluator.evaluate(cards("A♠ Q♦ J♥ 7♣ 3♠"))])
        let line = DrawSpeechMap.potLine(winners: winners, shown: shown, heroSeatID: hero, names: names)
        XCTAssertEqual(DrawSpeechMap.text(for: line!), "ha vinto giocatore 1 con carta alta asso, kicker donna, fante e sette")
    }

    func testStudSaysItToo() {
        let (shown, winners) = showdown([0: HandEvaluator.evaluate(cards("K♥ K♦ A♠ 8♣ 5♥ 3♣ 2♦")),
                                         3: HandEvaluator.evaluate(cards("K♠ K♣ A♥ 7♣ 6♥ 4♣ 2♠"))])
        let line = StudSpeechMap.potLine(winners: winners, shown: shown, heroSeatID: hero, names: names)
        XCTAssertEqual(StudSpeechMap.text(for: line!), "hai vinto con coppia di re, kicker asso e otto")
    }

    // MARK: - English

    func testEnglish() throws {
        UIStrings.override = try XCTUnwrap(Self.strings("en"))
        XCTAssertEqual(texas(board: "A♦ Q♣ 10♣ 7♥ 2♠", [0: "4♠ 9♣", 2: "8♠ K♥"]),
                       "giocatore 2 won with ace high, king kicker")
        XCTAssertEqual(texas(board: "A♦ K♣ 7♠ 5♥ 2♠", [0: "A♠ 9♦", 1: "A♥ 8♦"]),
                       "you won with pair of aces, king and nine kickers")
        XCTAssertEqual(texas(board: "7♠ 7♥ 7♦ 7♣ 2♠", [0: "K♠ Q♦", 1: "A♠ 3♦"]),
                       "giocatore 1 won with four of a kind, sevens, ace kicker")
        XCTAssertEqual(texas(board: "A♦ K♣ Q♠ 5♥ 2♠", [0: "A♠ 9♦", 1: "A♥ 8♦"]),
                       "you won with pair of aces, king, queen and nine kickers")
        // Where no reason is needed the line is the usual one.
        XCTAssertEqual(texas(board: "A♦ A♣ 9♣ 7♥ 2♠", [0: "Q♠ J♦", 1: "K♥ 10♦"]),
                       "giocatore 1 won with pair of aces, king kicker")
    }

    // MARK: - Over many dealt hands

    /// The rule itself, over seeded deals for each game's way of making a hand: the reason is
    /// there exactly when a beaten hand was SAID with the same words, the card that decides is
    /// one the winner holds, and the line names the winner's kickers down to it — read back
    /// from the words, against the evaluated cards.
    func testTheReasonIsThereExactlyWhenABeatenHandSoundedTheSame() {
        let rankOfWord = Dictionary(uniqueKeysWithValues: Set(Deck().cards.map(\.rank)).map { (uiLocalized("card.rank.\($0.rawValue)"), $0) })
        // Where the kickers begin in the evaluated five, once the combination is over.
        let firstKicker: [HandCategory: Int] = [.highCard: 1, .flush: 1, .pair: 2, .threeOfAKind: 3, .twoPair: 4, .fourOfAKind: 4]
        var random = SeededGenerator(seed: 20_261_226)
        var needed = 0
        var lengths: Set<Int> = []
        for deal in 0..<1_200 {
            var pack = Deck().cards.shuffled(using: &random)
            func take(_ n: Int) -> [Card] { defer { pack.removeFirst(n) }; return Array(pack.prefix(n)) }
            let board = take(5)
            var hands: [Int: HandRank] = [:]
            for seat in 0..<4 {
                switch deal % 4 {
                case 0:  hands[seat] = HandEvaluator.evaluate(take(2) + board)            // Texas
                case 1:  hands[seat] = HandEvaluator.evaluateOmaha(hole: take(4), board: board)
                case 2:  hands[seat] = HandEvaluator.evaluate(take(5))                    // Draw
                default: hands[seat] = HandEvaluator.evaluate(take(7))                    // Stud
                }
            }
            let (shown, winners) = showdown(hands)
            guard winners.count == 1, let winner = winners.first, let won = hands[winner] else { continue }
            func said(_ hand: HandRank) -> String { SpeechMap.handDescription(category: hand.category, bestFive: hand.cards) }
            let alike = hands.filter { $0.key != winner && said($0.value) == said(won) }
            let decider = shown.decider(for: winner)
            XCTAssertEqual(decider != nil, !alike.isEmpty, "deal \(deal): \(hands)")
            let line = SpeechMap.text(for: SpeechMap.potLine(winners: winners, shown: shown, heroSeatID: 99, names: names)!)
            let usual = "ha vinto \(names[winner]!) con \(said(won))"
            if decider == nil { XCTAssertEqual(line, usual, "deal \(deal): nothing to explain, nothing added") }
            if let decider {
                needed += 1
                XCTAssertTrue(won.cards.contains { $0.rank == decider }, "deal \(deal): \(decider) is not the winner's")
                // Beaten at that card and level on every one before it.
                let closest = alike.values.max()!
                let at = zip(won.cards, closest.cards).enumerated().first { $0.element.0.rank != $0.element.1.rank }!
                XCTAssertEqual(at.element.0.rank, decider)
                XCTAssertGreaterThan(at.element.0.rank, at.element.1.rank)
                // The words: the usual line and then more of it, the kickers in order.
                XCTAssertTrue(line.hasPrefix(usual) && line != usual, "deal \(deal): \(line)")
                let halves = line.components(separatedBy: ", kicker ")
                XCTAssertEqual(halves.count, 2, "deal \(deal): the word «kicker» once, in «\(line)»")
                let heard = halves[1].replacingOccurrences(of: " e ", with: ", ").components(separatedBy: ", ").map { rankOfWord[$0] }
                XCTAssertEqual(heard, won.cards[firstKicker[won.category]!...at.offset].map(\.rank), "deal \(deal): \(line)")
                lengths.insert(heard.count)
            }
        }
        XCTAssertGreaterThan(needed, 20, "the deals must contain the case under test")
        XCTAssertTrue(lengths.isSuperset(of: [1, 2, 3]), "one, two and three kickers must all have come up: \(lengths)")
    }
}
