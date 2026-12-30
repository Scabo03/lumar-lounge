// PreparedOmahaHandsTests.swift
// =====================================================================
// The prepared hands of the Omaha tutorial, played through their driver (D-142, D-156).
//
// The Skypool's croupier is recorded: she says "four hearts on the board, and you hold one:
// that is not a flush" whatever the table does. So each hand is played here with its
// prepared deck, its scripted opponents and the moves the script asks of the player, and
// held to what docs/tutorial/copione-omaha.md declares — the cards, who acts and for how
// much, the Pot Limit ceiling, the outcome, the fiches. If a rule of the engine changes,
// this fails before anyone hears the croupier say something false.

import XCTest
@testable import GameWorld
@testable import GameEngine

/// The player, played by the script: Sendable, as the human provider is.
private actor ScriptedOmahaHero: OmahaActionProvider {
    private var actions: [OmahaAction]
    /// What the table offered the player at each of their turns: the call, and the window
    /// of a bet or a raise — the numbers the croupier names.
    private(set) var offers: [String] = []

    init(_ actions: [OmahaAction]) { self.actions = actions }

    func provideAction(for context: OmahaBotContext) async -> OmahaAction {
        let legal = context.legal
        var offer = legal.canCheck ? "check" : "call \(legal.callAmount)"
        if legal.canBet { offer += ", bet \(legal.minBetTo)…\(legal.maxBetTo)" }
        if legal.canRaise { offer += ", raise \(legal.minRaiseTo)…\(legal.maxRaiseTo)" }
        offer += ", pot \(context.potSize), stack \(context.heroStack)"
        offers.append(offer)
        return actions.isEmpty ? .fold : actions.removeFirst()
    }

    var isSpent: Bool { actions.isEmpty }
}

final class PreparedOmahaHandsTests: XCTestCase {

    private func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }

    func testASeededOmahaHandIsStillTheSameHand() {
        // The seeded initializer now goes through the one that takes a deck: same seed, same hand.
        let seats = (0..<4).map { OmahaSeat(id: $0, stack: 1000) }
        let a = OmahaHand(seats: seats, buttonIndex: 0, smallBlind: 20, bigBlind: 40, seed: 77)
        var deck = Deck(); deck.shuffle(seed: 77)
        let b = OmahaHand(seats: seats, buttonIndex: 0, smallBlind: 20, bigBlind: 40, deck: deck)
        XCTAssertEqual(a.seats.map(\.holeCards), b.seats.map(\.holeCards))
    }

    func testTheOmahaHandsPlayAsTheScriptSays() async throws {
        let table = SkypoolTutorialHands.omaha
        let hero = ScriptedOmahaHero(table.hands.flatMap(\.hero))
        let driver = table.makeDriver(hero: hero)
        let stream = await driver.events(as: .player(0))
        let listening = Task { () -> [OmahaEventPayload] in
            var seen: [OmahaEventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }

        // Hand 1: call 40, check, check, call 60 — a set of queens beats kings and nines.
        let first = try await driver.playHand(deck: table.deck(forHand: 0))
        XCTAssertEqual(first.result.shownHands[0], cards("Q♠ 7♠ Q♦ A♥"))
        XCTAssertEqual(first.result.board, cards("Q♥ 9♥ 4♥ 2♥ K♠"))
        XCTAssertTrue(first.result.wentToShowdown)
        XCTAssertEqual(Set(first.result.shownHands.keys), [0, 2], "The Ragazzo and the Squalo folded.")
        // FOUR hearts on the board and the ace of hearts in hand: at Hold'em a flush, here not.
        XCTAssertEqual(first.result.board.filter { $0.suit == .hearts }.count, 4)
        XCTAssertEqual(first.result.shownHands[0]?.filter { $0.suit == .hearts }.count, 1)
        XCTAssertEqual(first.result.bestHands[0]?.category, .threeOfAKind)
        XCTAssertEqual(first.result.bestHands[2]?.category, .twoPair)
        XCTAssertEqual(first.result.payouts, [0: 240])
        XCTAssertEqual(first.chipsByPlayer, [0: 2140, 1: 2000, 2: 1900, 3: 1960])

        // Hand 2: the player, big blind, checks, then bets the pot with the nut flush.
        let second = try await driver.playHand(deck: table.deck(forHand: 1))
        XCTAssertFalse(second.result.wentToShowdown)
        XCTAssertEqual(second.result.board, cards("9♠ 5♠ 2♠"))
        XCTAssertEqual(second.result.payouts, [0: 320])
        XCTAssertEqual(second.chipsByPlayer, [0: 2260, 1: 1960, 2: 1860, 3: 1920])

        // Hand 3: the player, small blind, folds to a pot-sized raise.
        let third = try await driver.playHand(deck: table.deck(forHand: 2))
        XCTAssertFalse(third.result.wentToShowdown)
        XCTAssertEqual(third.result.payouts.keys.sorted(), [3])
        XCTAssertEqual(third.chipsByPlayer[0], 2240)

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

        // The player's own four cards, hand by hand.
        let holes = events.compactMap { payload -> [Card]? in
            if case let .privateHoleCards(0, cards) = payload { return cards }
            return nil
        }
        XCTAssertEqual(holes, [cards("Q♠ 7♠ Q♦ A♥"), cards("A♠ K♠ J♠ 10♦"), cards("K♣ 8♦ 5♥ 2♠")])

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
            "2 checks", "3 checks", "0 checks",
            "2 bets to 60", "3 folds", "0 calls 60",
            // hand 2
            "1 calls 40", "2 calls 40", "3 calls 20", "0 checks",
            "3 checks", "0 bets to 160", "1 folds", "2 folds", "3 folds",
            // hand 3
            "2 folds", "3 raises to 140", "0 folds", "1 folds",
        ])

        // What the player was offered at each turn: the numbers the croupier names.
        let offers = await hero.offers
        XCTAssertEqual(offers, [
            // hand 1 — the last turn: the Professionista has bet 60 into 120
            "call 40, raise 80…140, pot 60, stack 2000",
            "check, bet 40…120, pot 120, stack 1960",
            "check, bet 40…120, pot 120, stack 1960",
            "call 60, raise 120…300, pot 180, stack 1960",
            // hand 2 — the option of the big blind, then the pot: 160 and not one fiche more
            "check, raise 80…200, pot 160, stack 2100",
            "check, bet 40…160, pot 160, stack 2100",
            // hand 3 — the Squalo has raised the pot: 120 more to stay
            "call 120, raise 240…460, pot 200, stack 2240",
        ])
    }
}
