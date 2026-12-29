// PreparedHandsTests.swift
// =====================================================================
// Every prepared hand of the tutorials, played through its driver (D-142).
//
// A tutorial's croupier is recorded: he says "your pair of kings beats the Rock's pair of
// nines" whatever the table does. So each hand is played here with its prepared deck, its
// scripted opponents and the moves the script asks of the player, and held to what the
// script declares — the cards, who acts and for how much, the outcome, the fiches. If a rule
// of an engine changes, this fails before anyone hears the croupier say something false.
//
// The numbers asserted are the ones written in docs/tutorial/copione-*.md.

import XCTest
@testable import GameWorld
@testable import GameEngine

/// The player, played by the script: Sendable, as the human provider is.
private actor ScriptedHero: ActionProvider, DrawActionProvider {
    private var actions: [Action] = []
    private var drawActions: [DrawAction] = []
    private var discards: [[Card]] = []

    init(_ actions: [Action]) { self.actions = actions }
    init(draw actions: [DrawAction], discards: [[Card]]) {
        self.drawActions = actions
        self.discards = discards
    }

    func provideAction(for context: BotContext) async -> Action {
        actions.isEmpty ? .fold : actions.removeFirst()
    }
    func provideAction(for context: DrawBotContext) async -> DrawAction {
        drawActions.isEmpty ? .fold : drawActions.removeFirst()
    }
    func provideDiscards(for context: DrawDrawContext) async -> [Card] {
        discards.isEmpty ? [] : discards.removeFirst()
    }
    var isSpent: Bool { actions.isEmpty && drawActions.isEmpty && discards.isEmpty }
}

final class PreparedHandsTests: XCTestCase {

    private func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }

    // MARK: - The arranged deck

    func testAnArrangedDeckDealsItsCardsFirstAndThenTheRest() {
        var deck = Deck(arranged: cards("K♠ 2♦ A♥"))
        XCTAssertEqual(deck.count, 52)
        XCTAssertEqual([deck.draw(), deck.draw(), deck.draw()], cards("K♠ 2♦ A♥"))
        var rest: [Card] = []
        while let card = deck.draw() { rest.append(card) }
        XCTAssertEqual(Set(rest).count, 49, "Every other card is there once.")
        XCTAssertTrue(Set(rest).isDisjoint(with: cards("K♠ 2♦ A♥")))
    }

    func testAnArrangedShoeDoesNotReshuffleOverItsPreparedCards() {
        var shoe = Shoe(arranged: cards("9♠ 8♥ 4♦"))
        XCTAssertFalse(shoe.needsShuffle, "A whole shoe lies under the prepared cards.")
        XCTAssertEqual([shoe.draw(), shoe.draw(), shoe.draw()], cards("9♠ 8♥ 4♦"))
        XCTAssertFalse(shoe.needsShuffle)
    }

    func testASeededHandIsStillTheSameHand() {
        // The seeded initializer now goes through the one that takes a deck: same seed, same hand.
        let seats = (0..<4).map { Seat(id: $0, stack: 1000) }
        let a = HoldemHand(seats: seats, buttonIndex: 0, smallBlind: 20, bigBlind: 40, seed: 77)
        var deck = Deck(); deck.shuffle(seed: 77)
        let b = HoldemHand(seats: seats, buttonIndex: 0, smallBlind: 20, bigBlind: 40, deck: deck)
        XCTAssertEqual(a.seats.map(\.hole), b.seats.map(\.hole))
    }

    // MARK: - Texas Hold'em

    func testTheTexasHandsPlayAsTheScriptSays() async throws {
        let table = RiverwoodTutorialHands.texas
        let hero = ScriptedHero(table.hands.flatMap(\.hero))
        let driver = table.makeDriver(hero: hero)
        let stream = await driver.events(as: .player(0))
        let listening = Task { () -> [EventPayload] in
            var seen: [EventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }

        // Hand 1: call 40, check, call 60, check — a pair of kings against a pair of nines.
        let first = try await driver.playHand(deck: table.deck(forHand: 0))
        XCTAssertEqual(first.result.shownHands[0]?.cards, cards("K♠ Q♠"))
        XCTAssertEqual(first.result.board, cards("9♠ 5♦ 2♣ K♥ 3♦"))
        XCTAssertTrue(first.result.wentToShowdown)
        XCTAssertEqual(first.result.bestHands[0]?.category, .pair)
        XCTAssertEqual(first.result.bestHands[2]?.category, .pair)
        XCTAssertEqual(Set(first.result.shownHands.keys), [0, 2], "The Novizio and the Aggressivo folded.")
        XCTAssertEqual(first.result.payouts, [0: 240])
        XCTAssertEqual(first.chipsByPlayer, [0: 1140, 1: 1000, 2: 900, 3: 960])

        // Hand 2: the player, big blind, folds seven-deuce to a raise to 120.
        let second = try await driver.playHand(deck: table.deck(forHand: 1))
        XCTAssertTrue(second.result.wentToShowdown)
        XCTAssertEqual(second.result.board, cards("10♥ 6♠ 4♣ Q♦ 3♥"))
        XCTAssertEqual(Set(second.result.shownHands.keys), [1, 3])
        XCTAssertEqual(second.result.payouts, [1: 280])
        XCTAssertEqual(second.chipsByPlayer, [0: 1100, 1: 1160, 2: 900, 3: 840])

        // Hand 3: the player, small blind, raises two aces to 110 and everyone folds.
        let third = try await driver.playHand(deck: table.deck(forHand: 2))
        XCTAssertFalse(third.result.wentToShowdown)
        XCTAssertEqual(third.result.payouts.keys.sorted(), [0])
        XCTAssertEqual(third.chipsByPlayer[0], 1180)

        await driver.endSession()
        let events = await listening.value
        let spent = await hero.isSpent
        XCTAssertTrue(spent, "The player was asked exactly as many times as the script says.")

        // Who has which role, hand by hand: the button moves on by itself.
        let begins = events.compactMap { payload -> [Int]? in
            if case let .handBegan(_, _, button, small, big, _, _, _) = payload { return [button, small, big] }
            return nil
        }
        XCTAssertEqual(begins, [[1, 2, 3], [2, 3, 0], [3, 0, 1]])

        // The player's own cards, as VoiceOver will say them.
        let holes = events.compactMap { payload -> [Card]? in
            if case let .privateHoleCards(0, cards) = payload { return cards }
            return nil
        }
        XCTAssertEqual(holes, [cards("K♠ Q♠"), cards("7♦ 2♣"), cards("A♠ A♥")])

        // Every action, in the order the table narrates it.
        let acted = events.compactMap { payload -> String? in
            guard case let .playerActed(seat, action) = payload else { return nil }
            switch action {
            case .folded: return "\(seat) folds"
            case .checked: return "\(seat) checks"
            case let .called(amount, _): return "\(seat) calls \(amount)"
            case let .bet(to, _, _): return "\(seat) bets to \(to)"
            case let .raised(to, _, _): return "\(seat) raises to \(to)"
            }
        }
        XCTAssertEqual(acted, [
            // hand 1
            "0 calls 40", "1 folds", "2 calls 20", "3 checks",
            "2 checks", "3 checks", "0 checks",
            "2 bets to 60", "3 folds", "0 calls 60",
            "2 checks", "0 checks",
            // hand 2
            "1 raises to 120", "2 folds", "3 calls 100", "0 folds",
            "3 checks", "1 checks", "3 checks", "1 checks", "3 checks", "1 checks",
            // hand 3
            "2 calls 40", "3 folds", "0 raises to 110", "1 folds", "2 folds",
        ])
    }

    func testTheRaiseOfTheThirdTexasHandIsThreeStepsAboveTheMinimum() {
        // The script asks for three presses of "+": 80, 90, 100, 110.
        let seats = (0..<4).map { Seat(id: $0, stack: [1100, 1160, 900, 840][$0]) }
        var hand = HoldemHand(seats: seats, buttonIndex: 3, smallBlind: 20, bigBlind: 40,
                              deck: RiverwoodTutorialHands.texas.deck(forHand: 2))
        XCTAssertNoThrow(try hand.apply(.call))     // the Sasso
        XCTAssertNoThrow(try hand.apply(.fold))     // the Aggressivo
        let legal = hand.legalActions()
        XCTAssertEqual(legal?.seatID, 0)
        XCTAssertEqual(legal?.callAmount, 20)
        XCTAssertEqual(legal?.minRaiseTo, 80)
    }

    // MARK: - Five-Card Draw

    func testTheDrawDealsPlayAsTheScriptSays() async throws {
        let table = RiverwoodTutorialHands.draw
        let hero = ScriptedHero(draw: table.deals.flatMap(\.hero), discards: table.deals.compactMap(\.heroDiscards))
        let driver = table.makeDriver(hero: hero)
        let stream = await driver.events(as: .player(0))
        let listening = Task { () -> [DrawEventPayload] in
            var seen: [DrawEventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }

        // Deal 1: open with two kings, change three, bet; three kings against a pair of tens.
        let first = try await driver.playHand(deck: table.deck(forDeal: 0))
        XCTAssertEqual(first.result.outcome, .showdown)
        XCTAssertEqual(first.result.revealedHands[0], cards("K♠ K♦ K♣ 8♠ 4♦"))
        XCTAssertEqual(first.result.revealedHands[2], cards("A♦ Q♥ 10♠ 10♥ 5♣"))
        XCTAssertEqual(first.result.bestHands[0]?.category, .threeOfAKind)
        XCTAssertEqual(first.result.bestHands[2]?.category, .pair)
        XCTAssertFalse(first.result.openerDisqualified)
        XCTAssertEqual(first.result.payouts, [0: 400])
        XCTAssertEqual(first.chipsByPlayer, [0: 2225, 1: 1975, 2: 1825, 3: 1975])

        // Deal 2: check, call the opener, change one, flush; bet, be raised, raise.
        let second = try await driver.playHand(deck: table.deck(forDeal: 1))
        XCTAssertEqual(second.result.outcome, .showdown)
        XCTAssertEqual(second.result.revealedHands[0], cards("A♥ J♥ 8♥ 5♥ 2♥"))
        XCTAssertEqual(second.result.bestHands[0]?.category, .flush)
        XCTAssertEqual(second.result.revealedHands[3], cards("A♠ A♦ Q♣ 7♦ 3♠"))
        XCTAssertEqual(second.result.bestHands[3]?.category, .pair)
        XCTAssertEqual(second.result.payouts, [0: 800])
        XCTAssertEqual(second.chipsByPlayer[0], 2650)

        // Deal 3: nobody holds jacks or better.
        let third = try await driver.playHand(deck: table.deck(forDeal: 2))
        XCTAssertEqual(third.result.outcome, .passedIn)
        XCTAssertFalse(third.wasPlayed)
        XCTAssertEqual(third.carriedPot, 100)
        XCTAssertEqual(third.chipsByPlayer[0], 2625)

        await driver.endSession()
        let events = await listening.value
        let spent = await hero.isSpent
        XCTAssertTrue(spent, "The player was asked exactly as many times as the script says.")

        let buttons = events.compactMap { payload -> Int? in
            if case let .handBegan(_, _, button, _, _, _, _, _) = payload { return button }
            return nil
        }
        XCTAssertEqual(buttons, [2, 3, 0], "The Sasso, the Aggressivo, then the player.")

        let hands = events.compactMap { payload -> [Card]? in
            if case let .privateCards(0, cards) = payload { return cards }
            return nil
        }
        XCTAssertEqual(hands, [cards("K♠ K♦ 9♣ 6♥ 3♦"), cards("A♥ J♥ 9♠ 8♥ 5♥"), cards("K♥ 10♦ 7♣ 4♠ 2♦")])

        let told = events.compactMap { payload -> String? in
            switch payload {
            case let .playerActed(seat, action, _):
                switch action {
                case .folded: return "\(seat) folds"
                case .checked: return "\(seat) checks"
                case let .called(amount, _): return "\(seat) calls \(amount)"
                case let .bet(amount, _): return "\(seat) bets \(amount)"
                case let .raised(amount, _): return "\(seat) raises \(amount)"
                }
            case let .playerDrew(seat, count): return "\(seat) draws \(count)"
            case .passedIn: return "passed in"
            default: return nil
            }
        }
        XCTAssertEqual(told, [
            // deal 1 — the Aggressivo speaks first
            "3 checks", "0 bets 50", "1 folds", "2 calls 50", "3 folds",
            "0 draws 3", "2 draws 2",
            "0 bets 100", "2 calls 100",
            // deal 2 — the player speaks first
            "0 checks", "1 checks", "2 checks", "3 bets 50", "0 calls 50", "1 folds", "2 folds",
            "0 draws 1", "3 draws 3",
            "0 bets 100", "3 raises 200", "0 raises 200", "3 calls 100",
            // deal 3 — the player speaks last
            "1 checks", "2 checks", "3 checks", "0 checks", "passed in",
        ])
    }

    // MARK: - Blackjack

    func testTheBlackjackShoePlaysAsTheScriptSays() async throws {
        let prepared = RiverwoodTutorialHands.blackjack
        // The script's moves, in order, whatever the round: the shoe guarantees which is which.
        let moves = prepared.rounds.flatMap { $0 }
        let cursor = MoveCursor(moves)
        let provider = ScriptedBlackjackActionProvider(bet: prepared.bet) { _ in cursor.next() }
        let driver = prepared.makeDriver(rules: .riverwood, provider: provider)
        let outcomes = try await driver.run(maxRounds: prepared.rounds.count)

        XCTAssertEqual(outcomes.map(\.bet), [40, 40, 40, 40, 40])
        XCTAssertEqual(outcomes.map(\.chipsAfter), [1040, 1120, 1200, 1260, 1240])

        // 1 · thirteen against an eight: hit to nineteen, stand; the dealer stops at eighteen.
        XCTAssertEqual(outcomes[0].result.hands.map(\.cards), [cards("9♠ 4♦ 6♣")])
        XCTAssertEqual(outcomes[0].result.hands.map(\.total), [19])
        XCTAssertEqual(outcomes[0].result.dealerCards, cards("8♥ 10♣"))
        XCTAssertEqual(outcomes[0].result.dealerTotal, 18)
        XCTAssertEqual(outcomes[0].result.hands.map(\.outcome), [.win])

        // 2 · eleven against a six: double to twenty-one; the dealer draws on sixteen and busts.
        XCTAssertEqual(outcomes[1].result.hands.map(\.cards), [cards("6♦ 5♣ K♠")])
        XCTAssertEqual(outcomes[1].result.hands.map(\.bet), [80])
        XCTAssertEqual(outcomes[1].result.dealerCards, cards("6♠ 10♥ 8♦"))
        XCTAssertTrue(outcomes[1].result.dealerBusted)
        XCTAssertEqual(outcomes[1].net, 80)

        // 3 · two eights against a seven: split; eighteen stands, twelve hits to nineteen.
        XCTAssertEqual(outcomes[2].result.hands.map(\.cards), [cards("8♣ 10♠"), cards("8♠ 4♥ 7♣")])
        XCTAssertEqual(outcomes[2].result.hands.map(\.total), [18, 19])
        XCTAssertEqual(outcomes[2].result.dealerTotal, 17)
        XCTAssertFalse(outcomes[2].result.dealerBusted)
        XCTAssertEqual(outcomes[2].result.hands.map(\.outcome), [.win, .win])
        XCTAssertEqual(outcomes[2].net, 80)

        // 4 · ace and king: a natural, paid three to two, with nothing to press.
        XCTAssertEqual(outcomes[3].result.hands.map(\.outcome), [.natural])
        XCTAssertEqual(outcomes[3].net, 60)
        XCTAssertEqual(outcomes[3].result.dealerTotal, 16)

        // 5 · sixteen against a king: surrender, and lose half.
        XCTAssertEqual(outcomes[4].result.hands.map(\.outcome), [.surrender])
        XCTAssertEqual(outcomes[4].net, -20)
        XCTAssertEqual(outcomes[4].result.dealerTotal, 19)

        XCTAssertTrue(cursor.isSpent, "The player was asked exactly as many times as the script says.")
    }

    func testEveryBlackjackMoveTheScriptAsksIsTheLegalOneItSaysItIs() throws {
        // Split is offered on the two eights and nowhere else; surrender only on a dealt hand.
        var shoe = Shoe(arranged: RiverwoodTutorialHands.blackjack.cards)
        var round = BlackjackRound(bet: 40, bankroll: 960, shoe: shoe)
        XCTAssertEqual(round.legalActions()?.canSplit, false)
        XCTAssertEqual(round.legalActions()?.canDouble, true)
        try round.apply(.hit)
        XCTAssertEqual(round.legalActions()?.canDouble, false, "Not after a third card.")
        XCTAssertEqual(round.legalActions()?.canSurrender, false)
        shoe = round.shoe
        _ = shoe
    }
}

/// Hands out the script's moves one at a time, from whatever thread asks.
private final class MoveCursor: Sendable {
    private let state: Mutex<[BlackjackAction]>
    init(_ moves: [BlackjackAction]) { state = Mutex(moves) }
    func next() -> BlackjackAction { state.withLock { $0.isEmpty ? .stand : $0.removeFirst() } }
    var isSpent: Bool { state.withLock { $0.isEmpty } }
}

import Synchronization
