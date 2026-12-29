// DrawSpeechMap.swift
// =====================================================================
// THE authoritative event → speech-source mapping for Five-Card Draw (D-044,
// extends D-029). One pure function decides who speaks each moment: the croupier
// (a vo_it_*.mp3, several of them not produced yet → synthesis fallback, D-030),
// the VoiceOver synthesizer, both, or neither. No event is ever spoken by both
// about the same thing (CONVENTIONS §4).
//
// Distinct from the Texas `SpeechMap` (different events), but it reuses the same
// two-layer, testable shape and the shared croupier voices where they still fit
// (your-turn, all-in, showdown, pot). The rendering (`text`) uses draw.* strings.

import Foundation
import GameWorld
import GameEngine
import Audio

/// The spoken output for one draw event: at most a croupier line and a synthesis
/// line, plus a synthesis fallback if the croupier mp3 isn't bundled yet (D-030).
///
/// `afterClip` is for the two cues a recorded phrase cannot say whole (D-151): the carried
/// pot has an AMOUNT and the disqualification has a SEAT. When the croupier's clip sounds
/// ("Piatto progressivo.") VoiceOver adds what it could not know ("50 fiches"); when there
/// is no file the fallback says everything in one line, as it always did, and `afterClip`
/// is not said. Never both: that would be the repeat D-051 removed.
public struct DrawSpeechPlan: Equatable, Sendable {
    public var croupier: SoundID?
    public var synthesis: DrawSynthLine?
    public var croupierFallback: DrawSynthLine?
    public var afterClip: DrawSynthLine?
    public init(croupier: SoundID? = nil, synthesis: DrawSynthLine? = nil, croupierFallback: DrawSynthLine? = nil,
                afterClip: DrawSynthLine? = nil) {
        self.croupier = croupier
        self.synthesis = synthesis
        self.croupierFallback = croupierFallback
        self.afterClip = afterClip
    }
    public static let silent = DrawSpeechPlan()

    /// What VoiceOver says after the croupier, knowing whether his clip will sound.
    public func synthesis(clipSounds: Bool) -> DrawSynthLine? {
        synthesis ?? (clipSounds ? afterClip : nil)
    }
}

/// A synthesis line for the draw table, resolved to concrete data but not yet
/// localized. Only content the croupier cannot pre-record appears as data.
public enum DrawSynthLine: Equatable, Sendable {
    case ante
    case carriedPot(Int)
    /// Only the amount of the carried pot: what follows the croupier's own "piatto progressivo".
    case carriedAmount(Int)
    case heroCards([Card])
    case heroDrewCards([Card])
    case opponentAction(seat: Int, action: DrawActedAction)
    case opponentDrew(seat: Int, count: Int)
    case yourTurnContext(toCall: Int, pot: Int)
    case drawPhase
    case passedIn
    /// The decisive-hand announcement (D-053), until vo_it_high_stakes_draw.mp3 exists.
    case decisiveHand
    /// A seat's revealed hand at showdown — spoken as its COMBINATION plus a
    /// relevant kicker, never card-by-card (D-045).
    case shown(who: String, category: HandCategory, bestFive: [Card])
    case openersDisqualified(seat: Int)
    /// Only who is disqualified: what follows the croupier's own "apertura senza i fanti".
    case disqualifiedWho(seat: Int)
    case heroWon(category: HandCategory?, bestFive: [Card]?, decider: Rank? = nil)   // decider: D-136
    case otherWon(who: String, category: HandCategory?, bestFive: [Card]?, decider: Rank? = nil)
    case splitWon(who: String, category: HandCategory?, bestFive: [Card]?)
    case sessionWon
    case sessionLost
}

public enum DrawSpeechMap {

    /// PURE: the authoritative spoken plan for one draw event.
    public static func plan(for payload: DrawEventPayload, heroSeatID: Int, names: [Int: String]) -> DrawSpeechPlan {
        func name(_ id: Int) -> String { names[id] ?? "\(id)" }
        switch payload {

        case .handBegan:
            // The croupier calls the ante round (mp3 not produced → synthesis).
            return DrawSpeechPlan(croupier: SoundCatalog.voAnte, croupierFallback: .ante)

        case let .privateCards(seatID, cards) where seatID == heroSeatID:
            return DrawSpeechPlan(synthesis: .heroCards(cards))

        case let .playerActed(seatID, action, _):
            let opponent = seatID != heroSeatID
            if isAllIn(action) {
                return DrawSpeechPlan(croupier: SoundCatalog.voActionAllIn,
                                      synthesis: opponent ? .opponentAction(seat: seatID, action: action) : nil)
            }
            return opponent ? DrawSpeechPlan(synthesis: .opponentAction(seat: seatID, action: action)) : .silent

        case .passedIn:
            return DrawSpeechPlan(croupier: SoundCatalog.voPassAndOut, croupierFallback: .passedIn)

        case .drawPhaseBegan:
            return DrawSpeechPlan(croupier: SoundCatalog.voDrawPhase, croupierFallback: .drawPhase)

        case let .playerDrew(seatID, count) where seatID != heroSeatID:
            return DrawSpeechPlan(synthesis: .opponentDrew(seat: seatID, count: count))

        case let .privateDrawnCards(seatID, cards) where seatID == heroSeatID:
            return DrawSpeechPlan(synthesis: .heroDrewCards(cards))

        case let .handShown(seatID, _, category, bestFive):
            return DrawSpeechPlan(croupier: SoundCatalog.voShowdown,
                                  synthesis: .shown(who: name(seatID), category: category, bestFive: bestFive))

        case let .openersDisqualified(seatID):
            // ONE spoken line (D-051): the croupier voice, or — until the mp3 exists —
            // its declared synthesis fallback. NOT a separate synthesis too, or the
            // fallback and the synthesis would both speak the same text (the repeat bug).
            return DrawSpeechPlan(croupier: SoundCatalog.voOpenersDisqualified,
                                  croupierFallback: .openersDisqualified(seat: seatID),
                                  afterClip: .disqualifiedWho(seat: seatID))

        case .decisiveHandStarted:
            // The croupier announces the decisive hand (D-053); mp3 not produced yet →
            // synthesis fallback "mano decisiva". A once-per-hand voice (D-051).
            return DrawSpeechPlan(croupier: SoundCatalog.voHighStakesDraw, croupierFallback: .decisiveHand)

        case let .potAwarded(_, _, winnerSeatIDs):
            let split = winnerSeatIDs.count > 1
            let croupier = split ? SoundCatalog.voSplitPot : SoundCatalog.voPotAwarded
            let synthesis: DrawSynthLine = winnerSeatIDs.contains(heroSeatID)
                ? .heroWon(category: nil, bestFive: nil)
                : .otherWon(who: winnerSeatIDs.map(name).joined(separator: ", "), category: nil, bestFive: nil)
            return DrawSpeechPlan(croupier: croupier, synthesis: synthesis)

        default:
            // session lifecycle, antePosted, cardsDealt (public), potOpened,
            // secondBetBegan, hero's own action/draw, busts, joins/leaves → silent.
            return .silent
        }
    }

    /// The progressive pot a hand starts with (D-040): ONE line (D-051) — the croupier and the
    /// amount after him, or the whole line by synthesis while there is no file (D-151).
    public static func carriedPotPlan(amount: Int) -> DrawSpeechPlan {
        DrawSpeechPlan(croupier: SoundCatalog.voCarriedPot, croupierFallback: .carriedPot(amount),
                       afterClip: .carriedAmount(amount))
    }

    /// The pot's line, knowing the hands turned up at this showdown: who won, with what
    /// and — when the words alone do not explain it — with which kickers (D-136, D-138).
    static func potLine(winners: [Int], shown: ShownHands, heroSeatID: Int, names: [Int: String]) -> DrawSynthLine? {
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

    static func isAllIn(_ action: DrawActedAction) -> Bool {
        switch action {
        case .folded, .checked: return false
        case let .called(_, a), let .bet(_, a), let .raised(_, a): return a
        }
    }

    // MARK: - Rendering

    public static func text(for line: DrawSynthLine) -> String {
        switch line {
        case .ante:
            return uiLocalized("draw.announce.ante")
        case let .carriedPot(amount):
            return uiLocalized("draw.announce.carried", amount)
        case let .carriedAmount(amount):
            return uiLocalized("draw.announce.carried.amount", amount)
        case let .heroCards(cards):
            return uiLocalized("draw.announce.hero.cards", CardText.spoken(cards))
        case let .heroDrewCards(cards):
            return uiLocalized("draw.announce.hero.drew", CardText.spoken(cards))
        case let .opponentAction(seat, action):
            return opponentActionText(seat: seat, action: action)
        case let .opponentDrew(seat, count):
            return count == 0
                ? uiLocalized("draw.announce.opp.standpat", seat)
                : uiLocalized("draw.announce.opp.drew", seat, count)
        case let .yourTurnContext(toCall, pot):
            return uiLocalized("announce.your.turn.context", toCall, pot)
        case .drawPhase:
            return uiLocalized("draw.announce.drawphase")
        case .passedIn:
            return uiLocalized("draw.announce.passedin")
        case .decisiveHand:
            return uiLocalized("draw.announce.decisive")
        case let .shown(who, category, bestFive):
            return uiLocalized("announce.shown", who, SpeechMap.handDescription(category: category, bestFive: bestFive))
        case let .openersDisqualified(seat):
            return uiLocalized("draw.announce.disqualified", seat)
        case let .disqualifiedWho(seat):
            return uiLocalized("draw.announce.disqualified.who", seat)
        case let .heroWon(category, bestFive, decider):
            if let category, let bestFive {
                return uiLocalized("announce.hero.won.category",
                                   SpeechMap.handDescription(category: category, bestFive: bestFive, through: decider))
            }
            return uiLocalized("announce.hero.won")
        case let .otherWon(who, category, bestFive, decider):
            if let category, let bestFive {
                return uiLocalized("announce.other.won.category", who,
                                   SpeechMap.handDescription(category: category, bestFive: bestFive, through: decider))
            }
            return uiLocalized("announce.other.won", who)
        case let .splitWon(who, category, bestFive):
            if let category, let bestFive {
                return uiLocalized("announce.split.won", who, SpeechMap.handDescription(category: category, bestFive: bestFive))
            }
            return uiLocalized("announce.split.won.nohand", who)
        case .sessionWon:
            return uiLocalized("announce.session.won")
        case .sessionLost:
            return uiLocalized("announce.session.lost")
        }
    }

    private static func opponentActionText(seat: Int, action: DrawActedAction) -> String {
        if isAllIn(action) { return uiLocalized("announce.opp.allin", seat) }
        switch action {
        case .folded:  return uiLocalized("announce.opp.fold", seat)
        case .checked: return uiLocalized("announce.opp.check", seat)
        case .called:  return uiLocalized("announce.opp.call", seat)
        case let .bet(amount, _):    return uiLocalized("draw.announce.opp.bet", seat, amount)
        case let .raised(amount, _): return uiLocalized("draw.announce.opp.raise", seat, amount)
        }
    }

    /// The same, knowing the moment: the first opponent's action after the player's own
    /// (`ReplyWatch`) is what the player reacts to, so it is PROMISED — HIGH, never
    /// dropped and re-posted until it is heard (D-120). That one action, and no other:
    /// the rest of the chatter stays where it is.
    public static func priority(for line: DrawSynthLine, answeringThePlayer: Bool) -> AnnouncementPriority {
        if answeringThePlayer, case .opponentAction = line { return .high }
        return priority(for: line)
    }

    /// The same, at a tutorial's table: there every line is promised (D-140).
    public static func priority(for line: DrawSynthLine, answeringThePlayer: Bool, inATutorial: Bool) -> AnnouncementPriority {
        inATutorial ? .high : priority(for: line, answeringThePlayer: answeringThePlayer)
    }

    /// The announcement priority of a synthesis line (D-032).
    public static func priority(for line: DrawSynthLine) -> AnnouncementPriority {
        switch line {
        case .heroCards, .heroDrewCards, .yourTurnContext, .heroWon, .splitWon, .sessionWon, .sessionLost,
             .openersDisqualified, .disqualifiedWho, .passedIn, .carriedPot, .carriedAmount, .decisiveHand:
            return .high
        case .otherWon, .opponentAction, .opponentDrew, .shown, .ante, .drawPhase:
            return .medium
        }
    }
}
