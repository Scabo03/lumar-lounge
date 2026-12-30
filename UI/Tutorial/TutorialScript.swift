// TutorialScript.swift
// =====================================================================
// A tutorial's script, as DATA (D-150; docs/tutorial/meccanismo.md, §6).
//
// A tutorial is a guided game at the real table: the croupier says one thing at a time and
// waits for the player to do it. The script is the list of those steps — what closes each
// one, which controls it dims and with which reason — and nothing else: no words (they are
// strings, written from docs/tutorial/copione-*.md by `stringhe.py`), no cards (the prepared
// hands are GameWorld's), no clock (the stepping is `TutorialMachine`'s).
//
// It lives in UI, the one module that sees both the controls of a table and the sounds.
// No engine and no driver knows what a step is: events describe, they do not prescribe.

import Foundation
import GameEngine

/// The games that have a tutorial built: three at the Riverwood (D-150), the Omaha of the
/// Skypool (D-158), the Seven-Card Stud and the Machiavelli of the ClockTower (D-159, D-160).
public enum TutorialGame: String, CaseIterable, Sendable {
    case texas, draw, blackjack, omaha, stud, machiavelli
}

/// A control of a table the tutorial can ask for, dim, or leave alone: its accessibility
/// identifier, and the fragment its label keys are written with.
public struct TutorialControl: Hashable, Sendable {
    public let id: String
    public let key: String

    public static let checkCall = TutorialControl(id: "action.checkcall", key: "checkcall")
    public static let fold = TutorialControl(id: "action.fold", key: "fold")
    public static let raise = TutorialControl(id: "action.raise", key: "raise")
    public static let bet = TutorialControl(id: "action.bet", key: "bet")
    public static let leave = TutorialControl(id: "table.leave", key: "leave")

    // The raise box of the Texas table — and of the Omaha's, where the button of the maximum
    // (`raiseAllIn`) is called "Piatto" while the Pot Limit ceiling is below the stack.
    public static let raisePlus = TutorialControl(id: "raise.plus", key: "plus")
    public static let raiseMinus = TutorialControl(id: "raise.minus", key: "minus")
    public static let raiseAllIn = TutorialControl(id: "raise.allin", key: "allin")
    public static let raiseCancel = TutorialControl(id: "raise.cancel", key: "cancel")
    public static let raiseConfirm = TutorialControl(id: "raise.confirm", key: "confirm")

    // The exchange box of the Draw table. The five cards are two controls, not five: the
    // ones the script changes, and the ones it keeps.
    public static let drawCardToChange = TutorialControl(id: "draw.card.change", key: "change")
    public static let drawCardToKeep = TutorialControl(id: "draw.card.keep", key: "keep")
    public static let drawConfirm = TutorialControl(id: "draw.confirm", key: "confirm")

    // Blackjack: the five moves and the wager box.
    public static let hit = TutorialControl(id: "action.hit", key: "hit")
    public static let stand = TutorialControl(id: "action.stand", key: "stand")
    public static let double = TutorialControl(id: "action.double", key: "double")
    public static let split = TutorialControl(id: "action.split", key: "split")
    public static let surrender = TutorialControl(id: "action.surrender", key: "surrender")
    public static let betMinus = TutorialControl(id: "bet.minus", key: "minus")
    public static let betPlus = TutorialControl(id: "bet.plus", key: "plus")
    public static let betMax = TutorialControl(id: "bet.max", key: "max")
    public static let betConfirm = TutorialControl(id: "bet.confirm", key: "confirm")

    // Machiavelli: the three buttons of the table, and the box of Piazza. The cards of the
    // box's ribbon are two controls, as at the Draw: the ones the step asks for, and all the
    // others — which keep their plain name (D-072) and say why they do not act when pressed.
    public static let piazza = TutorialControl(id: "machiavelli.action.piazza", key: "piazza")
    public static let pass = TutorialControl(id: "machiavelli.action.pass", key: "pass")
    public static let draw = TutorialControl(id: "machiavelli.action.draw", key: "draw")
    public static let boxClose = TutorialControl(id: "machiavelli.box.close", key: "close")
    public static let boxRestart = TutorialControl(id: "machiavelli.box.restart", key: "restart")
    public static let boxConfirm = TutorialControl(id: "machiavelli.box.confirm", key: "confirm")
    public static let boxCard = TutorialControl(id: "machiavelli.box.card", key: "card")
    public static let boxOtherCard = TutorialControl(id: "machiavelli.box.othercard", key: "othercard")
}

/// What a box holds, where a step asks for a value: an amount, the cards to exchange, or —
/// at the Machiavelli — the cards selected in the box of Piazza.
public enum TutorialValue: Equatable, Sendable {
    case amount(Int)
    case cards(Set<Card>)

    /// Whether this value is short of `target`, for the two reasons a confirm button can give.
    func isBelow(_ target: TutorialValue) -> Bool {
        if case let .amount(mine) = self, case let .amount(wanted) = target { return mine < wanted }
        return false
    }
}

/// A moment of the game the table has PRESENTED to the player — shown, and said. The table
/// tells the tutorial about each; a step can wait for one.
public enum TutorialMoment: String, Sendable {
    /// The table is on screen and nothing has been dealt.
    case seated
    /// A hand has begun.
    case handStarted
    /// The player's own cards have been dealt and said.
    case dealt
    /// The player's decision is on offer.
    case turn
    /// An opponent has acted — at the Machiavelli, has laid, reworked the table or drawn.
    case acted
    /// Community cards have been turned — or, at the Stud, a street has been DEALT: the last
    /// of its up cards has been said.
    case street
    /// Stud: a street is about to be dealt (the table says nothing of it by itself).
    case streetOpening
    /// Draw: the exchange has been announced.
    case drawPhase
    /// Draw: the player's new cards have been said. Machiavelli: the card the player drew has.
    case newCards
    /// Draw: an opponent has exchanged.
    case opponentDrew
    /// A box has opened, and VoiceOver has landed in it.
    case boxOpened
    /// A box has closed.
    case boxClosed
    /// A showdown line, or the pot's.
    case showdown
    /// The hand, or the round, is over and its result has been said.
    case handEnded
    /// The next hand may be dealt.
    case nextDeal
    /// Anything else the table presents.
    case other
}

/// Why a control is dimmed: the key of its reason.
public enum TutorialDim: Equatable, Sendable {
    /// Whatever the box holds.
    case always(String)
    /// A confirm button while the box does not hold what the step asks for: one reason while
    /// it is short of it, another when it is past it.
    case offTarget(low: String, high: String)
}

/// One step of a tutorial.
public struct TutorialStep: Sendable {

    public enum Kind: String, Sendable {
        case says = "dice", find = "trova", press = "premi", adjust = "regola", choose = "scegli"
    }

    /// When the step may begin.
    public enum Start: Equatable, Sendable {
        /// As soon as the step before it has closed.
        case afterPrevious
        /// When the table has presented this moment. Until then the game goes on by itself.
        case after(TutorialMoment)
        /// When the table is ABOUT to present this moment: the step is said first, and the
        /// moment is held until it has closed.
        case before(TutorialMoment)
    }

    /// What closes the step.
    public enum Goal: Equatable, Sendable {
        /// The phrase has been said, and its breath has passed.
        case spoken
        /// VoiceOver's cursor has arrived on this element.
        case cursor(on: String)
        /// The player has activated this control.
        case press(TutorialControl)
        /// The box holds this value.
        case value(TutorialValue)
        /// The player has activated one of two controls.
        case choice(yes: TutorialControl, no: TutorialControl, Choice)
    }

    /// What a choice decides.
    public enum Choice: Equatable, Sendable {
        /// Whether to take the lesson at all: "no" leaves the tutorial for the real table.
        case lesson
        /// Whether the croupier's words are also written on screen.
        case subtitles
    }

    /// "T18": the step's number in its script.
    public let id: String
    public let start: Start
    public let goal: Goal
    /// The pause after the phrase of a step that only says.
    public let breath: TimeInterval
    /// The controls that do not act during this step, each with its reason.
    public let dimmed: [TutorialControl: TutorialDim]
    /// The reason every action control gives while this step has not begun yet — the game
    /// is going on by itself and the player is waiting for it.
    public let waiting: String
    /// A value the box must hold for the step's control to be the right one (the confirm
    /// button of a raise at 110, not at 80).
    public let requires: TutorialValue?

    public var kind: Kind {
        switch goal {
        case .spoken: return .says
        case .cursor: return .find
        case .press: return .press
        case .value: return .adjust
        case .choice: return .choose
        }
    }

    /// The value the step is about: the one it asks for, or the one its control needs.
    var target: TutorialValue? {
        if case let .value(value) = goal { return value }
        return requires
    }

    /// The controls whose activation closes the step.
    var expected: [TutorialControl] {
        switch goal {
        case let .press(control): return [control]
        case let .choice(yes, no, _): return [yes, no]
        default: return []
        }
    }
}

/// A whole tutorial.
public struct TutorialScript: Sendable {
    public let game: TutorialGame
    public let steps: [TutorialStep]
    /// The buttons of the table's action bar: each of them, at every step, is either what the
    /// step asks for or dimmed with a reason. None is ever simply dead.
    public let actionControls: [TutorialControl]

    /// The key of a phrase: `tutorial.texas.t18.main`.
    public func phraseKey(_ step: TutorialStep, _ line: TutorialLine) -> String {
        "tutorial.\(game.rawValue).\(step.id.lowercased()).\(line.rawValue)"
    }

    /// The index of the first step when the tutorial is opened from the list of tables: the
    /// offer (step 0) is made only the first time the player sits at the game.
    public static let firstStepFromTheList = 1
}

/// The three phrases a step can have.
public enum TutorialLine: String, Sendable {
    case main, rep1, rep2
}
