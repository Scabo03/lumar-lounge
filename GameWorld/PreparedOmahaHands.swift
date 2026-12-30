// PreparedOmahaHands.swift
// =====================================================================
// The prepared hands of the Skypool's tutorial: Omaha Pot Limit at the Marble table (D-142,
// D-156). The same two pieces as the Riverwood's (`PreparedHands.swift`): a PREPARED DECK
// per hand, in the order the engine deals it, and a SCRIPTED PROVIDER per opponent in place
// of the bot.
//
// The producer still knows nothing: the driver plays the hand at code speed and narrates it
// with the events it always emits (principles 4 and 14). No seed is passed anywhere, and no
// table played for chips can receive any of this (principle 13, and its one declared
// exception).
//
// GameWorld only: the hands are data of the world, exactly as written in
// docs/tutorial/copione-omaha.md, and `PreparedOmahaHandsTests` plays every one of them.

import Foundation
import GameEngine

/// An Omaha opponent that does what is written for it, in the order it is asked.
public final class ScriptedOmahaActionProvider: OmahaActionProvider {
    private var remaining: [OmahaAction]

    public init(_ actions: [OmahaAction]) { remaining = actions }

    public func provideAction(for context: OmahaBotContext) async -> OmahaAction {
        guard !remaining.isEmpty else { return context.legal.canCheck ? .check : .fold }
        return remaining.removeFirst()
    }
}

/// One prepared hand of Omaha.
public struct PreparedOmahaHand: Sendable {
    /// The top of the deck, in the order the engine deals: one card each for FOUR rounds
    /// starting from the small blind, then flop, turn, river.
    public let deck: [Card]
    /// What each opponent does, by seat id, in the order it is asked.
    public let opponents: [Int: [OmahaAction]]
    /// What the script asks the PLAYER to do. Nothing plays these but the tests that prove
    /// the hand: at the table the player presses the buttons.
    public let hero: [OmahaAction]
}

/// A prepared Omaha table: who sits where, with how much, and the hands in order.
public struct PreparedOmahaTable: Sendable {
    public let chips: Int
    public let smallBlind: Int
    public let bigBlind: Int
    /// Where the button is for the first hand; it moves on by itself, as at any table.
    public let firstButton: Int
    public let hands: [PreparedOmahaHand]

    /// The table's driver: the player at seat 0 answering through `hero`, three scripted
    /// opponents at seats 1–3, each with its actions for all the hands in one list. No stake
    /// escalation: a tutorial plays the plain rules, at the blinds it names.
    public func makeDriver<Hero: OmahaActionProvider & Sendable>(hero: Hero) -> OmahaSessionDriver {
        var seats = [OmahaSeatAssignment(position: 0, playerID: 0, chips: chips, provider: hero)]
        for seat in 1...3 {
            let actions = hands.flatMap { $0.opponents[seat] ?? [] }
            seats.append(OmahaSeatAssignment(position: seat, playerID: seat, chips: chips,
                                             provider: ScriptedOmahaActionProvider(actions)))
        }
        return OmahaSessionDriver(capacity: 4, seats: seats, buttonPosition: firstButton,
                                  smallBlind: smallBlind, bigBlind: bigBlind)
    }

    /// The deck of a hand, ready for `OmahaSessionDriver.playHand(deck:)`.
    public func deck(forHand index: Int) -> Deck { Deck(arranged: hands[index].deck) }
}

/// The prepared hands of the Skypool's tutorial, as written in docs/tutorial/copione-omaha.md.
public enum SkypoolTutorialHands {

    private static func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }

    /// Omaha Pot Limit: three hands. The button starts at the Ragazzo (seat 1), so the player
    /// is first out of the blinds, then big blind, then small blind.
    ///
    /// Seats: 0 the player, 1 il Ragazzo, 2 il Professionista, 3 lo Squalo.
    public static let omaha = PreparedOmahaTable(
        chips: 2000, smallBlind: 20, bigBlind: 40, firstButton: 1,
        hands: [
            // 1 · two from the hand, three from the board. Four hearts lie on the board and the
            //     player holds one: no flush. A set of queens beats kings and nines.
            //     Dealt from the small blind (seat 2): 2, 3, 0, 1.
            PreparedOmahaHand(
                deck: cards("K♦ J♣ Q♠ 8♣  9♣ 8♦ 7♠ 6♦  6♠ 5♣ Q♦ 3♠  3♣ 3♦ A♥ 2♦  Q♥ 9♥ 4♥  2♥  K♠"),
                opponents: [1: [.fold],
                            2: [.call, .check, .check, .bet(60)],
                            3: [.check, .check, .check, .fold]],
                hero: [.call, .check, .check, .call]),
            // 2 · the ceiling. The nut flush on the flop — two spades from the hand, three from
            //     the board — and the pot, 160, is the most that can be bet. Everyone folds.
            //     Dealt from the small blind (seat 3): 3, 0, 1, 2.
            PreparedOmahaHand(
                deck: cards("Q♦ A♠ 10♣ K♥  J♦ K♠ 8♥ Q♣  7♣ J♠ 6♥ 7♦  4♦ 10♦ 4♠ 6♣  9♠ 5♠ 2♠"),
                opponents: [1: [.call, .fold],
                            2: [.call, .fold],
                            3: [.call, .check, .fold]],
                hero: [.check, .bet(160)]),
            // 3 · folding. Four cards that do not work together, and a pot-sized raise in front.
            //     Dealt from the small blind (the player, seat 0): 0, 1, 2, 3.
            PreparedOmahaHand(
                deck: cards("K♣ 9♦ 7♥ A♦  8♦ 6♠ 4♣ A♣  5♥ 3♥ J♥ K♦  2♠ 2♣ 10♠ Q♦"),
                opponents: [1: [.fold],
                            2: [.fold],
                            3: [.raise(140)]],
                hero: [.fold]),
        ])
}
