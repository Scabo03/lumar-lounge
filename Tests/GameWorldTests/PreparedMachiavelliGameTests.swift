// PreparedMachiavelliGameTests.swift
// =====================================================================
// The prepared game of the Machiavelli tutorial, played through its driver (D-142).
//
// The custode is recorded: he says "five, six and seven of hearts" and "the Studente's run
// of spades" whatever the table does. So the game is played here with its prepared shoe,
// its scripted opponent and the moves the script asks of the player, and held to what
// docs/reports/2026-12-skypool-clocktower/machiavelli-fatti.md declares, turn by turn: the
// cards in hand, the card drawn, the combinations on the table after every move, the
// legality of each move, who goes out, the points. If a rule of the engine changes, this
// fails before anyone hears the custode say something false.
//
// It also proves the two additions the game stands on: a shoe can be arranged
// (`MachiavelliRules.shoe(arranged:)`) and a hand can be dealt from one
// (`playHand(shoe:firstToAct:)`), and neither moved the seeded path by a card.

import XCTest
@testable import GameWorld
@testable import GameEngine

// MARK: - The player, played by the script

/// The player of a prepared game: it makes the moves the script asks for, the way the
/// composition box makes them, and writes down what it was shown at every turn. Sendable,
/// as the human provider is; what it saw is asked of it afterwards (D-116).
private actor ScriptedPlayer: MachiavelliTurnProvider {

    /// One turn as the player met it, and what the script did with it.
    struct Turn: Sendable {
        let hand: [Card]
        let table: [[Card]]
        let stock: Int
        let opponentCards: Int
        /// The table after each confirmation of the box, in order.
        let steps: [[[Card]]]
        /// Whether every confirmation was a legal combination AND left the whole table valid.
        let everyStepStands: Bool
        /// The engine's verdict on the turn as a whole.
        let proposal: MachiavelliProposal?
        let drew: Bool
    }

    private var script: [PreparedMachiavelliTurn]
    private(set) var turns: [Turn] = []
    /// Times the player was asked for a turn the script does not have.
    private(set) var unscripted = 0

    init(_ script: [PreparedMachiavelliTurn]) { self.script = script }

    var isSpent: Bool { script.isEmpty }

    func provideTurn(for context: MachiavelliBotContext) async -> MachiavelliTurnPlan {
        let table = context.table.map(\.cards)
        let opponent = context.seats.first { !$0.isHero }?.handCount ?? -1
        guard !script.isEmpty else {
            unscripted += 1
            return .drawing(keeping: context.table)
        }
        switch script.removeFirst() {
        case .draw:
            turns.append(Turn(hand: context.hand, table: table, stock: context.stockCount, opponentCards: opponent,
                              steps: [], everyStepStands: true, proposal: nil, drew: true))
            return .drawing(keeping: context.table)

        case let .lay(combinations):
            var working = table
            var steps: [[[Card]]] = []
            var stands = true
            for combination in combinations {
                stands = stands && MachiavelliRules.isValidCombination(combination)
                working = Self.composing(combination, on: working)
                stands = stands && MachiavelliRules.isValidTable(working)
                steps.append(working)
            }
            let turn = MachiavelliTurnContext(playerID: context.heroSeatID, hand: context.hand, table: context.table)
            turns.append(Turn(hand: context.hand, table: table, stock: context.stockCount, opponentCards: opponent,
                              steps: steps, everyStepStands: stands, proposal: turn.evaluate(working), drew: false))
            return MachiavelliTurnPlan(finalTable: working, terminal: .meld)
        }
    }

    /// What confirming a selection in the composition box does to the table: every selected
    /// card that lies on the table leaves its combination, the selection becomes a new
    /// combination at the end, and a combination left empty is gone. The bookkeeping of the
    /// table's `MachiavelliWorkspace.placeCombination`, which GameWorld cannot see.
    static func composing(_ combination: [Card], on table: [[Card]]) -> [[Card]] {
        var table = table
        for card in combination {
            for index in table.indices {
                if let position = table[index].firstIndex(of: card) {
                    table[index].remove(at: position)
                    break
                }
            }
        }
        table.append(combination)
        return table.filter { !$0.isEmpty }.map { Meld($0)?.cards ?? $0 }
    }
}

// MARK: - What could be laid: an exhaustive search, for cards that are all different

/// Every legal combination that can be made out of `pool`, as the engine judges it.
private func everyCombination(in pool: Set<Card>) -> [Set<Card>] {
    var found: [Set<Card>] = []
    for rank in Rank.allCases {
        let same = Suit.allCases.map { Card(rank, $0) }.filter(pool.contains)
        if same.count >= 3 { found.append(Set(same)) }
        if same.count == 4 { for left in same { found.append(Set(same).subtracting([left])) } }
    }
    for suit in Suit.allCases {
        // Positions 1…14: the ace sits at both ends, and the engine says which runs stand.
        func card(at position: Int) -> Card? {
            let card = Card(position == 1 ? .ace : Rank(rawValue: position)!, suit)
            return pool.contains(card) ? card : nil
        }
        for low in 1...12 {
            var run: [Card] = []
            var position = low
            while position <= 14, let next = card(at: position) {
                run.append(next)
                position += 1
                if run.count >= 3 { found.append(Set(run)) }
            }
        }
    }
    return found.filter { $0.count >= 3 && MachiavelliRules.isValidCombination(Array($0)) }
}

/// The most cards of `hand` that a turn beginning on `table` can leave laid, by ANY
/// rearrangement the rules allow — every table card still on the table, every combination
/// legal — and one way of laying that many. Exhaustive: nothing better exists.
private func mostThatCanBeLaid(hand: [Card], table: [[Card]]) -> Set<Card> {
    let onTable = table.flatMap { $0 }
    precondition(Set(onTable + hand).count == onTable.count + hand.count, "The search wants cards that are all different.")
    let pool = Set(onTable + hand)
    let combinations = everyCombination(in: pool)
    let order = onTable + hand.sorted { ($0.suit.rawValue, $0.rank.rawValue) < ($1.suit.rawValue, $1.rank.rawValue) }
    var best: Set<Card>?

    func search(_ index: Int, used: Set<Card>, laid: Set<Card>) {
        guard index < order.count else {
            if laid.count > (best?.count ?? -1) { best = laid }
            return
        }
        let card = order[index]
        if used.contains(card) { search(index + 1, used: used, laid: laid); return }
        let mine = index >= onTable.count
        for combination in combinations where combination.contains(card) && combination.isDisjoint(with: used) {
            // A table card met here must find its place among cards not yet placed; a hand
            // card is reached only once the table stands, so it combines with hand cards.
            search(index + 1, used: used.union(combination),
                   laid: laid.union(combination.filter { hand.contains($0) }))
        }
        if mine { search(index + 1, used: used, laid: laid) }      // …or it stays in the hand
    }
    search(0, used: [], laid: [])
    return best ?? []          // nil: the table itself cannot stand, which no test here allows
}

// MARK: - The tests

final class PreparedMachiavelliGameTests: XCTestCase {

    private func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }
    private func show(_ cards: [Card]) -> String { cards.map(\.description).joined(separator: " ") }
    private func show(_ table: [[Card]]) -> String { table.map(show).joined(separator: " | ") }

    private let game = ClockTowerTutorialHands.machiavelli

    /// Plays a prepared game with the given script for the player, to its end.
    private func play(_ game: PreparedMachiavelliGame, hero script: [PreparedMachiavelliTurn])
        async throws -> (outcome: MachiavelliHandOutcome, turns: [ScriptedPlayer.Turn], events: [MachiavelliEventPayload],
                         spent: Bool, unscripted: Int, tableCards: Int, stock: Int) {
        let hero = ScriptedPlayer(script)
        let driver = game.makeDriver(hero: hero)
        let stream = await driver.events(as: .player(0))
        let listening = Task { () -> [MachiavelliEventPayload] in
            var seen: [MachiavelliEventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }
        let outcome = try await driver.playHand(shoe: game.shoe, firstToAct: game.firstToAct)
        let tableCards = driver.tableCardCount, stock = driver.stockCount
        await driver.endSession()
        return (outcome, await hero.turns, await listening.value, await hero.isSpent, await hero.unscripted, tableCards, stock)
    }

    /// One line per event, in the words of this file.
    private func told(_ payload: MachiavelliEventPayload) -> String? {
        switch payload {
        case let .handBegan(_, seats, first, stock):
            return "hand begins: \(seats.map { "\($0.seatID) holds \($0.handCount)" }.joined(separator: ", ")); \(first) first; stock \(stock)"
        case let .privateHand(seat, cards): return "\(seat) is dealt \(show(cards))"
        case let .turnBegan(seat): return "turn of \(seat)"
        case let .botThinkingBegan(seat, _): return "\(seat) thinks"
        case let .tableChanged(seat, table, placed, rearranged):
            return "\(seat) lays \(show(placed))\(rearranged ? ", rearranging" : ""): \(show(table))"
        case let .playerDrew(seat, stock): return "\(seat) draws; stock \(stock)"
        case let .privateDraw(seat, card): return "\(seat) drew \(card)"
        case let .turnEnded(seat, _, count): return "\(seat) ends with \(count)"
        case let .playerWentOut(seat): return "\(seat) goes out"
        case let .handEnded(_, out, scores, _):
            return "hand ends: out \(out.map(String.init) ?? "nobody"); \(scores.sorted { $0.key < $1.key }.map { "\($0.key) scores \($0.value)" }.joined(separator: ", "))"
        case let .matchEnded(winner, hands, _): return "game ends: \(winner) wins after \(hands) hand"
        case .sessionBegan, .sessionEnded, .handDealt, .botThinkingEnded: return nil
        }
    }

    // MARK: - The arranged shoe

    func testAnArrangedShoeDealsItsCardsFirstAndThenTheRest() {
        let top = cards("K♠ 2♦ A♥ K♠")                // two decks: the king of spades may come twice
        let shoe = MachiavelliRules.shoe(arranged: top)
        XCTAssertEqual(shoe.count, MachiavelliConstants.totalCards)
        XCTAssertEqual(Array(shoe.prefix(4)), top)
        var copies: [Card: Int] = [:]
        for card in shoe { copies[card, default: 0] += 1 }
        XCTAssertEqual(copies.count, 52)
        XCTAssertTrue(copies.values.allSatisfy { $0 == 2 }, "Every card is there twice, wherever it was written.")
        let rest = Array(shoe.dropFirst(4))
        XCTAssertFalse(rest.contains(Card(.king, .spades)), "Both kings of spades were written on top.")
        XCTAssertEqual(rest.filter { $0 == Card(.two, .diamonds) }.count, 1)
        // What follows is in the fixed order of a fresh shoe: the first deck, spades first.
        XCTAssertEqual(Array(rest.prefix(3)), cards("2♠ 3♠ 4♠"))
        XCTAssertEqual(MachiavelliRules.shoe(arranged: []).prefix(14).map(\.description).joined(separator: " "),
                       "2♠ 3♠ 4♠ 5♠ 6♠ 7♠ 8♠ 9♠ 10♠ J♠ Q♠ K♠ A♠ 2♥")
    }

    func testASeededShoeIsStillTheSameShoe() {
        // The seeded shoe is built on the same fresh shoe the arranged one is: same seed,
        // same cards, in the order they had before the tutorial needed anything.
        for seed: UInt64 in [0, 1, 42, 2026, .max] {
            var reference: [Card] = []
            for _ in 0..<2 { for suit in Suit.allCases { for rank in Rank.allCases { reference.append(Card(rank, suit)) } } }
            var generator = SeededGenerator(seed: seed)
            reference.shuffle(using: &generator)
            XCTAssertEqual(MachiavelliRules.shoe(seed: seed), reference, "seed \(seed)")
        }
        // …and these were read off the code as it stood before the change.
        let before: [UInt64: (first: String, last: String)] = [
            0: ("2♣ 8♣ 6♠ Q♣ 3♥ K♦ Q♥ 5♦ 7♦ 10♣ 10♣ 9♠ 10♠ K♠ A♥ J♠", "5♠ Q♠ A♠ 4♠"),
            42: ("A♥ 6♥ 6♦ K♦ 9♠ A♦ 3♦ 8♦ 3♣ 4♥ 5♦ 6♠ 9♠ 10♠ 10♥ 9♦", "K♥ 3♦ 3♥ 2♥"),
            2026: ("K♦ Q♣ 7♥ 4♣ 7♦ K♥ 10♣ 9♦ 3♣ 6♦ 5♠ 5♣ Q♠ A♦ 8♥ 4♦", "5♠ 8♣ 2♠ J♥"),
        ]
        for (seed, expected) in before {
            let shoe = MachiavelliRules.shoe(seed: seed)
            XCTAssertEqual(show(Array(shoe.prefix(16))), expected.first, "seed \(seed)")
            XCTAssertEqual(show(Array(shoe.suffix(4))), expected.last, "seed \(seed)")
        }
    }

    func testASeededGameIsStillTheSameGame() async throws {
        // Two whole games between bots, read off the driver as it stood before it learned to
        // take a shoe: the hand dealt to seat 0, every card it drew, who won, the points.
        // (The cards drawn and the points are also what these two bots choose to do: if a bot
        // is changed on purpose, the hand dealt must still be the one written here, and the
        // rest is read again.)
        let before: [UInt64: (hand: String, draws: String, scores: [Int: Int], events: Int)] = [
            7: ("Q♥ 4♥ 8♠ A♠", "A♦ 8♠ A♠ 3♣ A♣ 8♣", [0: 12, 1: -31], 94),
            2026: ("7♣ 6♠ 7♥ 5♦", "A♥ 10♥ 5♣ K♥ 3♥ J♦ K♥ 9♦", [0: -33, 1: -33], 96),
        ]
        for (seed, expected) in before {
            let roster: [Personality] = [.machiavelliStudent, .machiavelliAdult]
            let seats = (0..<2).map { seat in
                MachiavelliSeatAssignment(position: seat, playerID: seat, provider: MachiavelliBotTurnProvider(
                    HeuristicMachiavelliBot(personality: roster[seat], seed: UInt64(seat) * 131 &+ 5, budget: .nodes(700))))
            }
            let driver = MachiavelliSessionDriver(capacity: 2, seats: seats, handSize: 4, seed: seed, turnLimit: 16)
            let stream = await driver.events(as: .player(0))
            let listening = Task { () -> [MachiavelliEventPayload] in
                var seen: [MachiavelliEventPayload] = []
                for await event in stream { seen.append(event.payload) }
                return seen
            }
            let outcome = try await driver.playMatch()
            await driver.endSession()
            let events = await listening.value
            let hand = events.compactMap { payload -> [Card]? in
                if case let .privateHand(0, cards) = payload { return cards }
                return nil
            }
            let draws = events.compactMap { payload -> Card? in
                if case let .privateDraw(0, card) = payload { return card }
                return nil
            }
            XCTAssertEqual(hand.map(show), [expected.hand], "seed \(seed)")
            XCTAssertEqual(show(draws), expected.draws, "seed \(seed)")
            XCTAssertEqual(outcome.winnerID, 0, "seed \(seed)")
            XCTAssertEqual(outcome.finalScores, expected.scores, "seed \(seed)")
            XCTAssertEqual(events.count, expected.events, "seed \(seed)")
        }
    }

    // MARK: - Who begins, and the scripted opponent

    func testAPreparedShoeIsDealtInSeatOrderWhoeverBegins() async throws {
        // Two opponents with nothing written: each draws at every turn.
        func table(firstToAct: Int?) async throws -> [String] {
            let seats = (0..<2).map {
                MachiavelliSeatAssignment(position: $0, playerID: $0, provider: ScriptedMachiavelliTurnProvider([]))
            }
            let driver = MachiavelliSessionDriver(capacity: 2, seats: seats, handSize: 3, turnLimit: 4)
            let stream = await driver.events(as: .player(1))
            let listening = Task { () -> [MachiavelliEventPayload] in
                var seen: [MachiavelliEventPayload] = []
                for await event in stream { seen.append(event.payload) }
                return seen
            }
            _ = try await driver.playHand(shoe: MachiavelliRules.shoe(arranged: cards("2♣ 3♣ 4♣  K♥ K♦ K♠  A♦ A♣")),
                                          firstToAct: firstToAct)
            await driver.endSession()
            return await listening.value.compactMap(told)
        }
        let seatOne = try await table(firstToAct: 1)
        XCTAssertEqual(seatOne, [
            "hand begins: 0 holds 3, 1 holds 3; 1 first; stock 98",
            "1 is dealt K♥ K♦ K♠",                  // seat 1 has the second hand, though it begins
            "turn of 1", "1 draws; stock 97", "1 drew A♦", "1 ends with 4",
            "turn of 0", "0 draws; stock 96", "0 ends with 4",
            "turn of 1", "1 draws; stock 95", "1 drew 2♠", "1 ends with 5",
            "turn of 0", "0 draws; stock 94", "0 ends with 5",
            "hand ends: out nobody; 0 scores -14, 1 scores -26",
            "game ends: 0 wins after 1 hand",
        ])
        // Nobody named: the lowest seat begins, as at every table.
        let nobody = try await table(firstToAct: nil)
        XCTAssertEqual(Array(nobody.prefix(3)),
                       ["hand begins: 0 holds 3, 1 holds 3; 0 first; stock 98", "1 is dealt K♥ K♦ K♠", "turn of 0"])
    }

    func testBeginningWithSomeoneWhoIsNotSeatedIsRefused() async {
        let driver = game.makeDriver(hero: ScriptedPlayer([]))
        do {
            _ = try await driver.playHand(shoe: game.shoe, firstToAct: 7)
            XCTFail("Nobody with id 7 sits at this table.")
        } catch {
            XCTAssertEqual(error as? MachiavelliSessionError, .unknownPlayer(7))
        }
        XCTAssertTrue(driver.canDealNextHand, "Nothing was dealt: the hand can still be played.")
        await driver.endSession()
    }

    func testAScriptedOpponentDoesWhatIsWrittenAndThenDraws() async {
        let opponent = ScriptedMachiavelliTurnProvider([
            [.lay(cards("5♠ 6♠ 7♠"))],
            [],                                             // a turn with nothing written
            [.attach(cards("8♠"), to: Card(.seven, .spades)), .lay(cards("K♥ K♦ K♣"))],
            [.attach(cards("9♠"), to: Card(.two, .clubs))], // no combination holds the two of clubs
        ])
        func context(_ table: [[Card]]) -> MachiavelliBotContext {
            MachiavelliBotContext(heroSeatID: 1, hand: [], table: table.compactMap(Meld.init), stockCount: 50, seats: [])
        }
        let hearts = cards("2♥ 3♥ 4♥")
        let first = await opponent.provideTurn(for: context([hearts]))
        XCTAssertEqual(first, MachiavelliTurnPlan(finalTable: [hearts, cards("5♠ 6♠ 7♠")], terminal: .meld))
        let second = await opponent.provideTurn(for: context([hearts]))
        XCTAssertEqual(second.terminal, .draw)
        // The run is found wherever it lies, and the cards go where it is.
        let third = await opponent.provideTurn(for: context([hearts, cards("5♠ 6♠ 7♠")]))
        XCTAssertEqual(third, MachiavelliTurnPlan(finalTable: [hearts, cards("5♠ 6♠ 7♠ 8♠"), cards("K♥ K♦ K♣")], terminal: .meld))
        let fourth = await opponent.provideTurn(for: context([hearts]))
        XCTAssertEqual(fourth, MachiavelliTurnPlan(finalTable: [hearts], terminal: .draw))
        let fifth = await opponent.provideTurn(for: context([hearts]))
        XCTAssertEqual(fifth.terminal, .draw, "The list is over: it draws.")
        XCTAssertFalse(opponent.isBot, "It does not deliberate: no thinking events bracket its turn.")
    }

    // MARK: - The prepared game

    func testThePreparedCardsAreAllDifferent() {
        XCTAssertEqual(game.hands.map(\.count), [13, 13], "Thirteen cards each, as at the real table.")
        XCTAssertEqual(MachiavelliConstants.handSize, 13)
        let written = game.hands.flatMap { $0 } + game.draws
        XCTAssertEqual(written.count, 27)
        XCTAssertEqual(Set(written).count, 27, "No card is written twice: no name is ambiguous.")
        let shoe = game.shoe
        XCTAssertEqual(shoe.count, 104)
        XCTAssertEqual(Array(shoe.prefix(27)), written)
        // What nobody draws in this game lies under the six of hearts, in the fixed order.
        XCTAssertEqual(show(Array(shoe[27..<31])), "2♠ 3♠ 5♠ 6♠")
        XCTAssertEqual(game.firstToAct, 0, "The player begins, as the lowest seat does at every table.")
    }

    func testThePreparedTableSeatsThePlayerAndOneOpponent() async {
        let driver = game.makeDriver(hero: ScriptedPlayer(game.hero))
        XCTAssertEqual(driver.capacity, 2)
        XCTAssertEqual(driver.players.map(\.id), [0, 1])
        XCTAssertEqual(driver.handSize, 13)
        await driver.endSession()
    }

    func testTheMachiavelliGamePlaysAsTheScriptSays() async throws {
        let played = try await play(game, hero: game.hero)
        let turns = played.turns

        XCTAssertTrue(played.spent, "The player was asked for every turn the script has…")
        XCTAssertEqual(played.unscripted, 0, "…and for none it does not have.")
        XCTAssertEqual(turns.count, 5)
        XCTAssertEqual(played.outcome.turnsPlayed, 9, "Five turns of the player's, four of the Studente's.")

        // 1 · Nothing to lay: the player draws the six of hearts.
        XCTAssertEqual(show(turns[0].hand), "K♠ 5♥ 7♥ 10♥ A♥ 7♦ 8♦ A♦ 2♣ 3♣ 5♣ 6♣ 10♣")
        XCTAssertEqual(turns[0].table, [])
        XCTAssertEqual(turns[0].stock, 78)
        XCTAssertEqual(turns[0].opponentCards, 13)
        XCTAssertTrue(turns[0].drew)

        // 2 · The Studente has laid ten, jack and queen of spades. Five, six and seven of hearts.
        XCTAssertEqual(show(turns[1].hand), "K♠ 5♥ 7♥ 10♥ A♥ 7♦ 8♦ A♦ 2♣ 3♣ 5♣ 6♣ 10♣ 6♥", "The card drawn is in the hand.")
        XCTAssertEqual(show(turns[1].table), "10♠ J♠ Q♠")
        XCTAssertEqual(turns[1].stock, 77)
        XCTAssertEqual(turns[1].opponentCards, 10)
        XCTAssertEqual(turns[1].steps.map(show), ["10♠ J♠ Q♠ | 5♥ 6♥ 7♥"])
        XCTAssertEqual(turns[1].proposal.map { show($0.placedFromHand) }, "5♥ 6♥ 7♥")

        // 3 · He has laid four nines. The king on his run; a nine between the seven and the eight.
        XCTAssertEqual(Set(turns[2].hand), Set(cards("K♠ 10♥ A♥ 7♦ 8♦ A♦ 2♣ 3♣ 5♣ 6♣ 10♣")))
        XCTAssertEqual(show(turns[2].table), "10♠ J♠ Q♠ | 5♥ 6♥ 7♥ | 9♠ 9♥ 9♦ 9♣")
        XCTAssertEqual(turns[2].opponentCards, 6)
        XCTAssertEqual(turns[2].steps.map(show), [
            "5♥ 6♥ 7♥ | 9♠ 9♥ 9♦ 9♣ | 10♠ J♠ Q♠ K♠",                // the run he began is now the last on the table
            "5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | 10♠ J♠ Q♠ K♠ | 7♦ 8♦ 9♦",         // three nines still stand
        ])
        XCTAssertEqual(turns[2].proposal.map { Set($0.placedFromHand) }, Set(cards("K♠ 7♦ 8♦")))

        // 4 · He has laid four fours. A four among the clubs; the ten off his run, with the tens.
        XCTAssertEqual(Set(turns[3].hand), Set(cards("10♥ A♥ A♦ 2♣ 3♣ 5♣ 6♣ 10♣")))
        XCTAssertEqual(show(turns[3].table), "5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | 10♠ J♠ Q♠ K♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ 4♣")
        XCTAssertEqual(turns[3].opponentCards, 2)
        XCTAssertEqual(turns[3].steps.map(show), [
            "5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | 10♠ J♠ Q♠ K♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ | 2♣ 3♣ 4♣ 5♣ 6♣",
            "5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | J♠ Q♠ K♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ | 2♣ 3♣ 4♣ 5♣ 6♣ | 10♠ 10♥ 10♣",
        ])
        XCTAssertEqual(turns[3].proposal.map { Set($0.placedFromHand) }, Set(cards("2♣ 3♣ 5♣ 6♣ 10♥ 10♣")))

        // 5 · He has put his ace on the run. The ace off it again, with the two aces: out.
        XCTAssertEqual(Set(turns[4].hand), Set(cards("A♥ A♦")))
        XCTAssertEqual(show(turns[4].table),
                       "5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | J♠ Q♠ K♠ A♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ | 2♣ 3♣ 4♣ 5♣ 6♣ | 10♠ 10♥ 10♣")
        XCTAssertEqual(turns[4].opponentCards, 1)
        XCTAssertEqual(turns[4].steps.map(show), [
            "5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | J♠ Q♠ K♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ | 2♣ 3♣ 4♣ 5♣ 6♣ | 10♠ 10♥ 10♣ | A♠ A♥ A♦",
        ])
        XCTAssertEqual(turns[4].proposal?.resultingHand, [], "The last combination empties the hand.")

        // Every move the script asks for is legal when it is asked: each confirmation is a
        // combination, the table stands after each one — Pass is never blocked by a broken
        // table — and the engine takes the turn as a whole.
        for (index, turn) in turns.enumerated() where !turn.drew {
            XCTAssertTrue(turn.everyStepStands, "turn \(index + 1)")
            XCTAssertEqual(turn.proposal?.isLegal, true, "turn \(index + 1)")
            XCTAssertFalse(turn.proposal?.placedFromHand.isEmpty ?? true, "turn \(index + 1): Pass needs a card laid")
        }

        // The whole game, as the driver tells it to the player.
        XCTAssertEqual(played.events.compactMap(told), [
            "hand begins: 0 holds 13, 1 holds 13; 0 first; stock 78",
            "0 is dealt K♠ 5♥ 7♥ 10♥ A♥ 7♦ 8♦ A♦ 2♣ 3♣ 5♣ 6♣ 10♣",
            "turn of 0", "0 draws; stock 77", "0 drew 6♥", "0 ends with 14",
            "turn of 1", "1 lays 10♠ J♠ Q♠: 10♠ J♠ Q♠", "1 ends with 10",
            "turn of 0", "0 lays 5♥ 6♥ 7♥: 10♠ J♠ Q♠ | 5♥ 6♥ 7♥", "0 ends with 11",
            "turn of 1", "1 lays 9♠ 9♥ 9♦ 9♣: 10♠ J♠ Q♠ | 5♥ 6♥ 7♥ | 9♠ 9♥ 9♦ 9♣", "1 ends with 6",
            "turn of 0",
            "0 lays 7♦ 8♦ K♠, rearranging: 5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | 10♠ J♠ Q♠ K♠ | 7♦ 8♦ 9♦",
            "0 ends with 8",
            "turn of 1",
            "1 lays 4♠ 4♥ 4♦ 4♣: 5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | 10♠ J♠ Q♠ K♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ 4♣",
            "1 ends with 2",
            "turn of 0",
            "0 lays 2♣ 3♣ 5♣ 6♣ 10♥ 10♣, rearranging: 5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | J♠ Q♠ K♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ | 2♣ 3♣ 4♣ 5♣ 6♣ | 10♠ 10♥ 10♣",
            "0 ends with 2",
            "turn of 1",
            "1 lays A♠: 5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | J♠ Q♠ K♠ A♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ | 2♣ 3♣ 4♣ 5♣ 6♣ | 10♠ 10♥ 10♣",
            "1 ends with 1",
            "turn of 0",
            "0 lays A♥ A♦, rearranging: 5♥ 6♥ 7♥ | 9♠ 9♥ 9♣ | J♠ Q♠ K♠ | 7♦ 8♦ 9♦ | 4♠ 4♥ 4♦ | 2♣ 3♣ 4♣ 5♣ 6♣ | 10♠ 10♥ 10♣ | A♠ A♥ A♦",
            "0 ends with 0",
            "0 goes out",
            "hand ends: out 0; 0 scores 56, 1 scores 24",
            "game ends: 0 wins after 1 hand",
        ])

        // The close, and the points of both.
        XCTAssertEqual(played.outcome.wentOutID, 0)
        XCTAssertEqual(played.outcome.handCounts, [0: 0, 1: 1])
        XCTAssertEqual(played.outcome.handScores, [0: 56, 1: 24])
        // The player: twenty for going out; two aces, a king and eleven cards worth one.
        XCTAssertEqual(MachiavelliScoring.outBonus + 2 * 10 + 5 + 11, 56)
        XCTAssertEqual(MachiavelliScoring.handValue(game.hands[0] + game.draws), 36)
        // The Studente: an ace, two figures and nine cards worth one laid; a king left in hand.
        XCTAssertEqual(10 + 2 * 5 + 9 - 5, 24)
        XCTAssertEqual(MachiavelliScoring.handValue(game.hands[1]), 29 + 5)
        XCTAssertEqual(MachiavelliScoring.cardValue(Card(.king, .hearts)), 5)

        // Every card is somewhere: on the table, in the Studente's hand, in the stock.
        XCTAssertEqual(played.tableCards, 26)
        XCTAssertEqual(played.stock, 77)
        XCTAssertEqual(played.tableCards + 1 + played.stock, MachiavelliConstants.totalCards)
    }

    /// What the script may truthfully say about each turn: what could be laid, by any
    /// rearrangement at all, when the player is asked to move.
    func testWhatThePlayerCouldLayAtEachTurn() async throws {
        let turns = try await play(game, hero: game.hero).turns
        func most(_ turn: Int) -> Set<Card> { mostThatCanBeLaid(hand: turns[turn].hand, table: turns[turn].table) }
        func asked(_ turn: Int) -> Set<Card> { Set(turns[turn].proposal?.placedFromHand ?? []) }

        // 1 · "You have nothing to lay": true of every card and every combination.
        XCTAssertEqual(most(0), [])

        // 2 · The script asks for the three hearts. The king could go on the run already,
        //     and then the ten at its other end is free for the two tens: six cards in all.
        //     So the script must not say that the hearts are all there is.
        XCTAssertEqual(asked(1), Set(cards("5♥ 6♥ 7♥")))
        XCTAssertEqual(most(1), Set(cards("5♥ 6♥ 7♥ K♠ 10♥ 10♣")))

        // 3 · The script asks for the king and for the diamonds; the tens could go too.
        XCTAssertEqual(asked(2), Set(cards("K♠ 7♦ 8♦")))
        XCTAssertEqual(most(2), Set(cards("K♠ 7♦ 8♦ 10♥ 10♣")))
        //     Of the player's cards, only the seven and the eight of diamonds make a
        //     combination with a nine: the recomposition has one answer.
        let hand = turns[2].hand
        var withANine: [Set<Card>] = []
        for nine in cards("9♠ 9♥ 9♦ 9♣") {
            for (index, one) in hand.enumerated() {
                for other in hand[(index + 1)...] where MachiavelliRules.isValidCombination([nine, one, other]) {
                    withANine.append([nine, one, other])
                }
            }
        }
        XCTAssertEqual(withANine, [Set(cards("7♦ 8♦ 9♦"))])

        // 4 · Everything that can be laid is what the script asks for: the aces must wait.
        XCTAssertEqual(asked(3), Set(cards("2♣ 3♣ 5♣ 6♣ 10♥ 10♣")))
        XCTAssertEqual(most(3), asked(3))

        // 5 · The two aces, and the hand is empty.
        XCTAssertEqual(asked(4), Set(cards("A♥ A♦")))
        XCTAssertEqual(most(4), asked(4))
    }

    /// The box says "valid" as soon as the cards selected are a combination — any
    /// combination, not the one the script is after. In the order the script lists them,
    /// which is the ribbon's, that happens at the last card only; in another order it can
    /// happen earlier, for two of the six moves.
    func testWhenTheBoxSaysValidOnTheWayToEachCombination() {
        var early: [String] = []
        for case let .lay(combinations) in game.hero {
            for combination in combinations {
                XCTAssertTrue(MachiavelliRules.isValidCombination(combination))
                for count in 1..<combination.count {
                    XCTAssertFalse(MachiavelliRules.isValidCombination(Array(combination.prefix(count))),
                                   "\(show(combination)): valid after \(count) cards, in the ribbon's order")
                }
                // Every smaller selection out of the same cards that already stands.
                for mask in 1..<(1 << combination.count) - 1 {
                    let part = combination.indices.filter { mask & (1 << $0) != 0 }.map { combination[$0] }
                    if MachiavelliRules.isValidCombination(part) { early.append(show(Meld(part)?.cards ?? part)) }
                }
            }
        }
        XCTAssertEqual(early.sorted(), [
            "10♠ J♠ Q♠",                // the Studente's run as it lies, before the king is added
            "J♠ Q♠ K♠",                 // the king with two of its three cards: the ten would be left alone
            "2♣ 3♣ 4♣", "2♣ 3♣ 4♣ 5♣", "3♣ 4♣ 5♣", "3♣ 4♣ 5♣ 6♣", "4♣ 5♣ 6♣",   // the four, taken before the last club
        ].sorted())
    }

    /// The two tens can be laid a turn earlier or a turn later than the script lays them:
    /// the Studente's moves do not depend on it, and the game ends the same.
    func testTheTensCanBeLaidATurnEarlierOrLater() async throws {
        let hearts = PreparedMachiavelliTurn.lay([cards("5♥ 6♥ 7♥")])
        let king = cards("K♠ 10♠ J♠ Q♠"), diamonds = cards("7♦ 8♦ 9♦"), tens = cards("10♥ 10♣ 10♠")
        let clubs = cards("2♣ 3♣ 4♣ 5♣ 6♣"), aces = cards("A♥ A♦ A♠")
        let scripts: [String: [PreparedMachiavelliTurn]] = [
            "earlier": [.draw, hearts, .lay([king, diamonds, tens]), .lay([clubs]), .lay([aces])],
            "later": [.draw, hearts, .lay([king, diamonds]), .lay([clubs]), .lay([aces, tens])],
        ]
        let asWritten = try await play(game, hero: game.hero)
        for (name, script) in scripts {
            let played = try await play(game, hero: script)
            XCTAssertTrue(played.spent && played.unscripted == 0, name)
            XCTAssertTrue(played.turns.allSatisfy { $0.everyStepStands && ($0.drew || $0.proposal?.isLegal == true) }, name)
            XCTAssertEqual(played.outcome.wentOutID, 0, name)
            XCTAssertEqual(played.outcome.turnsPlayed, 9, name)
            XCTAssertEqual(played.outcome.handScores, [0: 56, 1: 24], name)
            XCTAssertEqual(Set((played.turns.last?.steps.last ?? []).map(Set.init)),
                           Set((asWritten.turns.last?.steps.last ?? []).map(Set.init)), "\(name): the same table at the end")
        }
    }
}
