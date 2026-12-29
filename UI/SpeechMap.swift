// SpeechMap.swift
// =====================================================================
// THE authoritative event → speech-source mapping (D-029). One pure function is
// the single source of truth for who speaks each moment: the pre-recorded
// croupier (a vo_it_*.mp3), the VoiceOver synthesizer (localized text), both (the
// croupier first, then synthesis for content that can't be pre-recorded, like the
// concrete flop cards), or neither.
//
// Two layers, testable without localization (as in M1.6):
//   1. `plan(for:heroSeatID:names:)` — PURE: event → `SpeechPlan` (a croupier
//      SoundID and/or a resolved `SynthLine`). This IS the table.
//   2. `text(for:)` — renders a `SynthLine` into a localized, Italian-phonetic
//      string.
//
// Physical table sounds, effects, ambient and bot voices are NOT here — they are
// the non-spoken layer owned by `AudioScore`/`AudioDirector`. This file governs
// only the two SPEAKING systems, so no event is ever spoken by both croupier and
// synthesis about the same thing (see CONVENTIONS §4, D-029).

import Foundation
import GameWorld
import GameEngine
import Audio

/// The spoken output for one event: at most a croupier line and a synthesis line.
/// When both are present the croupier plays first and the synthesis follows at
/// the end of the mp3 (the conductor enforces the order).
public struct SpeechPlan: Equatable, Sendable {
    public var croupier: SoundID?
    public var synthesis: SynthLine?
    /// The synthesis to speak IF `croupier`'s file is missing from the bundle
    /// (mp3→speech fallback, D-030). Ignored once the mp3 is present.
    public var croupierFallback: SynthLine?
    public init(croupier: SoundID? = nil, synthesis: SynthLine? = nil, croupierFallback: SynthLine? = nil) {
        self.croupier = croupier
        self.synthesis = synthesis
        self.croupierFallback = croupierFallback
    }
    public static let silent = SpeechPlan()
}

/// A synthesis line, resolved to concrete data (names/cards) but not yet
/// localized. Only content the croupier cannot pre-record appears here.
public enum SynthLine: Equatable, Sendable {
    /// The human's own two hole cards.
    case heroCards([Card])
    /// The concrete community cards just revealed (flop = 3, turn/river = 1).
    case communityCards([Card])
    /// Context added after "it's your turn", only when there is something to call.
    case yourTurnContext(toCall: Int, pot: Int)
    /// A seat's revealed hand at showdown — spoken as its COMBINATION plus a
    /// relevant kicker, never card-by-card (D-045). Carries the evaluated best five
    /// so the description can be derived.
    case shown(who: String, category: HandCategory, bestFive: [Card])
    /// The human won the pot (with the winning hand's best five if it went to
    /// showdown, so the combination + kicker can be spoken). `decider` is the card that
    /// won it, only when a losing hand was described with the same words (D-136).
    case heroWon(category: HandCategory?, bestFive: [Card]?, decider: Rank? = nil)
    /// What the hand actually PUT IN THE PLAYER'S POCKET, net of what they staked
    /// (D-087). Deliberately NOT taken from a `potAwarded` amount: a hand awards one
    /// pot per contribution level — even an uncontested blind hand produces two
    /// (D-031) — so no single event's amount is what the player won, and a wrong
    /// number spoken aloud is worse than none.
    case heroNetWin(chips: Int)
    /// Someone else won the pot. `decider` as for `heroWon`.
    case otherWon(who: String, category: HandCategory?, bestFive: [Card]?, decider: Rank? = nil)
    /// Two or more players tied for the pot, all with the same combination (D-045).
    case splitWon(who: String, category: HandCategory?, bestFive: [Card]?)
    case sessionWon
    case sessionLost
    /// An opponent's action, attributed by their on-screen seat number (D-031).
    case opponentAction(seat: Int, action: ActedAction)
    /// Fallback for the (not-yet-produced) button-role mp3: "sei sul bàtton".
    case roleButton
}

public enum SpeechMap {

    /// PURE: the authoritative spoken plan for one event. Cross-event detail that
    /// a single event can't carry (e.g. the winner's hand category at pot time) is
    /// left `nil` here and enriched by the stateful consumer before rendering.
    public static func plan(for payload: EventPayload, heroSeatID: Int, names: [Int: String]) -> SpeechPlan {
        func name(_ id: Int) -> String { names[id] ?? "\(id)" }
        switch payload {

        case .handBegan:
            // The generic small/big-blind announcements are gone (D-031); the
            // human's role is announced separately via `roleAnnouncement`.
            return SpeechPlan(croupier: SoundCatalog.voHandStart)

        case let .privateHoleCards(seatID, cards) where seatID == heroSeatID:
            return SpeechPlan(synthesis: .heroCards(cards))

        case let .streetOpened(street, cards):
            switch street {
            case .flop:  return SpeechPlan(croupier: SoundCatalog.voFlop,  synthesis: .communityCards(cards))
            case .turn:  return SpeechPlan(croupier: SoundCatalog.voTurn,  synthesis: .communityCards(cards))
            case .river: return SpeechPlan(croupier: SoundCatalog.voRiver, synthesis: .communityCards(cards))
            case .preflop: return .silent
            }

        case let .playerActed(seatID, action):
            let opponent = seatID != heroSeatID
            if isAllIn(action) {
                // The croupier calls the all-in; opponents also get an attribution
                // synthesis after it (D-031). The hero's own all-in is croupier-only.
                return SpeechPlan(croupier: SoundCatalog.voActionAllIn,
                                  synthesis: opponent ? .opponentAction(seat: seatID, action: action) : nil)
            }
            // Opponents' ordinary actions fill the acoustic gap with a synthesis
            // (D-031); the human's own action stays silent (physical sounds only).
            return opponent ? SpeechPlan(synthesis: .opponentAction(seat: seatID, action: action)) : .silent

        case let .handShown(seatID, _, category, bestFive):
            // voShowdown is a once-per-hand cue: the conductor de-dupes it across
            // the several handShown events; each still reads its own COMBINATION
            // (plus a relevant kicker), never card-by-card (D-045).
            return SpeechPlan(croupier: SoundCatalog.voShowdown,
                              synthesis: .shown(who: name(seatID), category: category, bestFive: bestFive))

        case let .potAwarded(_, _, winnerSeatIDs):
            // The croupier voice is once-per-hand (the conductor de-dupes across
            // main + side pots — the "broken record" fix). Category is nil here and
            // filled in by the consumer from the tracked showdown, if any.
            let split = winnerSeatIDs.count > 1
            let croupier = split ? SoundCatalog.voSplitPot : SoundCatalog.voPotAwarded
            let synthesis: SynthLine = winnerSeatIDs.contains(heroSeatID)
                ? .heroWon(category: nil, bestFive: nil)
                : .otherWon(who: winnerSeatIDs.map(name).joined(separator: ", "), category: nil, bestFive: nil)
            return SpeechPlan(croupier: croupier, synthesis: synthesis)

        default:
            // Session start/end, hole-cards-dealt (public), opponents' non-all-in
            // actions, hero's own action, busts, joins/leaves → no spoken layer.
            return .silent
        }
    }

    /// The role announcement at the start of a hand, PERSONAL to the human (D-031):
    /// their own role if they have one (small blind / big blind / button), else
    /// silence — never the generic "small blind, big blind" of before. The button
    /// mp3 isn't produced yet, so it declares a synthesis fallback (D-030).
    public static func roleAnnouncement(for payload: EventPayload, heroSeatID: Int) -> SpeechPlan {
        guard case let .handBegan(_, _, buttonSeatID, sbSeatID, bbSeatID, _, _, _) = payload else { return .silent }
        if heroSeatID == sbSeatID { return SpeechPlan(croupier: SoundCatalog.voBlindSmall) }
        if heroSeatID == bbSeatID { return SpeechPlan(croupier: SoundCatalog.voBlindBig) }
        if heroSeatID == buttonSeatID {
            return SpeechPlan(croupier: SoundCatalog.voRoleButton, croupierFallback: .roleButton)
        }
        return .silent
    }

    /// The pot's line, knowing the hands turned up at this showdown: who won, with what
    /// and — when the words alone do not explain it — with which kickers (D-136, D-138).
    static func potLine(winners: [Int], shown: ShownHands, heroSeatID: Int, names: [Int: String]) -> SynthLine? {
        guard let winner = winners.first else { return nil }   // in a split all share the same hand
        func name(_ id: Int) -> String { names[id] ?? "\(id)" }
        let hand = shown[winner]
        if winners.count > 1 {
            return .splitWon(who: winners.map(name).joined(separator: ", "),
                             category: hand?.category, bestFive: hand?.bestFive)
        }
        let decider = shown.decider(for: winner)
        return winner == heroSeatID
            ? .heroWon(category: hand?.category, bestFive: hand?.bestFive, decider: decider)
            : .otherWon(who: name(winner), category: hand?.category, bestFive: hand?.bestFive, decider: decider)
    }

    /// True for any all-in action (call/bet/raise that put the seat all-in).
    static func isAllIn(_ action: ActedAction) -> Bool {
        switch action {
        case .folded, .checked: return false
        case let .called(_, a), let .bet(_, _, a), let .raised(_, _, a): return a
        }
    }

    // MARK: - Rendering

    /// Renders a synthesis line into a localized, Italian-phonetic string.
    public static func text(for line: SynthLine) -> String {
        switch line {
        case let .heroCards(cards):
            return uiLocalized("announce.hero.cards", CardText.spoken(cards))
        case let .communityCards(cards):
            // Just the concrete cards; the croupier already said "flop"/"turn"/etc.
            return CardText.spoken(cards)
        case let .yourTurnContext(toCall, pot):
            return uiLocalized("announce.your.turn.context", toCall, pot)
        case let .shown(who, category, bestFive):
            return uiLocalized("announce.shown", who, handDescription(category: category, bestFive: bestFive))
        case let .heroNetWin(chips):
            return uiLocalized("announce.hero.net.win", chips)
        case let .heroWon(category, bestFive, decider):
            if let category, let bestFive {
                return uiLocalized("announce.hero.won.category",
                                   handDescription(category: category, bestFive: bestFive, through: decider))
            }
            return uiLocalized("announce.hero.won")
        case let .otherWon(who, category, bestFive, decider):
            if let category, let bestFive {
                return uiLocalized("announce.other.won.category", who,
                                   handDescription(category: category, bestFive: bestFive, through: decider))
            }
            return uiLocalized("announce.other.won", who)
        case let .splitWon(who, category, bestFive):
            if let category, let bestFive {
                return uiLocalized("announce.split.won", who, handDescription(category: category, bestFive: bestFive))
            }
            return uiLocalized("announce.split.won.nohand", who)
        case .sessionWon:
            return uiLocalized("announce.session.won")
        case .sessionLost:
            return uiLocalized("announce.session.lost")
        case let .opponentAction(seat, action):
            return opponentActionText(seat: seat, action: action)
        case .roleButton:
            return uiLocalized("announce.role.button")
        }
    }

    /// "giocatore N …" attributed by the on-screen seat number (D-031). Poker
    /// verbs stay Italian where natural (passa/chiama/rilancia); fold/all-in are
    /// rendered phonetically (foulda / ol-in).
    private static func opponentActionText(seat: Int, action: ActedAction) -> String {
        if isAllIn(action) { return uiLocalized("announce.opp.allin", seat) }
        switch action {
        case .folded:  return uiLocalized("announce.opp.fold", seat)
        case .checked: return uiLocalized("announce.opp.check", seat)
        case .called:  return uiLocalized("announce.opp.call", seat)
        case let .bet(to, _, _), let .raised(to, _, _): return uiLocalized("announce.opp.raise", seat, to)
        }
    }

    static func categoryText(_ category: HandCategory) -> String {
        uiLocalized("hand.category.\(category.rawValue)")
    }

    /// The showdown-friendly spoken description of a made hand: its COMBINATION,
    /// plus the relevant kicker only where a kicker can decide the hand (pair, two
    /// pair, three of a kind) — never card-by-card (D-045). Shared by the poker games.
    ///
    /// `bestFive` is the evaluated best five, ordered combination-first (as
    /// `HandRank.cards`), so the combination and kicker ranks read straight off it.
    ///
    /// `decider` is the card that won it, when the words alone do not say
    /// (`ShownHands.decider`): the kickers are then named down to that one — "carta alta
    /// asso, kicker re", "coppia di assi, kicker re e nove" (D-138).
    static func handDescription(category: HandCategory, bestFive: [Card], through decider: Rank? = nil) -> String {
        guard bestFive.count == 5 else { return categoryText(category) }
        let (made, kickers, usual) = parts(category: category, bestFive: bestFive)
        func plur(_ r: Rank) -> String { uiLocalized("card.rank.plural.\(r.rawValue)") }
        // Straight/flush "to the X" needs Italian elision (al re / all'asso).
        func highPhrase(_ base: String, _ r: Rank) -> String {
            uiLocalized(italianVowelInitial(r) ? base + ".vowel" : base, singular(r))
        }
        let combination: String
        switch category {
        case .highCard:      combination = uiLocalized("hand.desc.highcard", singular(made[0]))
        case .pair:          combination = uiLocalized("hand.desc.pair", plur(made[0]))
        case .twoPair:       combination = uiLocalized("hand.desc.twopair", plur(made[0]), plur(made[1]))
        case .threeOfAKind:  combination = uiLocalized("hand.desc.trips", plur(made[0]))
        case .straight:      combination = highPhrase("hand.desc.straight", made[0])
        case .flush:         combination = highPhrase("hand.desc.flush", made[0])
        case .fullHouse:     combination = uiLocalized("hand.desc.fullhouse", plur(made[0]), plur(made[1]))
        case .fourOfAKind:   combination = uiLocalized("hand.desc.quads", plur(made[0]))
        case .straightFlush: combination = highPhrase("hand.desc.straightflush", made[0])
        case .royalFlush:    combination = uiLocalized("hand.desc.royal")
        }
        let deciding = decider.flatMap { kickers.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        return withKickers(kickers.prefix(max(usual, deciding)).map(singular), after: combination)
    }

    /// "…, kicker re", "…, kicker re e nove", "…, kicker re, donna e nove": the word once,
    /// then the ranks by name, with no articles (D-138).
    private static func withKickers(_ names: [String], after combination: String) -> String {
        guard let last = names.last else { return combination }
        guard names.count > 1 else { return uiLocalized("hand.desc.kicker", combination, last) }
        let list = uiLocalized("hand.desc.kickers.and", names.dropLast().joined(separator: ", "), last)
        return uiLocalized("hand.desc.kickers", combination, list)
    }

    private static func singular(_ r: Rank) -> String { uiLocalized("card.rank.\(r.rawValue)") }

    /// The ranks a hand's description NAMES, in comparison order. Two hands of the same
    /// category with the same ones sound identical: `ShownHands` asks this to know
    /// whether the winner's line needs its reason (D-136). The description is built from
    /// the same parts, so the two can never disagree.
    static func describedRanks(category: HandCategory, bestFive: [Card]) -> [Rank] {
        guard bestFive.count == 5 else { return [] }
        let (made, kickers, usual) = parts(category: category, bestFive: bestFive)
        return made + kickers.prefix(usual)
    }

    /// A made hand in comparison order: the ranks its combination is called by, the
    /// kickers after them, and how many of those are said at every showdown (D-045).
    private static func parts(category: HandCategory, bestFive: [Card]) -> (made: [Rank], kickers: [Rank], usual: Int) {
        let ranks = bestFive.map(\.rank)
        switch category {
        case .highCard, .flush: return ([ranks[0]], Array(ranks[1...]), 0)
        case .pair:             return ([ranks[0]], Array(ranks[2...]), 1)
        case .twoPair:          return ([ranks[0], ranks[2]], [ranks[4]], 1)
        case .threeOfAKind:     return ([ranks[0]], Array(ranks[3...]), 1)
        case .fourOfAKind:      return ([ranks[0]], [ranks[4]], 0)
        case .fullHouse:        return ([ranks[0], ranks[3]], [], 0)
        case .straight, .straightFlush:
            // The straight's true high card: in the A-2-3-4-5 wheel the evaluated cards
            // sort the ace first, but the straight is five-high.
            return ([Set(ranks) == [.ace, .two, .three, .four, .five] ? .five : ranks.max()!], [], 0)
        case .royalFlush:       return ([], [], 0)
        }
    }

    /// The Italian elision variant is picked when the rank's word starts with a vowel —
    /// the only two are "asso" (ace) and "otto" (eight). Decided on the RANK, not the
    /// localized string, so it is correct even when a bundle isn't loaded (tests) and
    /// independent of language (English's variants equal their base).
    private static func italianVowelInitial(_ r: Rank) -> Bool { r == .ace || r == .eight }

    /// The same, knowing the moment: the first opponent's action after the player's own
    /// (`ReplyWatch`) is what the player reacts to, so it is PROMISED — HIGH, never
    /// dropped and re-posted until it is heard (D-120). That one action, and no other:
    /// the rest of the chatter stays where it is.
    public static func priority(for line: SynthLine, answeringThePlayer: Bool) -> AnnouncementPriority {
        if answeringThePlayer, case .opponentAction = line { return .high }
        return priority(for: line)
    }

    /// The same, at a tutorial's table: there EVERY line is promised (D-140). The croupier's
    /// script counts on the player having heard "giocatore 2 chiama", and at that table there
    /// is no burst and no hurry to shed it for. The map still decides, not the point of
    /// delivery (D-094).
    public static func priority(for line: SynthLine, answeringThePlayer: Bool, inATutorial: Bool) -> AnnouncementPriority {
        inATutorial ? .high : priority(for: line, answeringThePlayer: answeringThePlayer)
    }

    /// The announcement priority of a synthesis line (D-032): personal/critical =
    /// high (never dropped); opponent info = medium; secondary description = low.
    public static func priority(for line: SynthLine) -> AnnouncementPriority {
        switch line {
        case .heroCards, .yourTurnContext, .heroWon, .heroNetWin, .splitWon, .sessionWon, .sessionLost, .roleButton:
            return .high
        case .shown:
            // A revealed hand at showdown is HIGH (D-085): it is the information the
            // whole hand was building to, and for a blind player it is the only way to
            // read the opponents. The channel budget may drop chatter, never the result.
            return .high
        case .otherWon:
            return .medium
        case let .opponentAction(_, action) where isAllIn(action):
            return .medium       // the croupier calls it too: above the chatter
        case .opponentAction:
            // D-108: opponent-action chatter is the LOWEST tier — the same ordering the
            // Stud map already uses (D-094). On device the channel saturates, and this
            // used to be MEDIUM while the community board was LOW, so under pressure the
            // player heard "giocatore 2 passa" but not the flop that had just landed.
            return .low
        case .communityCards:
            // The shared board (flop/turn/river) is essential information the player
            // cannot otherwise get except by manually focusing the board element, so it
            // outranks chatter (D-108). MEDIUM, the analog of Stud's up-cards (D-094) —
            // below the player's own cards/turn/result (HIGH), above opponent chatter.
            return .medium
        }
    }
}
