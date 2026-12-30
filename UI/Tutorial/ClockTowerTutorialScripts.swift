// ClockTowerTutorialScripts.swift
// =====================================================================
// The tutorials of the ClockTower, step by step, told by the tower's keeper: Seven-Card Stud
// (D-159) and Machiavelli (D-160). Each is the list of steps of its script in docs/tutorial/
// — same numbers, same kinds, same order — and `TutorialScriptDocumentTests` holds the two
// together.
//
// As for the others, what is written here is only what a document cannot be asked: WHEN a
// step begins, WHAT closes it, and WHICH controls it dims. The words are strings.

import Foundation
import GameEngine
import GameWorld

public extension TutorialScript {

    // MARK: - Seven-Card Stud (docs/tutorial/copione-stud.md)

    /// The raise the first hand teaches, on fifth street: two presses of "più" above the
    /// minimum, and under the Pot Limit ceiling — where the confirm button still says so.
    static let clockTowerStudRaise = TutorialValue.amount(120)

    static let clockTowerStud: TutorialScript = {
        var s = TutorialScriptBuilder(game: .stud, actionControls: [.checkCall, .fold, .raise],
                                      defaultWaiting: "parlano-gli-altri")
        let raiseTo = clockTowerStudRaise
        // In the raise box: "Piatto" and Cancel never act; the confirm button acts only at 120.
        let never: [TutorialControl] = [.raiseAllIn, .raiseCancel]
        let box: TutorialScriptBuilder.Dims = .box("S25", always: never, confirm: .raiseConfirm, split: true)

        // The threshold
        s.add("S00", .choice(yes: .raise, no: .checkCall, .lesson), dims: .own([.fold]), waiting: "carte-non-date")
        s.add("S01", .spoken, dims: .state("carte-non-date"), waiting: "carte-non-date")
        s.add("S02", .choice(yes: .raise, no: .checkCall, .subtitles), dims: .own([.fold]))
        // The tour of the table: from one end of the reading order to the other
        s.add("S03", .spoken, breath: 3, dims: .state("carte-non-date"))
        for id in ["S04", "S05", "S06", "S07", "S08"] { s.add(id, .spoken, breath: 3) }
        s.add("S09", .cursor(on: "hero.stack"))
        s.add("S10", .spoken)
        s.add("S11", .cursor(on: "hero.cards"))
        s.add("S12", .spoken)
        // Hand 1 · from third street to seventh
        s.add("S13", .spoken, start: .after(.dealt), dims: .state("carte-appena-date"), waiting: "carte-appena-date")
        s.add("S14", .spoken)
        s.add("S15", .spoken, start: .after(.turn), dims: .from("S16", [.fold, .raise]), waiting: "carte-appena-date")
        s.add("S16", .press(.checkCall), dims: .own([.fold, .raise]))
        s.add("S17", .spoken, start: .before(.streetOpening), dims: .state("aspetta-le-carte"))
        s.add("S18", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("S19", .cursor(on: "opponent.1.board"))
        s.add("S20", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("S21", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("S22", .cursor(on: "hero.board"))
        s.add("S23", .press(.raise), start: .after(.turn), dims: .own([.checkCall, .fold]))
        s.add("S24", .spoken, start: .after(.boxOpened), dims: box)
        s.add("S25", .value(raiseTo), dims: .box(nil, always: never, confirm: .raiseConfirm, split: true))
        s.add("S26", .spoken, dims: box)
        s.add("S27", .press(.raiseConfirm), dims: box, requires: raiseTo)
        s.add("S28", .spoken, start: .after(.boxClosed), dims: .state("parlano-gli-altri"))
        s.add("S29", .spoken, start: .after(.street), waiting: "aspetta-le-carte")
        s.add("S30", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("S31", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("S32", .press(.checkCall), start: .after(.turn), dims: .from("S30", [.fold, .raise]))
        s.add("S33", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        s.add("S34", .cursor(on: "hero.stack"))
        s.add("S35", .spoken)
        // Hand 2 · reading the others' cards
        s.add("S36", .spoken)
        s.add("S37", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]), waiting: "carte-appena-date")
        s.add("S38", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("S39", .cursor(on: "opponent.2.board"))
        s.add("S40", .press(.fold), start: .after(.turn), dims: .own([.checkCall, .raise]))
        s.add("S41", .spoken, start: .after(.handEnded), dims: .state("ultima-mano-finita"), waiting: "hai-lasciato")
        // The close
        s.add("S42", .spoken, dims: .state("lezione-finita"), waiting: "ultima-mano-finita")
        s.add("S43", .spoken)
        s.add("S44", .press(.leave))
        return s.build()
    }()

    // MARK: - Machiavelli (docs/tutorial/copione-machiavelli.md)

    /// The combinations the player composes in the box of Piazza, in the order the script
    /// asks for them: each is the cards to select, from the hand and from the table alike.
    /// They are the prepared game's own (`ClockTowerTutorialHands.machiavelli`), so the script
    /// and the cards cannot drift apart.
    static let clockTowerMachiavelliSelections: [TutorialValue] = ClockTowerTutorialHands.machiavelli.hero
        .flatMap { turn -> [[Card]] in
            if case let .lay(combinations) = turn { return combinations }
            return []
        }
        .map { .cards(Set($0)) }

    static let clockTowerMachiavelli: TutorialScript = {
        var s = TutorialScriptBuilder(game: .machiavelli, actionControls: [.piazza, .pass, .draw],
                                      defaultWaiting: "gioca-lo-studente")
        let asked = clockTowerMachiavelliSelections
        precondition(asked.count == 6, "The script composes six combinations.")
        // In the box: Close and Restart never act, and say what they are for (written once, at
        // M17); Confirm acts only on the selection the step asks for; a card the step does not
        // ask for is not selected. The last two give the reasons of the step named.
        func box(_ source: String) -> TutorialScriptBuilder.Dims {
            .both(.from("M17", [.boxClose, .boxRestart]),
                  .box(source, always: [.boxOtherCard], confirm: .boxConfirm, split: false))
        }

        // The threshold
        s.add("M00", .choice(yes: .piazza, no: .draw, .lesson), dims: .own([.pass]), waiting: "carte-non-date")
        s.add("M01", .spoken, dims: .state("carte-non-date"), waiting: "carte-non-date")
        s.add("M02", .choice(yes: .piazza, no: .draw, .subtitles), dims: .own([.pass]))
        // The tour of the table
        s.add("M03", .spoken, breath: 3, dims: .state("carte-non-date"))
        for id in ["M04", "M05", "M06", "M07", "M08"] { s.add(id, .spoken, breath: 3) }
        s.add("M09", .cursor(on: "machiavelli.hand.header"))
        s.add("M10", .cursor(on: "machiavelli.table.empty"))
        s.add("M11", .spoken)
        // Part 1 · drawing
        s.add("M12", .spoken, start: .after(.turn), dims: .from("M13", [.piazza, .pass]), waiting: "carte-non-date")
        s.add("M13", .press(.draw), dims: .own([.piazza, .pass]))
        s.add("M14", .spoken, start: .after(.newCards), dims: .state("gioca-lo-studente"))
        // Part 2 · laying
        s.add("M15", .press(.piazza), start: .after(.turn), dims: .own([.pass, .draw]))
        s.add("M16", .spoken, start: .after(.boxOpened), dims: box("M17"))
        s.add("M17", .value(asked[0]),
              dims: .box(nil, always: [.boxClose, .boxRestart, .boxOtherCard], confirm: .boxConfirm, split: false))
        s.add("M18", .spoken, dims: box("M17"))
        s.add("M19", .press(.boxConfirm), dims: box("M17"), requires: asked[0])
        s.add("M20", .press(.pass), start: .after(.boxClosed), dims: .own([.piazza, .draw]))
        // Part 3 · adding on and rearranging
        let knobs: TutorialScriptBuilder.Dims = .both(.from("M22", [.piazza]), .from("M24", [.pass, .draw]))
        s.add("M21", .spoken, start: .after(.turn), dims: knobs)
        s.add("M22", .cursor(on: "machiavelli.knob.0"), dims: knobs)
        s.add("M23", .spoken)
        s.add("M24", .press(.piazza), dims: .own([.pass, .draw]))
        s.add("M25", .value(asked[1]), start: .after(.boxOpened), dims: box("M25"))
        s.add("M26", .press(.boxConfirm), dims: box("M25"), requires: asked[1])
        s.add("M27", .spoken, start: .after(.boxClosed), dims: .from("M28", [.pass, .draw]))
        s.add("M28", .press(.piazza), dims: .own([.pass, .draw]))
        s.add("M29", .value(asked[2]), start: .after(.boxOpened), dims: box("M29"))
        s.add("M30", .cursor(on: "machiavelli.box.restart"),
              dims: .own([.boxClose, .boxRestart, .boxConfirm, .boxOtherCard]))
        s.add("M31", .spoken, dims: box("M29"))
        s.add("M32", .press(.boxConfirm), dims: box("M29"), requires: asked[2])
        s.add("M33", .press(.pass), start: .after(.boxClosed), dims: .own([.piazza, .draw]))
        // Part 4 · going out, and the count
        s.add("M34", .press(.piazza), start: .after(.turn), dims: .own([.pass, .draw]))
        s.add("M35", .value(asked[3]), start: .after(.boxOpened), dims: box("M35"))
        s.add("M36", .press(.boxConfirm), dims: box("M35"), requires: asked[3])
        s.add("M37", .press(.piazza), start: .after(.boxClosed), dims: .own([.pass, .draw]))
        s.add("M38", .value(asked[4]), start: .after(.boxOpened), dims: box("M38"))
        s.add("M39", .press(.boxConfirm), dims: box("M38"), requires: asked[4])
        s.add("M40", .press(.pass), start: .after(.boxClosed), dims: .own([.piazza, .draw]))
        s.add("M41", .press(.piazza), start: .after(.turn), dims: .own([.pass, .draw]))
        s.add("M42", .value(asked[5]), start: .after(.boxOpened), dims: box("M42"))
        s.add("M43", .press(.boxConfirm), dims: box("M42"), requires: asked[5])
        s.add("M44", .press(.pass), start: .after(.boxClosed), dims: .own([.piazza, .draw]))
        s.add("M45", .spoken, start: .after(.handEnded), dims: .state("partita-finita"), waiting: "partita-finita")
        // The close
        s.add("M46", .spoken, dims: .state("lezione-finita"), waiting: "partita-finita")
        s.add("M47", .spoken)
        s.add("M48", .spoken)          // the Rules (D-153)
        s.add("M49", .press(.leave))
        return s.build()
    }()
}
