// RulesPage.swift
// =====================================================================
// The Rules section as DATA (D-152): eight pages, each a list of sections, each a list
// of items. Nothing here draws or speaks — `RulesText` turns an item into what is shown
// and what VoiceOver says, and `RulesViews` lays it out.
//
// The pages are data so that their shape can be held to account without a screen: a test
// walks them and checks that every page has its title and its sections, that every key
// exists in both languages, that every example really is the hand it claims to be, and
// that every number is the engine's (`RulesFacts`).
//
// An item is ONE thing to read and, for VoiceOver, one element with one label: a
// statement, or an example with its cards. The cards of an example are drawn for the eye
// and spoken inside the item's own label — never five elements, never a table read cell
// by cell.

import Foundation
import GameEngine
import GameWorld

/// The pages of the Rules section, in the order of their tiles: the hands all four poker
/// games share, then one page per game.
public enum RulesPageID: String, CaseIterable, Equatable, Sendable {
    case hands, texas, omaha, draw, stud, blackjack, roulette, machiavelli
}

/// One page: its tile's title and blurb, and its sections.
struct RulesPage: Equatable, Sendable {
    let id: RulesPageID
    let sections: [RulesSection]

    var titleKey: String { "rules.page.\(id.rawValue).title" }
    var blurbKey: String { "rules.page.\(id.rawValue).blurb" }

    /// Every item of the page, in reading order.
    var items: [RulesItem] { sections.flatMap(\.items) }
}

/// A titled part of a page. The title is a real heading: VoiceOver's rotor moves from one
/// to the next.
struct RulesSection: Equatable, Sendable {
    /// What the section is filed under: its heading is the string `<key>.title`.
    let key: String
    let items: [RulesItem]

    var titleKey: String { key + ".title" }
}

/// One thing to read.
enum RulesItem: Equatable, Sendable {
    /// A statement, with the numbers it quotes (the string's `%d`, in order).
    case text(key: String, numbers: [Int])
    /// One step of the poker ranking: its place from the top, and a hand that makes it.
    /// The category, its name and the words the game says are the engine's and the
    /// showdown's own; only the five cards are written here.
    case ranking(position: Int, cards: [Card])
    /// Two hands of the same combination, the first winning on its kickers (D-138).
    case kickers(key: String, winner: [Card], loser: [Card])
    /// Two hands that are equal card for card: a split pot.
    case tie(key: String, first: [Card], second: [Card])
    /// An Omaha hand read with its rule: two from the hand, three from the board.
    case omaha(key: String, hole: [Card], board: [Card])
    /// A family of roulette bets that cover as many numbers and pay the same.
    case payout(key: String, kinds: [RouletteBet.Kind])
    /// A statement about a Machiavelli combination, with one laid out.
    case meld(key: String, cards: [Card])

    /// What tells this item from the others of its page: its string key (a ranking step
    /// has the key of its definition). It is also the item's identifier on screen.
    var id: String {
        switch self {
        case let .text(key, _), let .kickers(key, _, _), let .tie(key, _, _),
             let .omaha(key, _, _), let .payout(key, _), let .meld(key, _):
            return key
        case let .ranking(_, cards):
            return RulesItem.definitionKey(of: HandEvaluator.evaluate(cards).category)
        }
    }

    /// The string that defines a poker hand category.
    static func definitionKey(of category: HandCategory) -> String {
        "rules.hands.rank.\(category.rawValue)"
    }
}

extension RulesPageID {
    /// The casinos that host this page's game, in home-screen order: read from the registry,
    /// so a table added or moved shows up here by itself. None for the page of the hands.
    var hosts: [Casino] {
        Casinos.all.filter { casino in casino.tables.contains { self.plays($0.game) } }
    }

    private func plays(_ game: CasinoGame) -> Bool {
        switch (self, game) {
        case (.texas, .texas), (.omaha, .omaha), (.draw, .draw), (.stud, .stud),
             (.blackjack, .blackjack), (.roulette, .roulette), (.machiavelli, .machiavelli):
            return true
        default:
            return false
        }
    }
}
