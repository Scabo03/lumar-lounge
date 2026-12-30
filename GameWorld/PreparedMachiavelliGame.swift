// PreparedMachiavelliGame.swift
// =====================================================================
// The prepared game of the Machiavelli tutorial, and its scripted opponent (D-142).
//
// The same two pieces the poker tutorials have in `PreparedHands.swift`, in the shape this
// game needs:
//
//  • a PREPARED SHOE — the two hands and the cards drawn, in the order the driver deals and
//    draws them — handed to the driver as an override of the single hand
//    (`MachiavelliSessionDriver.playHand(shoe:firstToAct:)`);
//  • a SCRIPTED PROVIDER in place of the bot: it does the moves written for it, turn by
//    turn. A move is written as what a player DOES ("lay these", "add this to the run that
//    holds the queen"), not as the table it leaves: so it stays true wherever on the table
//    the player's own combinations have ended up. When its list is over it draws, and the
//    driver makes whatever it answers legal, as it always does.
//
// THE PRODUCER STILL KNOWS NOTHING. The driver does not know it is in a tutorial: it plays
// at code speed and narrates with the events it always emits (principles 4 and 14). What a
// step is, what the player may press and when the custode speaks all live in the consumer.
//
// WHO SITS DOWN. The opponent is ONE, at seat 1, always: the tutorial's table is built from
// this file and never asks the progressive matchmaker (`MachiavelliMatchmaker`, D-070), nor
// reads or advances the games-played counter. That choice is made where a real table is
// built, above the driver; here there is nothing to choose.
//
// THE ONE PLACE WHERE CARDS ARE NOT RANDOM. No seed is passed anywhere (principle 13 stands
// to the letter; in spirit this is its declared exception). Only the tutorial's table is
// built from these values.
//
// GameWorld only. `PreparedMachiavelliGameTests` plays the game and holds it to its script.

import Foundation
import GameEngine

// MARK: - A scripted opponent

/// One thing a scripted Machiavelli opponent does within a turn.
public enum ScriptedMachiavelliMove: Equatable, Sendable {
    /// Lays these cards of its hand as a new combination.
    case lay([Card])
    /// Adds these cards of its hand to the combination on the table that holds `to`.
    case attach([Card], to: Card)
}

/// A Machiavelli opponent that does what is written for it, in the order it is asked.
///
/// Each turn is a list of moves, closed by passing; a turn with no moves draws, and so does
/// every turn after the list is over. A move that cannot be made — the combination it names
/// is not on the table — draws too.
///
/// It does not deliberate, so it does not declare itself a bot: the driver brackets a bot's
/// turn with the "thinking" events that make a long search audible (D-070), and here there
/// is no wait to fill.
public final class ScriptedMachiavelliTurnProvider: MachiavelliTurnProvider {
    private var remaining: [[ScriptedMachiavelliMove]]

    public init(_ turns: [[ScriptedMachiavelliMove]]) { remaining = turns }

    public func provideTurn(for context: MachiavelliBotContext) async -> MachiavelliTurnPlan {
        guard !remaining.isEmpty else { return .drawing(keeping: context.table) }
        let moves = remaining.removeFirst()
        guard !moves.isEmpty else { return .drawing(keeping: context.table) }
        var table = context.table.map(\.cards)
        for move in moves {
            switch move {
            case let .lay(cards):
                table.append(cards)
            case let .attach(cards, anchor):
                guard let index = table.firstIndex(where: { $0.contains(anchor) }) else {
                    return .drawing(keeping: context.table)
                }
                table[index].append(contentsOf: cards)
            }
        }
        return MachiavelliTurnPlan(finalTable: table, terminal: .meld)
    }
}

// MARK: - The prepared game

/// What the script asks the PLAYER to do in one turn.
public enum PreparedMachiavelliTurn: Equatable, Sendable {
    /// Nothing to lay: the player draws.
    case draw
    /// The combinations the player composes in the box, one confirmation each, and then
    /// passes. Each is the cards selected — from the hand and from the table alike — in the
    /// order the box's ribbon offers them: the player's own first, then the table's.
    case lay([[Card]])
}

/// A prepared game of Machiavelli: one hand, which is the whole game (D-075).
public struct PreparedMachiavelliGame: Sendable {
    /// The hands, in seat order: the player's (seat 0), then the opponent's (seat 1).
    public let hands: [[Card]]
    /// The cards drawn from the stock, in the order they are drawn, whoever draws them.
    public let draws: [Card]
    /// Who takes the first turn.
    public let firstToAct: Int
    /// What the opponent does, turn by turn.
    public let opponent: [[ScriptedMachiavelliMove]]
    /// What the script asks the PLAYER to do, turn by turn. Nothing plays these but the
    /// tests that prove the game: at the table the player presses the buttons.
    public let hero: [PreparedMachiavelliTurn]

    /// The shoe, ready for `MachiavelliSessionDriver.playHand(shoe:firstToAct:)`: the hands
    /// in seat order, then the cards drawn, then every other card of the two decks.
    public var shoe: [Card] { MachiavelliRules.shoe(arranged: hands.flatMap { $0 } + draws) }

    /// The table's driver: the player at seat 0 answering through `hero`, one scripted
    /// opponent at seat 1. No seed: the cards come from `shoe`, at `playHand`.
    public func makeDriver<Hero: MachiavelliTurnProvider & Sendable>(hero: Hero) -> MachiavelliSessionDriver {
        precondition(hands.count == 2 && hands[0].count == hands[1].count, "Two hands of the same size.")
        let seats = [
            MachiavelliSeatAssignment(position: 0, playerID: 0, provider: hero),
            MachiavelliSeatAssignment(position: 1, playerID: 1,
                                      provider: ScriptedMachiavelliTurnProvider(opponent)),
        ]
        return MachiavelliSessionDriver(capacity: 2, seats: seats, handSize: hands[0].count)
    }
}

// MARK: - The tutorial of the ClockTower

/// The prepared game of the ClockTower's Machiavelli tutorial, as laid out in
/// docs/reports/2026-12-skypool-clocktower/machiavelli-fatti.md. The tower's other tutorial,
/// the Stud, has its hands in `PreparedStudHands.swift`, where the type is declared.
public extension ClockTowerTutorialHands {

    /// Five turns of the player's against the Studente, who never draws.
    ///
    /// Of the cards written here — twenty-seven: two hands and one card drawn — none appears
    /// twice, so with two decks in the shoe no name is ever ambiguous: every second copy
    /// lies in the stock, under the one card this game draws.
    static let machiavelli = PreparedMachiavelliGame(
        hands: [
            // The player: nothing to lay, and everything one card away.
            cards("K♠  5♥ 7♥ 10♥ A♥  7♦ 8♦ A♦  2♣ 3♣ 5♣ 6♣ 10♣"),
            // The Studente: a run of spades, four nines, four fours, the ace that goes on
            // the player's king, and a king he never gets to lay.
            cards("10♠ J♠ Q♠ A♠  9♠ 9♥ 9♦ 9♣  4♠ 4♥ 4♦ 4♣  K♥"),
        ],
        draws: cards("6♥"),
        firstToAct: 0,
        opponent: [
            [.lay(cards("10♠ J♠ Q♠"))],             // 1 · a run of spades, ten to queen
            [.lay(cards("9♠ 9♥ 9♦ 9♣"))],           // 2 · four nines
            [.lay(cards("4♠ 4♥ 4♦ 4♣"))],           // 3 · four fours
            [.attach(cards("A♠"), to: card("K♠"))], // 4 · his ace on the run the player's king extended
        ],
        hero: [
            // 1 · nothing to lay: draw the six of hearts.
            .draw,
            // 2 · lay five, six and seven of hearts.
            .lay([cards("5♥ 6♥ 7♥")]),
            // 3 · the king on the Studente's run; then a nine out of his four, between the
            //     seven and the eight of diamonds.
            .lay([cards("K♠ 10♠ J♠ Q♠"), cards("7♦ 8♦ 9♦")]),
            // 4 · a four out of his four, among the clubs; the ten off the end of the run
            //     of spades, with the two tens.
            .lay([cards("2♣ 3♣ 5♣ 6♣ 4♣"), cards("10♥ 10♣ 10♠")]),
            // 5 · his ace off the run, with the two aces: the hand is empty.
            .lay([cards("A♥ A♦ A♠")]),
        ])

    private static func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }
    private static func card(_ text: String) -> Card { cards(text)[0] }
}
