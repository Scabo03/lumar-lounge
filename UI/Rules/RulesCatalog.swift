// RulesCatalog.swift
// =====================================================================
// The eight pages of the Rules section, written out as data (D-152).
//
// Each statement here is a string key and the numbers it quotes. The words are in the
// localization tables; the numbers are in `RulesFacts`, read from the engines. What every
// page says was checked against the engine that plays the game, and where the app departs
// from the rules a player may know from elsewhere, the page states the app's:
// the departures are listed in docs/reports/2026-12-skypool-clocktower/regole-scostamenti.md.
//
// The pages DESCRIBE rules. They never say which move is the good one (D-072, D-091):
// a guardian test scans their strings for the vocabulary of advice.

import Foundation
import GameEngine
import GameWorld

enum RulesCatalog {

    /// The pages, in tile order.
    static let pages: [RulesPage] = RulesPageID.allCases.map(page)

    static func page(_ id: RulesPageID) -> RulesPage {
        switch id {
        case .hands: return hands
        case .texas: return texas
        case .omaha: return omaha
        case .draw: return draw
        case .stud: return stud
        case .blackjack: return blackjack
        case .roulette: return roulette
        case .machiavelli: return machiavelli
        }
    }

    // MARK: - Building blocks

    private static func text(_ key: String, _ numbers: Int...) -> RulesItem {
        .text(key: key, numbers: numbers)
    }

    /// Statements numbered from one under a section's key — `<key>.1`, `<key>.2`, … — none
    /// of which quotes a number.
    private static func statements(_ key: String, _ count: Int) -> [RulesItem] {
        (1...count).map { .text(key: "\(key).\($0)", numbers: []) }
    }

    private static func section(_ key: String, _ items: [RulesItem]) -> RulesSection {
        RulesSection(key: key, items: items)
    }

    private static func c(_ rank: Rank, _ suit: Suit) -> Card { Card(rank, suit) }

    // MARK: - What two or more pages share

    /// Standing up from a poker table before the game is over (D-086, D-099): the same
    /// rule at all four games, so the same section on all four pages.
    private static var leavingAPokerTable: RulesSection {
        section("rules.poker.leave", [
            text("rules.poker.leave.1"),
            text("rules.poker.leave.2"),
            text("rules.poker.leave.3"),
            text("rules.poker.leave.4", RulesFacts.leaveKeptAhead, RulesFacts.leaveKeptLevel, RulesFacts.leaveKeptBehind),
            text("rules.poker.leave.5", RulesFacts.leaveKeptAfterAKnockout),
            text("rules.poker.leave.6"),
        ])
    }

    /// How the Pot Limit cap is worked out: the same at Omaha and at the Stud.
    private static var potLimit: [RulesItem] {
        let example = RulesFacts.potLimitExample
        return [
            text("rules.potlimit.1"),
            text("rules.potlimit.2"),
            text("rules.potlimit.3", example.pot, example.bet, example.cap, example.potAfterCall),
            text("rules.potlimit.4"),
            text("rules.potlimit.5"),
        ]
    }

    // MARK: - The poker hands

    /// The ten categories from the top, each with a hand that makes it. The ORDER is the
    /// engine's (`HandCategory`), and a test checks every hand is what it stands for.
    static let rankingExamples: [[Card]] = [
        [c(.ace, .spades), c(.king, .spades), c(.queen, .spades), c(.jack, .spades), c(.ten, .spades)],
        [c(.nine, .hearts), c(.eight, .hearts), c(.seven, .hearts), c(.six, .hearts), c(.five, .hearts)],
        [c(.king, .spades), c(.king, .hearts), c(.king, .diamonds), c(.king, .clubs), c(.four, .spades)],
        [c(.queen, .spades), c(.queen, .hearts), c(.queen, .diamonds), c(.seven, .clubs), c(.seven, .spades)],
        [c(.ace, .diamonds), c(.jack, .diamonds), c(.eight, .diamonds), c(.six, .diamonds), c(.two, .diamonds)],
        [c(.ten, .clubs), c(.nine, .diamonds), c(.eight, .spades), c(.seven, .hearts), c(.six, .clubs)],
        [c(.eight, .spades), c(.eight, .hearts), c(.eight, .diamonds), c(.king, .clubs), c(.five, .spades)],
        [c(.jack, .spades), c(.jack, .diamonds), c(.four, .hearts), c(.four, .clubs), c(.ace, .spades)],
        [c(.ace, .spades), c(.ace, .hearts), c(.king, .diamonds), c(.nine, .clubs), c(.four, .spades)],
        [c(.ace, .hearts), c(.queen, .spades), c(.nine, .diamonds), c(.six, .clubs), c(.three, .spades)],
    ]

    private static var hands: RulesPage {
        let ranking = rankingExamples.enumerated().map { RulesItem.ranking(position: $0.offset + 1, cards: $0.element) }
        return RulesPage(id: .hands, sections: [
            section("rules.hands.intro", statements("rules.hands.intro", 3)),
            section("rules.hands.ranking", ranking + [text("rules.hands.ranking.ace")]),
            section("rules.hands.cards", statements("rules.hands.cards", 4)),
            section("rules.hands.kicker", statements("rules.hands.kicker", 6) + [
                // Two pairs of aces with the king level: the nine decides, and the game's
                // own line names the kickers down to it.
                .kickers(key: "rules.hands.kicker.example",
                         winner: [c(.ace, .spades), c(.ace, .hearts), c(.king, .diamonds), c(.nine, .clubs), c(.four, .spades)],
                         loser: [c(.ace, .diamonds), c(.ace, .clubs), c(.king, .spades), c(.eight, .hearts), c(.four, .diamonds)]),
            ]),
            section("rules.hands.split", [
                text("rules.hands.split.1"),
                .tie(key: "rules.hands.split.example",
                     first: [c(.ten, .clubs), c(.nine, .diamonds), c(.eight, .spades), c(.seven, .hearts), c(.six, .clubs)],
                     second: [c(.ten, .diamonds), c(.nine, .spades), c(.eight, .hearts), c(.seven, .clubs), c(.six, .diamonds)]),
                text("rules.hands.split.2"),
                text("rules.hands.split.3"),
                text("rules.hands.split.4"),
            ]),
        ])
    }

    // MARK: - Texas Hold'em

    private static var texas: RulesPage {
        RulesPage(id: .texas, sections: [
            section("rules.texas.goal", statements("rules.texas.goal", 3)),
            section("rules.texas.flow", statements("rules.texas.flow", 6)),
            section("rules.texas.moves", statements("rules.texas.moves", 5)),
            section("rules.texas.limit", statements("rules.texas.limit", 4)),
            section("rules.texas.special", [
                text("rules.texas.special.1", RulesFacts.texasPlayers),
                text("rules.texas.special.2", RulesFacts.texasDecisiveStreak),
                text("rules.texas.special.3"),
            ]),
            leavingAPokerTable,
        ])
    }

    // MARK: - Omaha

    private static var omaha: RulesPage {
        let escalation = RulesFacts.omahaEscalation
        return RulesPage(id: .omaha, sections: [
            section("rules.omaha.goal", statements("rules.omaha.goal", 2)),
            section("rules.omaha.two", [
                text("rules.omaha.two.1"),
                text("rules.omaha.two.2"),
                // Four hearts on the board, one in hand: a flush at Texas, nothing here.
                .omaha(key: "rules.omaha.two.example",
                       hole: [c(.ace, .hearts), c(.queen, .spades), c(.jack, .diamonds), c(.eight, .clubs)],
                       board: [c(.king, .hearts), c(.nine, .hearts), c(.six, .hearts), c(.two, .hearts), c(.three, .clubs)]),
                text("rules.omaha.two.3"),
            ]),
            section("rules.omaha.flow", statements("rules.omaha.flow", 4)),
            section("rules.omaha.pot", [text("rules.omaha.pot.1")] + potLimit),
            section("rules.omaha.special", [
                text("rules.omaha.special.1", RulesFacts.omahaPlayers),
                text("rules.omaha.special.2", escalation.interval, RulesFacts.growthPercent(escalation)),
            ]),
            leavingAPokerTable,
        ])
    }

    // MARK: - Five-Card Draw

    private static var draw: RulesPage {
        RulesPage(id: .draw, sections: [
            section("rules.draw.goal", statements("rules.draw.goal", 2)),
            section("rules.draw.flow", [
                text("rules.draw.flow.1"),
                text("rules.draw.flow.2"),
                text("rules.draw.flow.3", RulesFacts.drawMaxDiscards),
                text("rules.draw.flow.4"),
            ]),
            section("rules.draw.open", statements("rules.draw.open", 2)),
            section("rules.draw.dq", statements("rules.draw.dq", 4)),
            section("rules.draw.prog", statements("rules.draw.prog", 3)),
            section("rules.draw.limit", [
                text("rules.draw.limit.1"),
                text("rules.draw.limit.2", RulesFacts.drawRaiseCap),
                text("rules.draw.limit.3"),
            ]),
            section("rules.draw.special", [
                text("rules.draw.special.1", RulesFacts.drawPlayers),
                text("rules.draw.special.2", RulesFacts.drawAnteGrowthPercent),
                text("rules.draw.special.3", RulesFacts.drawRaiseCap, RulesFacts.drawDecisiveRaiseCap),
                text("rules.draw.special.4", RulesFacts.drawDecisiveEvery.lowerBound, RulesFacts.drawDecisiveEvery.upperBound,
                     RulesFacts.drawDecisiveAfterVoidHands),
            ]),
            leavingAPokerTable,
        ])
    }

    // MARK: - Seven-Card Stud

    private static var stud: RulesPage {
        let escalation = RulesFacts.studEscalation
        return RulesPage(id: .stud, sections: [
            section("rules.stud.goal", statements("rules.stud.goal", 2)),
            section("rules.stud.ante", statements("rules.stud.ante", 4)),
            section("rules.stud.streets", statements("rules.stud.streets", 5)),
            section("rules.stud.up", statements("rules.stud.up", 2)),
            section("rules.stud.pot", [text("rules.stud.pot.1")] + potLimit),
            section("rules.stud.special", [
                text("rules.stud.special.1", RulesFacts.studPlayers),
                text("rules.stud.special.2", escalation.interval, RulesFacts.growthPercent(escalation)),
                text("rules.stud.special.3", RulesFacts.studHousePrize),
            ]),
            leavingAPokerTable,
        ])
    }

    // MARK: - Blackjack

    private static var blackjack: RulesPage {
        let rules = RulesFacts.blackjack
        return RulesPage(id: .blackjack, sections: [
            section("rules.blackjack.goal", statements("rules.blackjack.goal", 2)),
            section("rules.blackjack.values", statements("rules.blackjack.values", 3) + [
                text("rules.blackjack.values.4", rules.deckCount, RulesFacts.blackjackReshufflePercent),
            ]),
            section("rules.blackjack.flow", statements("rules.blackjack.flow", 5)),
            section("rules.blackjack.natural", [
                text("rules.blackjack.natural.1", rules.naturalPayoutNumerator, rules.naturalPayoutDenominator,
                     RulesFacts.blackjackExampleBet, RulesFacts.blackjackExampleNaturalWin),
                text("rules.blackjack.natural.2"),
                text("rules.blackjack.natural.3"),
                text("rules.blackjack.natural.4"),
            ]),
            section("rules.blackjack.moves", statements("rules.blackjack.moves", 4) + [
                text("rules.blackjack.moves.5", rules.maxSplits, RulesFacts.blackjackMaxHands),
                text("rules.blackjack.moves.6"),
                text("rules.blackjack.moves.7"),
                text("rules.blackjack.moves.8"),
                text("rules.blackjack.moves.9"),
            ]),
            section("rules.blackjack.dealer", statements("rules.blackjack.dealer", 4)),
            section("rules.blackjack.special", statements("rules.blackjack.special", 3)),
        ])
    }

    // MARK: - Roulette

    /// The bets of the felt, by family, in the order the table itself reads them: the ones
    /// placed most often first (`RouletteBet.frequencyRank`). A test checks that every kind
    /// the board offers is in one family, and only one.
    static let rouletteFamilies: [(key: String, kinds: [RouletteBet.Kind])] = [
        ("rules.roulette.bet.color", [.red, .black]),
        ("rules.roulette.bet.parity", [.even, .odd]),
        ("rules.roulette.bet.half", [.low, .high]),
        ("rules.roulette.bet.dozen", [.dozen]),
        ("rules.roulette.bet.column", [.column]),
        ("rules.roulette.bet.split", [.split]),
        ("rules.roulette.bet.street", [.street]),
        ("rules.roulette.bet.corner", [.corner]),
        ("rules.roulette.bet.sixline", [.sixLine]),
        ("rules.roulette.bet.straight", [.straight]),
    ]

    private static var roulette: RulesPage {
        let example = RulesFacts.rouletteExample
        return RulesPage(id: .roulette, sections: [
            section("rules.roulette.goal", [
                text("rules.roulette.goal.1"),
                text("rules.roulette.goal.2", RulesFacts.roulettePockets, RulesFacts.rouletteReds, RulesFacts.rouletteBlacks),
            ]),
            section("rules.roulette.flow", statements("rules.roulette.flow", 4)),
            section("rules.roulette.bets", [text("rules.roulette.bets.1", example.odds, example.stake, example.wins)]
                    + rouletteFamilies.map { RulesItem.payout(key: $0.key, kinds: $0.kinds) }),
            section("rules.roulette.zero", statements("rules.roulette.zero", 4)),
            section("rules.roulette.special", statements("rules.roulette.special", 2)),
        ])
    }

    // MARK: - Machiavelli

    private static var machiavelli: RulesPage {
        RulesPage(id: .machiavelli, sections: [
            section("rules.machiavelli.goal", [
                text("rules.machiavelli.goal.1"),
                text("rules.machiavelli.goal.2", MachiavelliConstants.deckCount, MachiavelliConstants.totalCards),
                text("rules.machiavelli.goal.3", RulesFacts.machiavelliHandSize),
                text("rules.machiavelli.goal.4"),
            ]),
            section("rules.machiavelli.melds", [
                text("rules.machiavelli.melds.1", MachiavelliConstants.minMeldSize),
                .meld(key: "rules.machiavelli.melds.2", cards: [c(.seven, .spades), c(.seven, .hearts), c(.seven, .diamonds)]),
                .meld(key: "rules.machiavelli.melds.3", cards: [c(.five, .hearts), c(.six, .hearts), c(.seven, .hearts), c(.eight, .hearts)]),
                .meld(key: "rules.machiavelli.melds.4", cards: [c(.queen, .spades), c(.king, .spades), c(.ace, .spades)]),
            ]),
            section("rules.machiavelli.turn", statements("rules.machiavelli.turn", 6)),
            section("rules.machiavelli.end", statements("rules.machiavelli.end", 3)),
            section("rules.machiavelli.out", statements("rules.machiavelli.out", 2)),
            section("rules.machiavelli.points", [
                text("rules.machiavelli.points.1"),
                text("rules.machiavelli.points.2", RulesFacts.machiavelliAcePoints, RulesFacts.machiavelliFacePoints,
                     RulesFacts.machiavelliPipPoints, MachiavelliScoring.outBonus),
                text("rules.machiavelli.points.3"),
            ]),
            section("rules.machiavelli.special", [
                text("rules.machiavelli.special.1"),
                text("rules.machiavelli.special.2", MachiavelliRefund.scoreFloor, MachiavelliRefund.scoreCeiling,
                     RulesFacts.machiavelliRefundPercent),
                text("rules.machiavelli.special.3"),
            ]),
        ])
    }
}
