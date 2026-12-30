// RulesText.swift
// =====================================================================
// What a Rules item SHOWS and what VoiceOver SAYS of it (D-152). Pure: no SwiftUI here,
// so every page can be rendered and read in a unit test, in both languages.
//
// TWO WRITINGS OF A TEXT. The Italian voice reads an English poker term wrong, so a
// string that carries one has a sibling under `<key>.a11y` with the spelling the game
// already gives that term — "sciodaun", "bàtton", "fohld" (D-054, D-060). `spoken` takes
// the sibling when there is one and the visible string otherwise. No spelling is invented
// here: the terms and their renderings are the ones the tables and the tutorials use.
//
// THE GAME'S OWN WORDS. An example does not describe a hand with words of its own: it asks
// the functions the tables ask at showdown — `SpeechMap.handDescription` for a hand,
// `SpeechMap.potLine` for the winner's line and for a split, `MachiavelliSpeechMap.meldTitle`
// for a combination. The page cannot drift from what the player hears at the table,
// because it is the same code saying it (D-136, D-138).

import Foundation
import GameEngine
import GameWorld

/// One item, ready to be drawn and to be read.
struct RulesRendering: Equatable {
    /// A labelled row of cards drawn under the text.
    struct Row: Equatable {
        let label: String
        let cards: [Card]
    }

    /// A heading inside the item's own frame (a ranking step: "1. Scala reale").
    var title: String?
    /// The statement.
    var body: String
    var rows: [Row] = []
    /// What the game says of the cards shown, wrapped for the eye.
    var said: String?
    /// The whole item as ONE VoiceOver label: statement, cards and the game's words.
    var spoken: String

    /// A plain statement is drawn as text; anything with cards or a heading gets a frame.
    var isFramed: Bool { title != nil || !rows.isEmpty }
}

enum RulesText {

    // MARK: - Strings

    /// The visible string, with its numbers.
    static func visible(_ key: String, _ numbers: [Int] = []) -> String {
        filled(uiLocalized(key), numbers)
    }

    /// What VoiceOver says: the `.a11y` sibling where the table has one, the visible string
    /// where it does not need one.
    static func spoken(_ key: String, _ numbers: [Int] = []) -> String {
        let sibling = key + ".a11y"
        let text = uiLocalized(sibling)
        return filled(text == sibling ? uiLocalized(key) : text, numbers)
    }

    private static func filled(_ format: String, _ numbers: [Int]) -> String {
        numbers.isEmpty ? format : String(format: format, arguments: numbers.map { $0 as CVarArg })
    }

    // MARK: - Pages and tiles

    static func title(of page: RulesPageID) -> String { visible("rules.page.\(page.rawValue).title") }
    static func spokenTitle(of page: RulesPageID) -> String { spoken("rules.page.\(page.rawValue).title") }
    static func blurb(of page: RulesPageID) -> String { visible("rules.page.\(page.rawValue).blurb") }

    /// A tile's VoiceOver label: its title and its blurb, as one element.
    static func tileLabel(of page: RulesPageID) -> String {
        uiLocalized("rules.tile.a11y", spokenTitle(of: page), spoken("rules.page.\(page.rawValue).blurb"))
    }

    /// "Where it is played", from the casinos that host the game; nil for the page of the
    /// hands, which is no game. VoiceOver is given each casino's spoken name (D-060).
    static func hosts(of page: RulesPageID) -> (visible: String, spoken: String)? {
        let casinos = page.hosts
        guard !casinos.isEmpty else { return nil }
        let shown = casinos.map(\.displayName).joined(separator: ", ")
        let said = casinos.map { $0.spokenNameKey.map(uiLocalized) ?? $0.displayName }.joined(separator: ", ")
        return (uiLocalized("rules.page.hosts", shown), uiLocalized("rules.page.hosts", said))
    }

    // MARK: - Items

    static func rendering(of item: RulesItem) -> RulesRendering {
        switch item {
        case let .text(key, numbers):
            return RulesRendering(body: visible(key, numbers), spoken: spoken(key, numbers))

        case let .ranking(position, cards):
            let rank = HandEvaluator.evaluate(cards)
            let name = capitalised(SpeechMap.categoryText(rank.category))
            let definition = RulesItem.definitionKey(of: rank.category)
            return framed(title: uiLocalized("rules.hands.entry.title", position, name),
                          spokenTitle: uiLocalized("rules.hands.entry.title.a11y", position, name),
                          key: definition,
                          rows: [("rules.example.row.cards", rank.cards)],
                          said: SpeechMap.handDescription(category: rank.category, bestFive: rank.cards))

        case let .kickers(key, winner, loser):
            return framed(key: key,
                          rows: [("rules.example.row.winner", winner), ("rules.example.row.loser", loser)],
                          said: showdownLine(hands: [winner, loser], winners: [1]))

        case let .tie(key, first, second):
            return framed(key: key,
                          rows: [("rules.example.row.first", first), ("rules.example.row.second", second)],
                          said: showdownLine(hands: [first, second], winners: [1, 2]))

        case let .omaha(key, hole, board):
            let rank = HandEvaluator.evaluateOmaha(hole: hole, board: board)
            return framed(key: key,
                          rows: [("rules.example.row.hole", hole), ("rules.example.row.board", board)],
                          said: SpeechMap.handDescription(category: rank.category, bestFive: rank.cards))

        case let .payout(key, kinds):
            // What the family covers and what it pays, from a bet of the felt itself.
            let bet = kinds.first.flatMap(RulesFacts.rouletteBet)
            let numbers = [bet?.covered.count ?? 0, bet?.oddsToOne ?? 0]
            return RulesRendering(body: visible(key, numbers), spoken: spoken(key, numbers))

        case let .meld(key, cards):
            // Laid out as the table lays it out: a run in order, the ace at the end it plays.
            let laid = Meld(cards)?.cards ?? cards
            return framed(key: key, rows: [("rules.example.row.cards", laid)],
                          said: MachiavelliSpeechMap.meldTitle(cards))
        }
    }

    /// An item with cards: the statement, the labelled rows, and the game's words.
    private static func framed(title: String? = nil, spokenTitle: String? = nil, key: String,
                               rows: [(label: String, cards: [Card])], said: String?) -> RulesRendering {
        var heard: [String] = []
        if let spokenTitle { heard.append(spokenTitle) }
        heard.append(spoken(key))
        for row in rows {
            heard.append(uiLocalized("rules.example.row.a11y", uiLocalized(row.label), CardText.spoken(row.cards)))
        }
        if let said { heard.append(uiLocalized("rules.example.said.a11y", said)) }
        return RulesRendering(title: title, body: visible(key),
                              rows: rows.map { RulesRendering.Row(label: uiLocalized($0.label), cards: $0.cards) },
                              said: said.map { uiLocalized("rules.example.said", $0) },
                              spoken: heard.joined(separator: " "))
    }

    /// The line a poker table says when these hands are turned up and `winners` take the pot:
    /// the winner's line with its kickers, or the split's. Built by the tables' own functions
    /// from the engine's evaluation, with two of the Riverwood's regulars in the seats.
    static func showdownLine(hands: [[Card]], winners: [Int]) -> String? {
        var shown = ShownHands()
        for (index, cards) in hands.enumerated() {
            let rank = HandEvaluator.evaluate(cards)
            shown.show(seat: index + 1, category: rank.category, bestFive: rank.cards)
        }
        let names = [1: uiLocalized("seat.name.novice"), 2: uiLocalized("seat.name.rock")]
        return SpeechMap.potLine(winners: winners, shown: shown, heroSeatID: 0, names: names).map(SpeechMap.text(for:))
    }

    private static func capitalised(_ text: String) -> String {
        text.prefix(1).uppercased() + text.dropFirst()
    }
}
