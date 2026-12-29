// PreparedHands.swift
// =====================================================================
// Prepared hands and scripted opponents: what a TUTORIAL plays (D-142).
//
// A tutorial is a guided game at the real table. The croupier's phrases are recorded, and a
// recorded phrase says "two aces": so the cards must be those, to the card, and the opponents
// must do what the script says they do. Two pieces make that so, both here:
//
//  • a PREPARED DECK per hand — the cards in the order the engine deals them — handed to the
//    driver as an override of that single hand, the way the decisive hand's doubled blinds
//    are (D-037);
//  • a SCRIPTED PROVIDER per opponent, in place of the bot: it answers with the next action
//    written for it. When its list is over it checks if it can and folds otherwise, and the
//    driver makes whatever it answers legal, as it always does.
//
// THE PRODUCER STILL KNOWS NOTHING. The driver does not know it is in a tutorial, plays the
// hand at code speed, and narrates it with the events it always emits: what a step is, when
// the croupier speaks and what the player may press all live in the consumer (principles 4
// and 14). The player answers through the same human provider as at any table.
//
// THE ONE PLACE WHERE CARDS ARE NOT RANDOM. No seed is passed anywhere, so principle 13
// stands to the letter; in spirit this is its one declared exception. A table played for
// chips cannot receive any of this: only the tutorial's table is built from these values.
//
// GameWorld only: the hands of the three Riverwood tutorials are data of the world, exactly
// as written in docs/tutorial/copione-*.md, and `PreparedHandsTests` plays every one of them.

import Foundation
import GameEngine

// MARK: - Scripted opponents

/// A Texas opponent that does what is written for it, in the order it is asked.
public final class ScriptedActionProvider: ActionProvider {
    private var remaining: [Action]

    public init(_ actions: [Action]) { remaining = actions }

    public func provideAction(for context: BotContext) async -> Action {
        guard !remaining.isEmpty else { return context.legal.canCheck ? .check : .fold }
        return remaining.removeFirst()
    }
}

/// A Draw opponent that does what is written for it: its betting actions, and its exchanges.
public final class ScriptedDrawActionProvider: DrawActionProvider {
    private var actions: [DrawAction]
    private var discards: [[Card]]

    public init(actions: [DrawAction], discards: [[Card]] = []) {
        self.actions = actions
        self.discards = discards
    }

    public func provideAction(for context: DrawBotContext) async -> DrawAction {
        guard !actions.isEmpty else { return context.legal.canCheck ? .check : .fold }
        return actions.removeFirst()
    }

    public func provideDiscards(for context: DrawDrawContext) async -> [Card] {
        discards.isEmpty ? [] : discards.removeFirst()
    }
}

// MARK: - Texas Hold'em

/// One prepared hand of Texas Hold'em.
public struct PreparedHoldemHand: Sendable {
    /// The top of the deck, in the order the engine deals: one card each for two rounds
    /// starting from the small blind, then flop, turn, river.
    public let deck: [Card]
    /// What each opponent does, by seat id, in the order it is asked.
    public let opponents: [Int: [Action]]
    /// What the script asks the PLAYER to do. Nothing plays these but the tests that prove
    /// the hand: at the table the player presses the buttons.
    public let hero: [Action]
}

/// A prepared Texas table: who sits where, with how much, and the hands in order.
public struct PreparedHoldemTable: Sendable {
    public let chips: Int
    public let smallBlind: Int
    public let bigBlind: Int
    /// Where the button is for the first hand; it moves on by itself, as at any table.
    public let firstButton: Int
    public let hands: [PreparedHoldemHand]

    /// The table's driver: the player at seat 0 answering through `hero`, three scripted
    /// opponents at seats 1–3. Each opponent gets its actions for ALL the hands in one list:
    /// the hands are played in order and never branch, since the player can only make the
    /// move the script asks for.
    public func makeDriver<Hero: ActionProvider & Sendable>(hero: Hero) -> SessionDriver {
        var seats = [SeatAssignment(position: 0, playerID: 0, chips: chips, provider: hero)]
        for seat in 1...3 {
            let actions = hands.flatMap { $0.opponents[seat] ?? [] }
            seats.append(SeatAssignment(position: seat, playerID: seat, chips: chips,
                                        provider: ScriptedActionProvider(actions)))
        }
        return SessionDriver(capacity: 4, seats: seats, buttonPosition: firstButton,
                             smallBlind: smallBlind, bigBlind: bigBlind)
    }

    /// The deck of a hand, ready for `SessionDriver.playHand(deck:)`.
    public func deck(forHand index: Int) -> Deck { Deck(arranged: hands[index].deck) }
}

// MARK: - Five-Card Draw

/// One prepared deal of Five-Card Draw.
public struct PreparedDrawDeal: Sendable {
    /// The top of the deck: one card each for five rounds starting from the seat left of
    /// the button, then the replacements, in the order the seats draw.
    public let deck: [Card]
    /// Each opponent's betting actions, by seat id, in the order it is asked.
    public let opponents: [Int: [DrawAction]]
    /// Each opponent's exchange, by seat id (absent: it never reaches the draw).
    public let opponentDiscards: [Int: [Card]]
    /// What the script asks the PLAYER to do — for the tests that prove the deal.
    public let hero: [DrawAction]
    /// The cards the script asks the player to exchange (nil: the deal never reaches the draw).
    public let heroDiscards: [Card]?
}

/// A prepared Draw table.
public struct PreparedDrawTable: Sendable {
    public let chips: Int
    public let ante: Int
    public let smallBet: Int
    public let bigBet: Int
    public let firstButton: Int
    public let deals: [PreparedDrawDeal]

    /// The table's driver. No progressive ante and no decisive hand: a tutorial plays the
    /// plain rules, at the stakes it names.
    public func makeDriver<Hero: DrawActionProvider & Sendable>(hero: Hero) -> DrawSessionDriver {
        var seats = [DrawSeatAssignment(position: 0, playerID: 0, chips: chips, provider: hero)]
        for seat in 1...3 {
            let actions = deals.flatMap { $0.opponents[seat] ?? [] }
            let discards = deals.compactMap { $0.opponentDiscards[seat] }
            seats.append(DrawSeatAssignment(position: seat, playerID: seat, chips: chips,
                                            provider: ScriptedDrawActionProvider(actions: actions, discards: discards)))
        }
        return DrawSessionDriver(capacity: 4, seats: seats, buttonPosition: firstButton,
                                 ante: ante, smallBet: smallBet, bigBet: bigBet,
                                 progressiveAnte: false, decisiveHands: false)
    }

    public func deck(forDeal index: Int) -> Deck { Deck(arranged: deals[index].deck) }
}

// MARK: - Blackjack

/// A prepared blackjack session: the whole shoe, and what the script asks of the player.
public struct PreparedBlackjackShoe: Sendable {
    public let chips: Int
    /// The wager the script has the player make at every round.
    public let bet: Int
    /// The top of the shoe, round after round: player, dealer up, player, dealer down, then
    /// whatever the round draws.
    public let cards: [Card]
    /// The player's moves, round by round — for the tests that prove the shoe.
    public let rounds: [[BlackjackAction]]

    public func makeDriver<Player: BlackjackActionProvider & Sendable>(rules: BlackjackTableRules,
                                                                       provider: Player) -> BlackjackSessionDriver {
        BlackjackSessionDriver(chips: chips, rules: rules, provider: provider,
                               shoe: Shoe(arranged: cards, deckCount: rules.rules.deckCount,
                                          penetration: rules.rules.penetration))
    }
}

// MARK: - The three tutorials of the Riverwood

/// The prepared hands of the Riverwood's tutorials, as written in the scripts
/// (docs/tutorial/copione-texas.md, copione-draw.md, copione-blackjack.md).
public enum RiverwoodTutorialHands {

    /// Texas Hold'em: three hands. The button starts at the Novizio, so the player is first
    /// out of the blinds, then big blind, then small blind.
    public static let texas = PreparedHoldemTable(
        chips: 1000, smallBlind: 20, bigBlind: 40, firstButton: 1,
        hands: [
            // 1 · call, check, call, check: a pair of kings beats a pair of nines.
            PreparedHoldemHand(
                deck: cards("A♣ J♦ K♠ 10♥ 9♣ 8♦ Q♠ 4♥  9♠ 5♦ 2♣  K♥  3♦"),
                opponents: [1: [.fold],
                            2: [.call, .check, .bet(60), .check],
                            3: [.check, .check, .fold]],
                hero: [.call, .check, .call, .check]),
            // 2 · fold seven-deuce to a raise; the hand runs to a showdown without the player.
            PreparedHoldemHand(
                deck: cards("A♦ 7♦ J♣ 8♣ 10♦ 2♣ J♠ 5♥  10♥ 6♠ 4♣  Q♦  3♥"),
                opponents: [1: [.raise(120), .check, .check, .check],
                            2: [.fold],
                            3: [.call, .check, .check, .check]],
                hero: [.fold]),
            // 3 · raise two aces to 110; everyone folds.
            PreparedHoldemHand(
                deck: cards("A♠ 9♦ K♦ 8♠ A♥ 3♣ J♥ 2♦"),
                opponents: [1: [.fold],
                            2: [.call, .fold],
                            3: [.fold]],
                hero: [.raise(110)]),
        ])

    /// Five-Card Draw: three deals. The button starts at the Sasso, so that in the second
    /// deal the player speaks BEFORE the opener — checks, then calls.
    public static let draw = PreparedDrawTable(
        chips: 2000, ante: 25, smallBet: 50, bigBet: 100, firstButton: 2,
        deals: [
            // 1 · open with a pair of kings, change three, bet three of a kind.
            PreparedDrawDeal(
                deck: cards("Q♠ K♠ A♣ 10♠  J♦ K♦ J♠ 10♥  7♥ 9♣ 8♦ A♦  5♠ 6♥ 5♥ 7♣  2♣ 3♦ 2♠ 4♠  K♣ 8♠ 4♦  Q♥ 5♣"),
                opponents: [1: [.fold], 2: [.call, .call], 3: [.check, .fold]],
                opponentDiscards: [2: cards("7♣ 4♠")],
                hero: [.bet, .bet],
                heroDiscards: cards("9♣ 6♥ 3♦")),
            // 2 · cannot open: check, call the opener, change one, make the flush, bet, re-raise.
            PreparedDrawDeal(
                deck: cards("A♥ K♦ Q♦ A♠  J♥ 10♣ 9♦ A♦  8♥ 7♠ 6♠ K♣  5♥ 4♥ 6♣ 8♣  9♠ 3♣ 2♦ 4♣  2♥  Q♣ 7♦ 3♠"),
                opponents: [1: [.check, .fold], 2: [.check, .fold], 3: [.bet, .raise, .call]],
                opponentDiscards: [3: cards("K♣ 8♣ 4♣")],
                hero: [.check, .call, .bet, .raise],
                heroDiscards: cards("9♠")),
            // 3 · nobody can open: the deal is passed in.
            PreparedDrawDeal(
                deck: cards("9♠ A♠ Q♠ K♥  9♦ J♣ 10♥ 10♦  Q♣ 8♦ 8♣ 7♣  5♦ 6♥ 5♠ 4♠  3♥ 2♣ 3♦ 2♦"),
                opponents: [1: [.check], 2: [.check], 3: [.check]],
                opponentDiscards: [:],
                hero: [.check],
                heroDiscards: nil),
        ])

    /// Blackjack: five rounds at forty, each asking the move basic strategy makes.
    public static let blackjack = PreparedBlackjackShoe(
        chips: 1000, bet: 40,
        cards: cards("9♠ 8♥ 4♦ 10♣ 6♣") +                 // 13 v 8: hit to 19, stand; dealer 18
               cards("6♦ 6♠ 5♣ 10♥ K♠ 8♦") +              // 11 v 6: double to 21; dealer 16, draws, busts
               cards("8♣ 7♦ 8♠ 10♦ 10♠ 4♥ 7♣") +          // 8-8 v 7: split; 18 stands; 12 hits to 19; dealer 17
               cards("A♠ 9♥ K♦ 7♥") +                     // blackjack
               cards("Q♣ K♥ 6♥ 9♦"),                      // 16 v 10: surrender
        rounds: [[.hit, .stand], [.double], [.split, .stand, .hit, .stand], [], [.surrender]])

    /// Reads "K♠ 10♥ 2♣" into cards. A script is written in this notation, and so is this
    /// file: the two can be laid side by side.
    static func cards(_ text: String) -> [Card] {
        text.split(separator: " ").map { token in
            guard let suitMark = token.last, let suit = suit(suitMark), let rank = rank(token.dropLast()) else {
                preconditionFailure("Not a card: \(token)")
            }
            return Card(rank, suit)
        }
    }

    private static func suit(_ mark: Character) -> Suit? {
        switch mark {
        case "♠": return .spades
        case "♥": return .hearts
        case "♦": return .diamonds
        case "♣": return .clubs
        default: return nil
        }
    }

    private static func rank(_ text: Substring) -> Rank? {
        switch text {
        case "A": return .ace
        case "K": return .king
        case "Q": return .queen
        case "J": return .jack
        default: return Int(text).flatMap(Rank.init(rawValue:))
        }
    }
}
