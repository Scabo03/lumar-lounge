// ClosingCallAmountTests.swift
// =====================================================================
// The action that ENDS a hand reports what the seat put in — not what its stack became (D-157).
//
// A driver used to read the fiches of an action off the seat's stack, before and after. But
// the engine pays the pot in the same step that ends the hand: when the last action was a
// call by the seat that then won, its stack had already grown by the pot, and the event said
// "called −180". The tables showed it: the pot dropped to nothing for the whole showdown, and
// the winner's fiches were there before anyone had said who won. Found writing the Omaha
// tutorial, where the player's last call of the first hand wins it.
//
// Each driver is held here to a hand that ends that way. (The Omaha's is in
// `PreparedOmahaHandsTests`; the Stud's comes with its prepared hands.)

import XCTest
@testable import GameWorld
@testable import GameEngine

private actor Scripted: ActionProvider, DrawActionProvider {
    private var actions: [Action] = []
    private var drawActions: [DrawAction] = []
    private var discards: [[Card]] = []

    init(_ actions: [Action]) { self.actions = actions }
    init(draw actions: [DrawAction], discards: [[Card]]) {
        self.drawActions = actions
        self.discards = discards
    }

    func provideAction(for context: BotContext) async -> Action { actions.isEmpty ? .fold : actions.removeFirst() }
    func provideAction(for context: DrawBotContext) async -> DrawAction {
        drawActions.isEmpty ? .fold : drawActions.removeFirst()
    }
    func provideDiscards(for context: DrawDrawContext) async -> [Card] { discards.isEmpty ? [] : discards.removeFirst() }
}

final class ClosingCallAmountTests: XCTestCase {

    private func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }

    func testTexasTheWinnersLastCallIsWhatItPutIn() async throws {
        // The first hand of the Riverwood's tutorial, with one change: on the river the Sasso
        // bets again, and the player calls — and wins, kings over nines.
        let table = PreparedHoldemTable(
            chips: 1000, smallBlind: 20, bigBlind: 40, firstButton: 1,
            hands: [PreparedHoldemHand(
                deck: cards("A♣ J♦ K♠ 10♥ 9♣ 8♦ Q♠ 4♥  9♠ 5♦ 2♣  K♥  3♦"),
                opponents: [1: [.fold], 2: [.call, .check, .bet(60), .bet(100)], 3: [.check, .check, .fold]],
                hero: [.call, .check, .call, .call])])
        let driver = table.makeDriver(hero: Scripted(table.hands[0].hero))
        let stream = await driver.events(as: .player(0))
        let listening = Task { () -> [EventPayload] in
            var seen: [EventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }
        let outcome = try await driver.playHand(deck: table.deck(forHand: 0))
        await driver.endSession()
        XCTAssertEqual(outcome.result.payouts, [0: 440], "The player wins the whole pot.")
        let last = await listening.value.compactMap { payload -> ActedAction? in
            if case let .playerActed(0, action) = payload { return action }
            return nil
        }.last
        XCTAssertEqual(last, .called(amount: 100, isAllIn: false))
    }

    func testDrawTheWinnersLastCallIsWhatItPutIn() async throws {
        // The first deal of the Riverwood's tutorial with other replacements: the player stays
        // on a pair of kings, the Sasso makes three tens — and it is the Sasso who calls last.
        let table = PreparedDrawTable(
            chips: 2000, ante: 25, smallBet: 50, bigBet: 100, firstButton: 2,
            deals: [PreparedDrawDeal(
                deck: cards("Q♠ K♠ A♣ 10♠  J♦ K♦ J♠ 10♥  7♥ 9♣ 8♦ A♦  5♠ 6♥ 5♥ 7♣  2♣ 3♦ 2♠ 4♠  8♠ 4♦ Q♥  10♦ 5♣"),
                opponents: [1: [.fold], 2: [.call, .call], 3: [.check, .fold]],
                opponentDiscards: [2: cards("7♣ 4♠")],
                hero: [.bet, .bet],
                heroDiscards: cards("9♣ 6♥ 3♦"))])
        let deal = table.deals[0]
        let driver = table.makeDriver(hero: Scripted(draw: deal.hero, discards: [deal.heroDiscards ?? []]))
        let stream = await driver.events(as: .player(0))
        let listening = Task { () -> [DrawEventPayload] in
            var seen: [DrawEventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }
        let outcome = try await driver.playHand(deck: table.deck(forDeal: 0))
        await driver.endSession()
        XCTAssertEqual(outcome.result.payouts.keys.sorted(), [2], "The Sasso wins with three tens.")
        let last = await listening.value.compactMap { payload -> DrawActedAction? in
            if case let .playerActed(2, action, _) = payload { return action }
            return nil
        }.last
        XCTAssertEqual(last, .called(amount: 100, isAllIn: false))
    }
}
