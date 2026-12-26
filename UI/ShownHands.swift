// ShownHands.swift
// =====================================================================
// The hands turned up at one showdown, and WHY the best of them won (D-136).
//
// A hand is announced as its combination plus the kicker that usually matters
// (D-045), never card by card. That leaves a hole: two hands can be described with
// the very same words and one of them still win — an ace on the board makes
// everybody "ace high". A sighted player looks at the cards and sees the king; a
// blind player heard three identical lines and then a winner, with no reason. So
// where the words are the same, the winner's line names the kickers down to the one
// that decided (D-138).
//
// Pure, and shared by the four poker games: each keeps one per hand, and its own
// speech map builds the line from it.

import GameEngine

struct ShownHands: Equatable, Sendable {

    struct Hand: Equatable, Sendable {
        let category: HandCategory
        /// The evaluated best five, in the order hands are compared: the combination
        /// first, then the kickers from the highest down (as `HandRank.cards`).
        let bestFive: [Card]
    }

    private var bySeat: [Int: Hand] = [:]

    init() {}

    subscript(seat: Int) -> Hand? { bySeat[seat] }

    mutating func show(seat: Int, category: HandCategory, bestFive: [Card]) {
        bySeat[seat] = Hand(category: category, bestFive: bestFive)
    }

    mutating func clear() { bySeat.removeAll() }

    /// The card that won it, when the words alone do not say: the first rank, in
    /// comparison order, at which the winner beats the CLOSEST losing hand that was
    /// described exactly like theirs. nil when nobody's hand was described like theirs —
    /// the line already explains itself — and when the hands are identical, which is a
    /// split and has its own line.
    ///
    /// The closest losing hand of all is always among those described alike: what a
    /// description names comes first in the comparison, so a hand that differs there is
    /// further away than one that differs only later.
    func decider(for winner: Int) -> Rank? {
        guard let won = bySeat[winner] else { return nil }
        let words = SpeechMap.describedRanks(category: won.category, bestFive: won.bestFive)
        let best = won.bestFive.map(\.rank)
        let closest = bySeat.filter { $0.key != winner }.values
            .filter { $0.category == won.category
                && SpeechMap.describedRanks(category: $0.category, bestFive: $0.bestFive) == words }
            .map { $0.bestFive.map(\.rank) }
            .filter { $0.lexicographicallyPrecedes(best) }
            .max { $0.lexicographicallyPrecedes($1) }
        guard let closest else { return nil }
        return zip(best, closest).first { $0 != $1 }?.0
    }
}
