// PreparedStudHands.swift
// =====================================================================
// The prepared hands and the scripted opponents of the Seven-Card Stud tutorial (D-142):
// the Stud half of what `PreparedHands.swift` is for the three Riverwood tutorials.
//
// The same two pieces, for the same reason — a recorded phrase says "three kings", so the
// cards must be those and the opponents must do what the phrase says they do:
//
//  • a PREPARED DECK per hand, in the order the Stud engine deals it, handed to the driver
//    as an override of that single hand (`StudSessionDriver.playHand(deck:)`);
//  • a SCRIPTED PROVIDER per opponent, in place of the bot.
//
// THE PRODUCER STILL KNOWS NOTHING (principles 4 and 14): the driver does not know it is in
// a tutorial and narrates the hand with the events it always emits. NO SEED IS PASSED
// ANYWHERE: this is, with the Riverwood's, the one place where cards are not random, and a
// table played for chips cannot receive any of it.
//
// HOW A STUD DECK IS WRITTEN. Stud has no button: the engine always deals from the first
// seat, the player's. Third street is one DOWN card each for two rounds, then one UP card
// each; fourth, fifth and sixth are one UP card to every seat still in the hand, in seat
// order; seventh is one DOWN card each. A seat that has folded gets nothing more, so the
// cards after a fold belong to the seats that are left.
//
// GameWorld only. `PreparedStudHandsTests` plays every hand written here.

import Foundation
import GameEngine

// MARK: - Scripted opponents

/// A Stud opponent that does what is written for it, in the order it is asked. When its
/// list is over it checks if it can and folds otherwise; the driver makes whatever it
/// answers legal, as it always does.
public final class ScriptedStudActionProvider: StudActionProvider {
    private var remaining: [StudAction]

    public init(_ actions: [StudAction]) { remaining = actions }

    public func provideAction(for context: StudBotContext) async -> StudAction {
        guard !remaining.isEmpty else { return context.legal.canCheck ? .check : .fold }
        return remaining.removeFirst()
    }
}

// MARK: - Seven-Card Stud

/// One prepared hand of Seven-Card Stud.
public struct PreparedStudHand: Sendable {
    /// The top of the deck, in the order the engine deals: two rounds of down cards and one
    /// of up cards from the first seat, then one card per street to every seat still in.
    public let deck: [Card]
    /// What each opponent does, by seat id, in the order it is asked.
    public let opponents: [Int: [StudAction]]
    /// What the script asks the PLAYER to do. Nothing plays these but the tests that prove
    /// the hand: at the table the player presses the buttons.
    public let hero: [StudAction]
}

/// A prepared Stud table: who sits where, with how much, at which stakes, and the hands in
/// order.
public struct PreparedStudTable: Sendable {
    public let chips: Int
    public let ante: Int
    public let bringIn: Int
    public let bet: Int
    public let hands: [PreparedStudHand]

    /// The table's driver: the player at seat 0 answering through `hero`, the Studente at
    /// seat 1 and the Professore at seat 2, both scripted. Each opponent gets its actions
    /// for ALL the hands in one list: the hands are played in order and never branch, since
    /// the player can only make the move the script asks for. No stake escalation: a
    /// tutorial plays the plain rules, at the stakes it names.
    public func makeDriver<Hero: StudActionProvider & Sendable>(hero: Hero) -> StudSessionDriver {
        var seats = [StudSeatAssignment(position: 0, playerID: 0, chips: chips, provider: hero)]
        for seat in 1...2 {
            let actions = hands.flatMap { $0.opponents[seat] ?? [] }
            seats.append(StudSeatAssignment(position: seat, playerID: seat, chips: chips,
                                            provider: ScriptedStudActionProvider(actions)))
        }
        return StudSessionDriver(capacity: 3, seats: seats, ante: ante, bringIn: bringIn, bet: bet,
                                 escalation: .none)
    }

    /// The deck of a hand, ready for `StudSessionDriver.playHand(deck:)`.
    public func deck(forHand index: Int) -> Deck { Deck(arranged: hands[index].deck) }
}

// MARK: - The tutorials of the ClockTower

/// The prepared hands of the ClockTower's tutorials.
public enum ClockTowerTutorialHands {

    /// Seven-Card Stud: two hands, at the stakes and with the stack of the ClockTower's own
    /// table (ante 25, bring-in 25, bet 50, three thousand fiches), so that every figure the
    /// player hears in the lesson is one they will find again when they sit down for chips.
    ///
    /// In both hands the Studente shows the lowest card and pays the bring-in, the Professore
    /// speaks first and the player second.
    public static let stud = PreparedStudTable(
        chips: 3000, ante: 25, bringIn: 25, bet: 50,
        hands: [
            // 1 · from third to seventh street. Two kings down: call, check. The third king
            //     comes up on fifth: the Studente, a pair of fives showing, bets 50, and the
            //     player raises to 120 (the minimum is 100, the ceiling 300). On sixth the
            //     Studente shows two pair: check, and check again on seventh. Three kings
            //     beat eights and fives.
            PreparedStudHand(
                deck: cards("K♣ Q♦ Q♠  K♥ J♠ 10♦  9♦ 5♣ A♥") +     // third: down, down, up
                      cards("4♠ 8♥ J♣") +                          // fourth
                      cards("K♠ 5♦ 6♥") +                          // fifth
                      cards("7♣ 8♠") +                             // sixth: the Professore is out
                      cards("2♦ 3♣"),                              // seventh, down
                opponents: [1: [.check, .check, .bet(50), .call, .check, .check],
                            2: [.call, .check, .fold]],
                hero: [.call, .check, .raise(120), .check, .check]),
            // 2 · reading the others' cards. Two sixes down: call the bring-in. On fourth the
            //     Professore shows two aces and bets 100: fold. The hand runs to a showdown
            //     without the player, and the two aces are all the Professore has.
            PreparedStudHand(
                deck: cards("6♣ 10♣ K♥  6♦ 10♥ 9♣  J♠ 4♦ A♠") +    // third: down, down, up
                      cards("3♥ Q♣ A♦") +                          // fourth
                      cards("8♦ 7♠") +                             // fifth: the player is out
                      cards("3♠ 4♣") +                             // sixth
                      cards("9♥ 2♥"),                              // seventh, down
                opponents: [1: [.check, .call, .check, .check, .check],
                            2: [.call, .bet(100), .check, .check, .check]],
                hero: [.call, .fold]),
        ])

    private static func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }
}
