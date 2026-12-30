// RiverwoodTutorialScripts.swift
// =====================================================================
// The three tutorials of the Riverwood, step by step (D-150): Texas Hold'em, Five-Card Draw
// and Blackjack. Each is the list of steps of its script in docs/tutorial/ — same numbers,
// same kinds, same order — and `TutorialScriptDocumentTests` holds the two together.
//
// What is written here is only what a document cannot be asked: WHEN a step begins, WHAT
// closes it, and WHICH controls it dims. The words are strings, found by the step's number.

import Foundation
import GameEngine
import GameWorld

/// Builds a script one step at a time, so that each line reads like the script's own.
struct TutorialScriptBuilder {
    let game: TutorialGame
    let actionControls: [TutorialControl]
    /// The state label the action controls give while a step waits for the game.
    let defaultWaiting: String
    private(set) var steps: [TutorialStep] = []

    /// How a step dims its controls.
    enum Dims {
        /// Every action control gives this state label ("carte-non-date").
        case state(String)
        /// These controls, each with the reason written for it at THIS step.
        case own([TutorialControl])
        /// These controls, with the reasons written at another step ("come in T18").
        case from(String, [TutorialControl])
        /// A box: the controls that never act, and the confirm button that acts only on the
        /// value the step asks for.
        case box(String?, always: [TutorialControl], confirm: TutorialControl, split: Bool)
        /// Two of the above together: the reasons of one step for some controls, and of
        /// another for the rest.
        indirect case both(Dims, Dims)
        /// As the step before.
        case previous
    }

    init(game: TutorialGame, actionControls: [TutorialControl], defaultWaiting: String) {
        self.game = game
        self.actionControls = actionControls
        self.defaultWaiting = defaultWaiting
    }

    private func stateKey(_ name: String) -> String { "tutorial.\(game.rawValue).label.\(name)" }
    private func ownKey(_ id: String, _ suffix: String) -> String { "tutorial.\(game.rawValue).\(id.lowercased()).\(suffix)" }

    private func resolve(_ dims: Dims, id: String) -> [TutorialControl: TutorialDim] {
        switch dims {
        case let .state(name):
            return Dictionary(uniqueKeysWithValues: actionControls.map { ($0, .always(stateKey(name))) })
        case let .own(controls):
            return Dictionary(uniqueKeysWithValues: controls.map { ($0, .always(ownKey(id, $0.key))) })
        case let .from(other, controls):
            return Dictionary(uniqueKeysWithValues: controls.map { ($0, .always(ownKey(other, $0.key))) })
        case let .box(other, always, confirm, split):
            let source = other ?? id
            var all = Dictionary(uniqueKeysWithValues: always.map { ($0, TutorialDim.always(ownKey(source, $0.key))) })
            all[confirm] = split
                ? .offTarget(low: ownKey(source, "\(confirm.key).low"), high: ownKey(source, "\(confirm.key).high"))
                : .offTarget(low: ownKey(source, confirm.key), high: ownKey(source, confirm.key))
            return all
        case let .both(first, second):
            return resolve(first, id: id).merging(resolve(second, id: id)) { _, later in later }
        case .previous:
            return steps.last?.dimmed ?? [:]
        }
    }

    mutating func add(_ id: String, _ goal: TutorialStep.Goal, start: TutorialStep.Start = .afterPrevious,
                      breath: TimeInterval = 2, dims: Dims = .previous, waiting: String? = nil,
                      requires: TutorialValue? = nil) {
        steps.append(TutorialStep(id: id, start: start, goal: goal, breath: breath,
                                  dimmed: resolve(dims, id: id),
                                  waiting: stateKey(waiting ?? defaultWaiting), requires: requires))
    }

    func build() -> TutorialScript {
        TutorialScript(game: game, steps: steps, actionControls: actionControls)
    }
}

public extension TutorialScript {

    /// The script of a game's tutorial. Each game has its tutorial in one casino only, so the
    /// game names the script: the Riverwood's three, the Skypool's Omaha, the ClockTower's two.
    static func of(_ game: TutorialGame) -> TutorialScript {
        switch game {
        case .texas: return riverwoodTexas
        case .draw: return riverwoodDraw
        case .blackjack: return riverwoodBlackjack
        case .omaha: return skypoolOmaha
        case .stud: return clockTowerStud
        case .machiavelli: return clockTowerMachiavelli
        }
    }

    // MARK: - Texas Hold'em (docs/tutorial/copione-texas.md)

    static let riverwoodTexas: TutorialScript = {
        var s = TutorialScriptBuilder(game: .texas, actionControls: [.checkCall, .fold, .raise],
                                      defaultWaiting: "parlano-gli-altri")
        let box: [TutorialControl] = [.raiseAllIn, .raiseCancel]
        let raiseTo = TutorialValue.amount(110)

        // The threshold
        s.add("T00", .choice(yes: .raise, no: .checkCall, .lesson), dims: .own([.fold]), waiting: "carte-non-date")
        s.add("T01", .spoken, dims: .state("carte-non-date"), waiting: "carte-non-date")
        s.add("T02", .choice(yes: .raise, no: .checkCall, .subtitles), dims: .own([.fold]))
        // The tour of the table
        s.add("T03", .spoken, breath: 3, dims: .state("carte-non-date"))
        for id in ["T04", "T05", "T06", "T07", "T08"] { s.add(id, .spoken, breath: 3) }
        s.add("T09", .cursor(on: "hero.stack"))
        s.add("T10", .spoken)
        s.add("T11", .cursor(on: "table.pot"))
        s.add("T12", .spoken)
        s.add("T13", .cursor(on: "hero.cards"))
        s.add("T14", .spoken)
        // Hand 1 · call and check
        s.add("T15", .spoken, start: .after(.dealt), dims: .state("carte-appena-date"), waiting: "carte-appena-date")
        s.add("T16", .spoken)
        s.add("T17", .spoken, start: .after(.turn), dims: .from("T18", [.fold, .raise]), waiting: "carte-appena-date")
        s.add("T18", .press(.checkCall), dims: .own([.fold, .raise]))
        s.add("T19", .spoken, start: .before(.street), dims: .state("aspetta-le-carte"))
        s.add("T20", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("T21", .cursor(on: "table.board"))
        s.add("T22", .spoken)
        s.add("T23", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("T24", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("T25", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("T26", .spoken, start: .after(.street), dims: .state("parlano-gli-altri"), waiting: "aspetta-le-carte")
        s.add("T27", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .raise]))
        s.add("T28", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        s.add("T29", .cursor(on: "hero.stack"))
        s.add("T30", .spoken)
        // Hand 2 · fold
        s.add("T31", .spoken)
        s.add("T32", .press(.fold), start: .after(.turn), dims: .own([.checkCall, .raise]))
        s.add("T33", .spoken, dims: .state("hai-lasciato"))
        s.add("T34", .spoken, start: .after(.handEnded), dims: .state("mano-finita"), waiting: "hai-lasciato")
        s.add("T35", .cursor(on: "opponent.1"))
        s.add("T36", .spoken)
        // Hand 3 · raise
        s.add("T37", .spoken)
        s.add("T38", .press(.raise), start: .after(.turn), dims: .own([.checkCall, .fold]))
        s.add("T39", .spoken, start: .after(.boxOpened), dims: .box("T40", always: box, confirm: .raiseConfirm, split: true))
        s.add("T40", .value(raiseTo), dims: .box(nil, always: box, confirm: .raiseConfirm, split: true))
        s.add("T41", .cursor(on: "raise.allin"), dims: .own(box + [.raiseConfirm]))
        s.add("T42", .spoken, dims: .box("T43", always: box, confirm: .raiseConfirm, split: true))
        s.add("T43", .press(.raiseConfirm), dims: .box(nil, always: box, confirm: .raiseConfirm, split: true), requires: raiseTo)
        s.add("T44", .spoken, start: .after(.boxClosed), dims: .state("parlano-gli-altri"))
        s.add("T45", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        // The close
        s.add("T46", .spoken, dims: .state("lezione-finita"), waiting: "mano-finita")
        s.add("T47", .spoken)
        s.add("T49", .spoken)          // the Rules: the first free number, said before the farewell (D-153)
        s.add("T48", .press(.leave))
        return s.build()
    }()

    // MARK: - Five-Card Draw (docs/tutorial/copione-draw.md)

    static let riverwoodDraw: TutorialScript = {
        var s = TutorialScriptBuilder(game: .draw, actionControls: [.checkCall, .fold, .bet, .raise],
                                      defaultWaiting: "parlano-gli-altri")
        let hands = RiverwoodTutorialHands.draw.deals
        let firstExchange = TutorialValue.cards(Set(hands[0].heroDiscards ?? []))
        let secondExchange = TutorialValue.cards(Set(hands[1].heroDiscards ?? []))

        // The threshold
        s.add("D00", .choice(yes: .raise, no: .checkCall, .lesson), dims: .own([.fold, .bet]), waiting: "carte-non-date")
        s.add("D01", .spoken, dims: .state("carte-non-date"), waiting: "carte-non-date")
        s.add("D02", .choice(yes: .raise, no: .checkCall, .subtitles), dims: .own([.fold, .bet]))
        // The tour of the table
        s.add("D03", .spoken, breath: 3, dims: .state("carte-non-date"))
        for id in ["D04", "D05", "D06", "D07", "D08"] { s.add(id, .spoken, breath: 3) }
        s.add("D09", .cursor(on: "hero.stack"))
        s.add("D10", .spoken)
        s.add("D11", .cursor(on: "drawtable.pot"))
        s.add("D12", .spoken)
        s.add("D13", .cursor(on: "hero.cards"))
        s.add("D14", .spoken)
        // Deal 1 · open, exchange, bet
        s.add("D15", .spoken, start: .after(.dealt), dims: .state("carte-appena-date"), waiting: "carte-appena-date")
        s.add("D16", .spoken)
        s.add("D17", .cursor(on: "drawtable.phase"))
        s.add("D18", .spoken)
        s.add("D19", .spoken, start: .after(.turn), dims: .from("D20", [.checkCall, .fold, .raise]), waiting: "carte-appena-date")
        s.add("D20", .press(.bet), dims: .own([.checkCall, .fold, .raise]))
        s.add("D21", .spoken, start: .after(.drawPhase), dims: .state("scambio"))
        s.add("D22", .spoken, start: .after(.boxOpened),
              dims: .box("D23", always: [.drawCardToKeep], confirm: .drawConfirm, split: false), waiting: "scambio")
        s.add("D23", .value(firstExchange), dims: .box(nil, always: [.drawCardToKeep], confirm: .drawConfirm, split: false))
        s.add("D24", .press(.drawConfirm), dims: .box("D23", always: [.drawCardToKeep], confirm: .drawConfirm, split: false),
              requires: firstExchange)
        s.add("D25", .spoken, start: .after(.newCards), dims: .state("scambio"), waiting: "scambio")
        s.add("D26", .spoken, start: .after(.opponentDrew), waiting: "scambio")
        s.add("D27", .press(.bet), start: .after(.turn), dims: .own([.checkCall, .fold, .raise]), waiting: "scambio")
        s.add("D28", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        // Deal 2 · cannot open
        s.add("D29", .spoken)
        s.add("D30", .press(.checkCall), start: .after(.turn), dims: .own([.bet, .fold, .raise]), waiting: "carte-appena-date")
        s.add("D31", .press(.checkCall), start: .after(.turn), dims: .own([.fold, .bet, .raise]))
        s.add("D32", .value(secondExchange), start: .after(.boxOpened),
              dims: .box(nil, always: [.drawCardToKeep], confirm: .drawConfirm, split: false), waiting: "scambio")
        s.add("D33", .press(.drawConfirm), dims: .box("D32", always: [.drawCardToKeep], confirm: .drawConfirm, split: false),
              requires: secondExchange)
        s.add("D34", .spoken, start: .after(.newCards), dims: .state("scambio"), waiting: "scambio")
        s.add("D35", .press(.bet), start: .after(.turn), dims: .own([.checkCall, .fold, .raise]), waiting: "scambio")
        s.add("D36", .press(.raise), start: .after(.turn), dims: .own([.checkCall, .fold, .bet]))
        s.add("D37", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        // Deal 3 · nobody opens
        s.add("D38", .spoken)
        s.add("D39", .press(.checkCall), start: .after(.turn), dims: .own([.bet, .fold, .raise]))
        s.add("D40", .spoken, start: .after(.handEnded), dims: .state("mano-finita"))
        // The close
        s.add("D41", .spoken, dims: .state("lezione-finita"), waiting: "mano-finita")
        s.add("D42", .spoken)
        s.add("D44", .spoken)          // the Rules (D-153)
        s.add("D43", .press(.leave))
        return s.build()
    }()

    // MARK: - Blackjack (docs/tutorial/copione-blackjack.md)

    static let riverwoodBlackjack: TutorialScript = {
        var s = TutorialScriptBuilder(game: .blackjack, actionControls: [.hit, .stand, .double, .split, .surrender],
                                      defaultWaiting: "carte-appena-date")
        let wager = TutorialValue.amount(RiverwoodTutorialHands.blackjack.bet)
        let fixedWager: TutorialScriptBuilder.Dims = .from("B23", [.betMinus, .betPlus, .betMax])

        // The threshold
        s.add("B00", .choice(yes: .hit, no: .stand, .lesson), dims: .own([.double, .split, .surrender]), waiting: "nessuna-mano")
        s.add("B01", .spoken, dims: .state("nessuna-mano"), waiting: "nessuna-mano")
        s.add("B02", .choice(yes: .hit, no: .stand, .subtitles), dims: .own([.double, .split, .surrender]))
        s.add("B03", .spoken, dims: .state("nessuna-mano"))
        // The tour of the table
        for id in ["B04", "B05", "B06", "B07", "B08", "B09"] { s.add(id, .spoken, breath: 3) }
        s.add("B10", .cursor(on: "blackjack.dealer"))
        s.add("B11", .spoken)
        s.add("B12", .cursor(on: "blackjack.stakes"))
        s.add("B13", .spoken)
        // Round 1 · wager, hit, stand
        s.add("B14", .spoken, start: .after(.boxOpened),
              dims: .box("B15", always: [.betMax], confirm: .betConfirm, split: true), waiting: "nessuna-mano")
        s.add("B15", .value(wager), dims: .box(nil, always: [.betMax], confirm: .betConfirm, split: true))
        s.add("B16", .press(.betConfirm), dims: .box("B15", always: [.betMax], confirm: .betConfirm, split: true), requires: wager)
        s.add("B17", .spoken, start: .after(.dealt), dims: .state("carte-appena-date"))
        s.add("B18", .spoken)
        s.add("B19", .press(.hit), start: .after(.turn), dims: .own([.stand, .double, .split, .surrender]))
        s.add("B20", .press(.stand), start: .after(.turn), dims: .own([.hit, .double, .split, .surrender]))
        s.add("B21", .spoken, start: .after(.handEnded), dims: .state("giro-finito"), waiting: "tocca-al-banco")
        // Round 2 · double
        s.add("B22", .spoken)
        s.add("B23", .press(.betConfirm), start: .after(.boxOpened), dims: .own([.betMinus, .betPlus, .betMax]), waiting: "giro-finito")
        s.add("B24", .press(.double), start: .after(.turn), dims: .own([.hit, .stand, .split, .surrender]))
        s.add("B25", .spoken, start: .after(.handEnded), dims: .state("giro-finito"), waiting: "tocca-al-banco")
        s.add("B26", .spoken)
        // Round 3 · split
        s.add("B27", .press(.betConfirm), start: .after(.boxOpened), dims: fixedWager, waiting: "giro-finito")
        s.add("B28", .press(.split), start: .after(.turn), dims: .own([.hit, .stand, .double, .surrender]))
        s.add("B29", .press(.stand), start: .after(.turn), dims: .own([.hit, .double, .split, .surrender]))
        s.add("B30", .press(.hit), start: .after(.turn), dims: .own([.stand, .double, .split, .surrender]))
        s.add("B31", .press(.stand), start: .after(.turn), dims: .own([.hit, .double, .split, .surrender]))
        s.add("B32", .spoken, start: .after(.handEnded), dims: .state("giro-finito"), waiting: "tocca-al-banco")
        // Round 4 · blackjack
        s.add("B33", .press(.betConfirm), start: .after(.boxOpened), dims: fixedWager, waiting: "giro-finito")
        s.add("B34", .spoken, start: .after(.handEnded), dims: .state("giro-finito"))
        s.add("B35", .spoken)
        // Round 5 · surrender
        s.add("B36", .press(.betConfirm), start: .after(.boxOpened), dims: fixedWager, waiting: "giro-finito")
        s.add("B37", .press(.surrender), start: .after(.turn), dims: .own([.hit, .stand, .double, .split]))
        s.add("B38", .spoken, start: .after(.handEnded), dims: .state("giro-finito"), waiting: "tocca-al-banco")
        // The close
        s.add("B39", .spoken, dims: .state("lezione-finita"), waiting: "giro-finito")
        s.add("B40", .spoken)
        s.add("B41", .spoken)
        s.add("B43", .spoken)          // the Rules (D-153)
        s.add("B42", .press(.leave))
        return s.build()
    }()
}
