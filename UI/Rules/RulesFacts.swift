// RulesFacts.swift
// =====================================================================
// Every NUMBER the Rules pages quote, read from where the game keeps it (D-152).
//
// A rules page that says "three to two" while the engine pays six to five is worse than
// no page. So the pages do not write their numbers: they ask for them here, and here they
// are read from the engines and from the tables' own data — the blackjack payout from
// `BlackjackRules`, a roulette bet's odds from `RouletteBet`, a Machiavelli card's points
// from `MachiavelliScoring`. Change the rule and the page changes with it.
//
// A few numbers the game keeps PRIVATE, inside a driver or a function (the Draw's raise
// cap, how fast its ante grows, how often a decisive hand comes). Those are written here
// once, each with the name of the test that plays the real driver and fails if the game
// stops agreeing: `RulesFactsTests`. Nothing in `GameEngine` or `GameWorld` was opened up
// to make this file possible.

import Foundation
import GameEngine
import GameWorld

enum RulesFacts {

    // MARK: - Texas Hold'em

    /// Players at a Texas table: the bots it seats, and the player.
    static var texasPlayers: Int { TableRules.classic.personalities.count + 1 }
    /// Hands in a row with nobody folding before the flop that make the next one decisive
    /// at a Fast table (D-037).
    static var texasDecisiveStreak: Int { DecisiveHandBoost().threshold }

    // MARK: - Omaha

    static var omahaPlayers: Int { OmahaTableRules.skypoolMarble.personalities.count + 1 }
    static var omahaEscalation: StakeEscalation { OmahaTableRules.skypoolMarble.escalation }

    // MARK: - Pot Limit (Omaha and Stud)

    /// The worked example of the Pot Limit cap: with `pot` in the middle a player bets
    /// `bet`; the next one may raise TO `cap`, which is the call plus `potAfterCall`.
    /// Pinned by `testThePotLimitExampleIsWhatTheEngineAllows`, which plays it at an Omaha table.
    static let potLimitExample = (pot: 60, bet: 30, cap: 150, potAfterCall: 120)

    // MARK: - Five-Card Draw

    static var drawPlayers: Int { DrawTableRules.riverwoodWhiskey.personalities.count + 1 }
    /// The most cards one exchange may change. Pinned by `testTheDrawExchangesAtMostFourCards`.
    static let drawMaxDiscards = 4
    /// Raises allowed in a betting round after the opening bet, at an ordinary hand and at
    /// a decisive one. Pinned by `testTheDrawTablesPaceIsWhatThePageSays`.
    static let drawRaiseCap = 3
    static let drawDecisiveRaiseCap = 5
    /// How much the ante grows after a hand nobody opened, in percent. Same test.
    static let drawAnteGrowthPercent = 20
    /// A decisive hand comes after this many played hands, or after this many void ones in
    /// a row. Pinned by the same test and by `testADecisiveHandComesEveryFiveToEightPlayedHands`.
    static let drawDecisiveEvery = 5...8
    static let drawDecisiveAfterVoidHands = 3

    // MARK: - Seven-Card Stud

    static var studPlayers: Int { StudTableRules.clockTower.personalities.count + 1 }
    static var studEscalation: StakeEscalation { StudTableRules.clockTower.escalation }
    /// What the House adds for a player who busts every opponent (D-079).
    static var studHousePrize: Int { StudTableRules.clockTower.housePrize }

    // MARK: - Leaving a poker table early (D-099)

    /// The share of their fiches, in percent, that a player takes home on standing up with
    /// `hero` fiches against opponents holding `opponents` in all.
    static func leaveKeptPercent(hero: Int, opponents: Int, eliminated: Int = 0) -> Int {
        let kept = EarlyLeaveRetention.retained(heroStack: hero, aliveOpponentStacks: [opponents],
                                                eliminatedCount: eliminated)
        return Int((Double(kept) * 100 / Double(hero)).rounded())
    }
    /// The three points the page quotes: thirty percent ahead, level, at half or less.
    static var leaveKeptAhead: Int { leaveKeptPercent(hero: 1300, opponents: 1000) }
    static var leaveKeptLevel: Int { leaveKeptPercent(hero: 1000, opponents: 1000) }
    static var leaveKeptBehind: Int { leaveKeptPercent(hero: 500, opponents: 1000) }
    /// The least a player keeps once they have busted an opponent, however far behind.
    static var leaveKeptAfterAKnockout: Int { leaveKeptPercent(hero: 100, opponents: 1000, eliminated: 1) }

    // MARK: - Blackjack

    static var blackjack: BlackjackRules { .standard }
    /// How much of the shoe is dealt before the reshuffle, in percent.
    static var blackjackReshufflePercent: Int { Int((blackjack.penetration * 100).rounded()) }
    /// A wager the page uses as its example — the smallest of the Riverwood's table — and
    /// what a natural wins on it.
    static var blackjackExampleBet: Int { BlackjackTableRules.riverwood.minimumBet }
    static var blackjackExampleNaturalWin: Int {
        blackjackExampleBet * blackjack.naturalPayoutNumerator / blackjack.naturalPayoutDenominator
    }
    /// The most hands a round can grow to by splitting.
    static var blackjackMaxHands: Int { blackjack.maxSplits + 1 }

    // MARK: - Roulette

    static var roulettePockets: Int { RouletteLayout.pocketCount }
    static var rouletteReds: Int { RouletteBet.red.covered.count }
    static var rouletteBlacks: Int { RouletteBet.black.covered.count }
    /// A bet of this kind as the table offers it: the first on the felt.
    static func rouletteBet(_ kind: RouletteBet.Kind) -> RouletteBet? {
        RouletteBoard.allBets.first { $0.kind == kind }
    }
    /// The example that explains "pays N to 1": a dozen, staked with the Riverwood's minimum.
    static var rouletteExample: (odds: Int, stake: Int, wins: Int) {
        let odds = RouletteBet.dozen(1).oddsToOne
        let stake = RouletteTableRules.riverwood.minimumBet
        return (odds, stake, stake * odds)
    }

    // MARK: - Machiavelli

    static var machiavelliHandSize: Int { MachiavelliTableRules.clockTower.handSize }
    static var machiavelliAcePoints: Int { MachiavelliScoring.cardValue(Card(.ace, .spades)) }
    static var machiavelliFacePoints: Int { MachiavelliScoring.cardValue(Card(.king, .spades)) }
    static var machiavelliPipPoints: Int { MachiavelliScoring.cardValue(Card(.seven, .spades)) }
    /// The most a loser takes back of the buy-in, in percent (D-075).
    static var machiavelliRefundPercent: Int { Int((MachiavelliRefund.maxFraction * 100).rounded()) }

    // MARK: - Shared

    /// How much a stake grows at each step of an escalation, in percent.
    static func growthPercent(_ escalation: StakeEscalation) -> Int {
        Int(((escalation.factor - 1) * 100).rounded())
    }
}
