// SkypoolTutorialScripts.swift
// =====================================================================
// The tutorial of the Skypool, step by step (D-158): Omaha Pot Limit at the Marble table,
// told by the Skypool's croupier. It is the list of steps of docs/tutorial/copione-omaha.md —
// same numbers, same kinds, same order — and `TutorialScriptDocumentTests` holds the two
// together.
//
// As for the Riverwood's, what is written here is only what a document cannot be asked: WHEN
// a step begins, WHAT closes it, and WHICH controls it dims. The words are strings.

import Foundation
import GameEngine
import GameWorld

public extension TutorialScript {

    // MARK: - Omaha Pot Limit (docs/tutorial/copione-omaha.md)

    /// The ceiling the second hand teaches: the pot on the flop — four bets of a big blind —
    /// which is the most the player may bet, and what the "Piatto" button takes the box to.
    static let skypoolOmahaCeiling = TutorialValue.amount(SkypoolTutorialHands.omaha.bigBlind * 4)

    static let skypoolOmaha: TutorialScript = {
        var s = TutorialScriptBuilder(game: .omaha, actionControls: [.checkCall, .fold, .raise],
                                      defaultWaiting: "parlano-gli-altri")
        let ceiling = skypoolOmahaCeiling
        // In the raise box: Cancel never acts; the confirm button acts only at the ceiling.
        let box: TutorialScriptBuilder.Dims = .box("O35", always: [.raiseCancel], confirm: .raiseConfirm, split: false)

        // The threshold
        s.add("O00", .choice(yes: .raise, no: .checkCall, .lesson), dims: .own([.fold]), waiting: "carte-non-date")
        s.add("O01", .spoken, dims: .state("carte-non-date"), waiting: "carte-non-date")
        s.add("O02", .choice(yes: .raise, no: .checkCall, .subtitles), dims: .own([.fold]))
        // The tour of the table
        s.add("O03", .spoken, breath: 3, dims: .state("carte-non-date"))
        for id in ["O04", "O05", "O06", "O07", "O08"] { s.add(id, .spoken, breath: 3) }
        s.add("O09", .cursor(on: "hero.stack"))
        s.add("O10", .spoken)
        s.add("O11", .cursor(on: "omahatable.pot"))
        s.add("O12", .spoken)
        s.add("O13", .cursor(on: "hero.cards"))
        s.add("O14", .spoken)
        // Hand 1 · two from the hand, three from the board
        s.add("O15", .spoken, start: .after(.dealt), dims: .state("carte-appena-date"), waiting: "carte-appena-date")
        s.add("O16", .spoken)
        s.add("O17", .spoken)
        s.add("O18", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]), waiting: "carte-appena-date")
        s.add("O19", .spoken, start: .before(.street), dims: .state("aspetta-le-carte"))
        s.add("O20", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("O21", .cursor(on: "omahatable.board"))
        s.add("O22", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("O23", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("O24", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("O25", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("O26", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("O27", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        s.add("O28", .cursor(on: "hero.stack"))
        s.add("O29", .spoken)
        // Hand 2 · the ceiling
        s.add("O30", .spoken)
        s.add("O31", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]), waiting: "carte-appena-date")
        s.add("O32", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("O33", .press(.raise), start: .after(.turn), dims: .own([.checkCall, .fold]))
        // The box. Until the line of the ceiling has been found the confirm button is dimmed
        // whatever the box holds; from there on, only while it does not hold the ceiling.
        s.add("O34", .spoken, start: .after(.boxOpened), dims: .from("O35", [.raiseCancel, .raiseConfirm]))
        s.add("O35", .cursor(on: "raise.cap"), dims: .own([.raiseCancel, .raiseConfirm]))
        s.add("O36", .spoken, dims: box)
        s.add("O37", .value(ceiling), dims: box)
        s.add("O38", .press(.raiseConfirm), dims: box, requires: ceiling)
        s.add("O39", .spoken, start: .after(.boxClosed), dims: .state("parlano-gli-altri"))
        s.add("O40", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        // Hand 3 · folding
        s.add("O41", .spoken)
        s.add("O42", .press(.fold), start: .after(.turn), dims: .own([.checkCall, .raise]), waiting: "carte-appena-date")
        s.add("O43", .spoken, start: .after(.handEnded), dims: .state("ultima-mano-finita"), waiting: "hai-lasciato")
        // The close
        s.add("O44", .spoken, dims: .state("lezione-finita"), waiting: "ultima-mano-finita")
        s.add("O45", .spoken)
        s.add("O46", .press(.leave))
        return s.build()
    }()
}
