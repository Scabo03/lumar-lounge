// PreparedStudLinesTests.swift
// =====================================================================
// What the Stud table SAYS, and what its elements READ, while the two prepared hands of the
// tutorial are played (D-142) — the lines the custode's recorded phrases will stand next to.
//
// `PreparedStudHandsTests` (GameWorld) proves the cards and the figures. This proves the
// words: the two hands are played through their driver, and every event is rendered the way
// the table renders it — `StudSpeechMap` for who speaks and with which priority, the shipped
// Italian strings for the text, `StudTableReducer` for what the elements show, `StudTurnInfo`
// and `RaiseBoxState` for the buttons and the raise box at each of the player's turns.
//
// The rows asserted here are the rows of the fact sheet the script is written from
// (docs/reports/2026-12-skypool-clocktower/stud-fatti.md). Run with
// LUMAR_PRINT_STUD_FACTS=<a file> and they are written there as Markdown, ready to be laid
// side by side with it.
//
// WHAT IS REAL AND WHAT IS A COPY. The speech map, the strings, the reducer, the board
// readouts, the turn info and the raise curve are the app's own. Two things are copied here
// by reading, because the table's model cannot yet be handed a prepared hand:
//  • the ORDER in which `StudTableViewModel.present` says things (the two down cards held
//    until the up card joins them; the pot said once; nothing but the outcome after a fold);
//  • the LABELS the Stud views compose inline (`StudTableView`, `StudActionBarView`).
// When the tutorial is wired to the model, this copy is the first thing to replace with it.

import XCTest
@testable import UI
@testable import GameWorld
@testable import GameEngine
import Audio

/// The player, played by the script, keeping every decision it was offered.
private actor RecordingStudHero: StudActionProvider {
    private var actions: [StudAction]
    private(set) var contexts: [StudBotContext] = []

    init(_ actions: [StudAction]) { self.actions = actions }

    func provideAction(for context: StudBotContext) async -> StudAction {
        contexts.append(context)
        return actions.isEmpty ? .fold : actions.removeFirst()
    }
}

final class PreparedStudLinesTests: XCTestCase {

    // MARK: - The table, told

    /// One thing the driver emitted (or one turn of the player), as the table presents it.
    private struct Row: Equatable {
        var what: String
        var said = "—"
        var priority = "—"
        var clip = "—"
        var pot: Int
        var markdown: String { "| \(what) | \(said) | \(priority) | \(clip) | \(pot) |" }
    }

    /// Everything gathered from the two hands.
    private struct Told {
        /// The step-by-step rows, hand by hand.
        var hands: [[Row]] = []
        /// One row per turn of the player: what the three buttons read, and the raise box.
        var turns: [String] = []
        /// What the elements read at the moments a script may point at them.
        var snapshots: [(title: String, labels: [String])] = []
        /// What the engine offered at each turn, as the action bar receives it.
        var offers: [StudTurnInfo] = []
    }

    private static let heroSeatID = 0

    /// The names as `StudTableViewModel` builds them.
    private static func names() -> [Int: String] {
        [0: uiLocalized("seat.name.you"), 1: uiLocalized("seat.name.clock.student"),
         2: uiLocalized("seat.name.clock.professor")]
    }

    private static func streetName(_ street: StudStreet?) -> String {
        switch street {
        case .third:   return uiLocalized("stud.street.3")
        case .fourth:  return uiLocalized("stud.street.4")
        case .fifth:   return uiLocalized("stud.street.5")
        case .sixth:   return uiLocalized("stud.street.6")
        case .seventh: return uiLocalized("stud.street.7")
        case .none:    return uiLocalized("stud.street.none")
        }
    }

    private static func word(_ priority: AnnouncementPriority) -> String {
        switch priority {
        case .high: return "alta"
        case .medium: return "media"
        case .low: return "bassa"
        }
    }

    /// Whether the clip's file is among the app's sounds.
    private static func isBundled(_ id: SoundID) -> Bool {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return FileManager.default.fileExists(atPath: root.appendingPathComponent("Resources/Audio/\(id.rawValue).mp3").path)
    }

    /// What the elements of the table read, in VoiceOver's order (`ReadingOrderBenchTests.testStud`).
    /// The expressions are the views' own, copied: `StudHeroZoneView`, `StudOpponentBadgesView`,
    /// `StudTableCenterView`, `StudActionBarView`, `LeaveTableBar`, `GameChrome`.
    private static func labels(_ state: StudTableState, turn: StudTurnInfo?, names: [Int: String]) -> [String] {
        let hero = state.seat(heroSeatID)
        let down = state.heroDown ?? []
        let up = down.isEmpty ? [] : (hero?.upCards ?? [])
        var read: [(String, String)] = [
            ("hero.cards", down.isEmpty ? uiLocalized("stud.hero.nocards.a11y")
                                        : uiLocalized("stud.hero.cards.a11y", CardText.spoken(down + up))),
            ("hero.board", up.isEmpty ? uiLocalized("stud.hero.board.none.a11y")
                                      : uiLocalized("stud.hero.board.a11y", CardText.spoken(up))),
            ("settings.button", uiLocalized("settings.button.a11y")),
            ("table.leave", uiLocalized("table.leave")),
        ]
        for seat in state.opponents {
            let name = names[seat.id] ?? ""
            read.append(("opponent.\(seat.id).board",
                         StudBoardReadout.board(name: name, upCards: seat.upCards,
                                                isFolded: seat.isFolded, isBusted: seat.isBusted)))
            read.append(("opponent.\(seat.id)",
                         StudBoardReadout.identity(name: name, chips: seat.chips,
                                                   isActive: state.activeSeatID == seat.id,
                                                   isFolded: seat.isFolded, isBusted: seat.isBusted,
                                                   isAllIn: seat.isAllIn, isBringIn: seat.isBringIn)))
        }
        let checkCall: String
        if let turn {
            checkCall = turn.canCheck ? uiLocalized("action.check.a11y") : uiLocalized("action.call.a11y", turn.callAmount)
        } else {
            checkCall = uiLocalized("action.checkcall.idle.a11y")
        }
        read += [
            ("(distintivo)", uiLocalized("stud.potlimit.tag")),
            ("studtable.street", streetName(state.street)),
            ("studtable.pot", uiLocalized("pot.a11y", state.pot)),
            ("studtable.stakes", uiLocalized("stud.stakes.a11y", state.ante, state.bringIn, state.bet)),
            ("studtable.container", uiLocalized("stud.table.a11y")),
            ("action.checkcall", checkCall),
            ("action.fold", uiLocalized("action.fold.a11y")),
            ("action.raise", uiLocalized("action.raise.a11y")),
            ("(nome)", uiLocalized("hero.you")),
            ("hero.stack", uiLocalized("hero.stack.a11y", hero?.chips ?? 0)),
        ]
        return read.map { "`\($0.0)` — «\($0.1)»" }
    }

    /// The player's turn as the action bar and the raise box show it: one row of the table
    /// of turns. `asked` is the move the script asks for.
    private static func turnRow(hand: Int, turn: Int, context: StudBotContext, asked: StudAction) -> String {
        let info = StudTurnInfo(from: context)
        let checkCall = info.canCheck ? uiLocalized("action.check.a11y") : uiLocalized("action.call.a11y", info.callAmount)
        let visible = info.canCheck ? uiLocalized("action.check") : uiLocalized("action.call", info.callAmount)
        var box = RaiseBoxState(minTo: info.minTo, maxTo: info.maxTo, isBet: info.isBet)
        let title = info.isBet ? uiLocalized("raise.title.bet.a11y") : uiLocalized("raise.title.raise.a11y")
        let opening = "«\(title), \(uiLocalized("omaha.raise.value.a11y", box.value))»"
        let maxButton = info.canShove ? uiLocalized("raise.allin.a11y") : uiLocalized("omaha.raise.max.pot.a11y")
        let cap = info.canShove ? "non c'è" : "«\(uiLocalized("omaha.raise.cap.a11y", info.maxTo))»"
        var ladder: [Int] = []
        for _ in 0..<4 { box.increase(); ladder.append(box.value) }
        let move: String
        switch asked {
        case .fold: move = "Fold"
        case .check: move = "Check"
        case .call: move = "Call \(info.callAmount)"
        case let .bet(to): move = "Bet a \(to)"
        case let .raise(to): move = "Raise a \(to)"
        case .allIn: move = "all-in"
        }
        return "| \(hand) · \(turn) | \(streetName(context.street)) | \(context.potSize) | \(info.heroStack) "
            + "| «\(checkCall)» (\(visible)) | \(opening) | \(info.minTo) | \(info.maxTo) | «\(maxButton)» | \(cap) "
            + "| \(ladder.map(String.init).joined(separator: ", ")) | \(move) |"
    }

    /// The raise box as `StudRaiseBoxView` lays it out, control by control, in the order of its
    /// rows: what VoiceOver reads on each, and what is written on it.
    private static func boxControls(_ info: StudTurnInfo, _ box: RaiseBoxState) -> [String] {
        let title = info.isBet ? uiLocalized("raise.title.bet.a11y") : uiLocalized("raise.title.raise.a11y")
        let confirmTitle: String
        let confirmLabel: String
        if box.isAtMax {
            confirmTitle = info.canShove ? uiLocalized("raise.allin") : uiLocalized("omaha.raise.max.pot")
            confirmLabel = info.canShove ? uiLocalized("raise.confirm.allin.a11y", box.value)
                                         : uiLocalized("omaha.raise.cap.a11y", box.value)
        } else {
            confirmTitle = uiLocalized("raise.confirm.to", box.value)
            confirmLabel = uiLocalized("raise.confirm.a11y", box.value)
        }
        var controls = [
            "`raise.minus` — «\(uiLocalized("raise.minus.a11y"))»" + (box.isAtMin ? ", disattivato" : ""),
            "`raise.value` — «\(title)», valore «\(uiLocalized("omaha.raise.value.a11y", box.value))» (scritto: \(box.value))",
            "`raise.plus` — «\(uiLocalized("raise.plus.a11y"))»" + (box.isAtMax ? ", disattivato" : ""),
            info.canShove
                ? "`raise.allin` — «\(uiLocalized("raise.allin.a11y"))» (scritto: \(uiLocalized("raise.allin")))"
                : "`raise.allin` — «\(uiLocalized("omaha.raise.max.pot.a11y"))» (scritto: \(uiLocalized("omaha.raise.max.pot")))",
        ]
        if !info.canShove {
            controls.append("`raise.cap` — «\(uiLocalized("omaha.raise.cap.a11y", info.maxTo))» (scritto: \(uiLocalized("omaha.raise.cap.caption", info.maxTo)))")
        }
        controls += [
            "`raise.cancel` — «\(uiLocalized("raise.cancel.a11y"))» (scritto: \(uiLocalized("raise.cancel")))",
            "`raise.confirm` — «\(confirmLabel)» (scritto: \(confirmTitle))",
        ]
        return controls
    }

    /// What `StudTableViewModel.announceRaiseValue` says after a press of plus, minus or the
    /// maximum.
    private static func liveValue(_ info: StudTurnInfo, _ box: RaiseBoxState) -> String {
        box.isAtMax && !info.canShove ? uiLocalized("omaha.raise.cap.a11y", box.value)
                                      : uiLocalized("omaha.raise.value.a11y", box.value)
    }

    /// Plays the two hands and renders them. On the main actor only because the model's
    /// `isPayoff` is: nothing here touches a view model.
    @MainActor
    private func tell() async throws -> Told {
        let table = ClockTowerTutorialHands.stud
        let hero = RecordingStudHero(table.hands.flatMap(\.hero))
        let driver = table.makeDriver(hero: hero)
        let stream = await driver.events(as: .player(Self.heroSeatID))
        let listening = Task { () -> [StudEventPayload] in
            var seen: [StudEventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }
        for index in table.hands.indices { _ = try await driver.playHand(deck: table.deck(forHand: index)) }
        await driver.endSession()
        let events = await listening.value
        let contexts = await hero.contexts
        let script = table.hands.flatMap(\.hero)

        let names = Self.names()
        /// Who a row is about, in the sheet's own words: the table calls the player "Tu".
        func name(_ seat: Int) -> String { seat == Self.heroSeatID ? "il giocatore" : (names[seat] ?? "\(seat)") }
        let palette = CasinoAudio.clockTower

        // The table as `StudTableViewModel` builds it before the first event.
        var state = StudTableState(
            seats: [0, 1, 2].map { StudSeatPresentation(id: $0, position: $0, chips: table.chips) },
            ante: table.ante, bringIn: table.bringIn, bet: table.bet, heroSeatID: Self.heroSeatID)
        var told = Told()
        told.snapshots.append(("Seduti, prima che le carte siano date", Self.labels(state, turn: nil, names: names)))

        // The model's own memory of a hand (`StudTableViewModel.present`).
        var fastForward = false
        var reply = ReplyWatch()
        var shown = ShownHands()
        var potAnnounced = false
        var pendingDown: [Card]?
        var leadsPlayed: Set<SoundID> = []
        var rows: [Row] = []
        var hand = 0, turnInHand = 0, turn = 0

        /// A plan as the conductor is given it: the clip, then the fallback if the clip is
        /// not bundled, then the synthesis.
        func say(_ plan: StudSpeechPlan, priority: AnnouncementPriority? = nil, into row: inout Row) {
            let resolved = palette.croupier(plan.croupier)
            var lead = resolved.sound
            if let clip = lead, SpeechConductor.oncePerHandVoices.contains(clip) {
                if leadsPlayed.contains(clip) { lead = nil } else { leadsPlayed.insert(clip) }
            }
            let fallback = resolved.fallbackKey.map { uiLocalized($0) } ?? plan.croupierFallback.map(StudSpeechMap.text)
            let synthesis = plan.synthesis.map(StudSpeechMap.text)
            let level = priority
                ?? plan.synthesis.map { StudSpeechMap.priority(for: $0) }
                ?? plan.croupierFallback.map { StudSpeechMap.priority(for: $0) }
                ?? .medium
            var lines: [String] = []
            if let lead {
                let bundled = Self.isBundled(lead)
                row.clip = "`\(lead.rawValue)`" + (bundled ? "" : " (file assente)")
                if !bundled, let fallback { lines.append(fallback) }
            }
            if let synthesis { lines.append(synthesis) }
            guard !lines.isEmpty else { return }
            row.said = lines.map { "«\($0)»" }.joined(separator: " ")
            row.priority = Self.word(level)
        }

        func speak(_ payload: StudEventPayload, into row: inout Row) {
            if fastForward, !StudTableViewModel.isPayoff(payload) { return }
            say(StudSpeechMap.plan(for: payload, heroSeatID: Self.heroSeatID, names: names), into: &row)
        }

        for payload in events {
            // The driver says everything that describes the new state BEFORE it asks for the
            // next move (D-106): the player's turn stands right before their own action.
            if case .playerActed(Self.heroSeatID, _) = payload {
                turnInHand += 1
                let context = contexts[turn]
                let info = StudTurnInfo(from: context)
                var offered = state
                offered.activeSeatID = Self.heroSeatID
                var row = Row(what: "**Tocca al giocatore**: turno \(turnInHand), \(Self.streetName(context.street).lowercased())",
                              pot: state.pot)
                // `runHumanTurn`: the "your turn" clip, or its fallback.
                let (lead, fallbackKey) = palette.croupier(SoundCatalog.voTowerYourTurn)
                let fallback = fallbackKey.map { uiLocalized($0) } ?? uiLocalized("stud.announce.yourturn")
                if let lead, Self.isBundled(lead) {
                    row.clip = "`\(lead.rawValue)`"
                } else {
                    row.clip = "`\(lead?.rawValue ?? "")` (file assente)"
                    row.said = "«\(fallback)»"
                    row.priority = Self.word(.high)
                }
                rows.append(row)
                told.turns.append(Self.turnRow(hand: hand, turn: turnInHand, context: context, asked: script[turn]))
                told.offers.append(info)
                told.snapshots.append(("Mano \(hand), turno \(turnInHand): \(Self.streetName(context.street).lowercased())",
                                       Self.labels(offered, turn: info, names: names)))
                turn += 1
            }

            state = StudTableReducer.reduce(state, payload)
            var row = Row(what: "", pot: state.pot)
            switch payload {
            case let .handBegan(number, ante, bringIn, bet, _):
                if hand > 0 { told.hands.append(rows) }
                rows = []
                hand = number + 1
                turnInHand = 0
                fastForward = false
                reply.handBegan()
                pendingDown = nil
                leadsPlayed.removeAll()
                shown.clear()
                potAnnounced = false
                row.what = "Comincia la mano (`handBegan`): ante \(ante), obbligata \(bringIn), puntata \(bet)"
                speak(payload, into: &row)

            case let .antePosted(seat, amount, _):
                row.what = "\(name(seat)): ante di \(amount) (`antePosted`)"

            case let .holeCardsDealt(seat):
                row.what = "\(name(seat)): carte coperte (`holeCardsDealt`)"

            case let .privateDownCards(seat, cards):
                row.what = "\(name(seat)): le sue coperte, \(CardText.symbols(cards)) (`privateDownCards`, solo a lui)"
                if seat == Self.heroSeatID {
                    if cards.count == 2 { pendingDown = cards } else { speak(payload, into: &row) }
                }

            case let .upCardDealt(seat, card, street):
                row.what = "\(name(seat)): carta scoperta, \(CardText.symbol(card)) (`upCardDealt`)"
                if seat == Self.heroSeatID, street == .third, let down = pendingDown {
                    pendingDown = nil
                    say(StudSpeechPlan(synthesis: .heroCards(down + [card])), into: &row)
                } else {
                    speak(payload, into: &row)
                }

            case let .bringInPosted(seat, amount, _):
                row.what = "\(name(seat)): obbligata di \(amount) (`bringInPosted`)"
                speak(payload, into: &row)

            case let .streetBegan(street):
                row.what = "Comincia: \(Self.streetName(street).lowercased()) (`streetBegan`)"
                speak(payload, into: &row)

            case let .playerActed(seat, action):
                let move: String
                switch action {
                case .folded: move = "lascia (fold)"
                case .checked: move = "bussa (check)"
                case let .called(amount, _): move = "chiama, mette \(amount)"
                case let .bet(to, amount, _): move = "apre a \(to), mette \(amount)"
                case let .raised(to, amount, _): move = "rilancia a \(to), mette \(amount)"
                }
                row.what = "\(name(seat)): \(move) (`playerActed`)"
                if seat == Self.heroSeatID {
                    reply.playerActed()
                    if case .folded = action { fastForward = true }      // `fold()` sets it at the press
                } else if !fastForward {
                    // `speakAction`: the map's line, promised if it answers the player (D-120).
                    let plan = StudSpeechMap.plan(for: payload, heroSeatID: Self.heroSeatID, names: names)
                    let answers = reply.opponentActed()
                    let level = plan.synthesis.map { StudSpeechMap.priority(for: $0, answeringThePlayer: answers) }
                    say(plan, priority: level, into: &row)
                }

            case let .handShown(seat, cards, category, bestFive):
                shown.show(seat: seat, category: category, bestFive: bestFive)
                row.what = "\(name(seat)): mostra \(CardText.symbols(cards)) (`handShown`)"
                speak(payload, into: &row)

            case let .potAwarded(index, amount, winners):
                row.what = "\(winners.map(name).joined(separator: ", ")): riceve il piatto \(index + 1), \(amount) fiches (`potAwarded`)"
                if !potAnnounced {
                    // `speakPot`: once per hand, the pot's clip and the winner's line.
                    potAnnounced = true
                    let plan = StudSpeechMap.plan(for: payload, heroSeatID: Self.heroSeatID, names: names)
                    let line = StudSpeechMap.potLine(winners: winners, shown: shown,
                                                     heroSeatID: Self.heroSeatID, names: names)
                    say(StudSpeechPlan(croupier: plan.croupier, synthesis: line),
                        priority: line.map { StudSpeechMap.priority(for: $0) } ?? .high, into: &row)
                }

            case let .handEnded(_, _, _, chips):
                let fiches = chips.sorted { $0.key < $1.key }.map { "\(name($0.key)) \($0.value)" }.joined(separator: ", ")
                row.what = "Fine della mano (`handEnded`). Fiches: \(fiches)"
                rows.append(row)
                told.snapshots.append(("Mano \(hand), finita", Self.labels(state, turn: nil, names: names)))
                continue

            case .sessionBegan, .sessionEnded:
                continue        // the session's own frame: nothing of a hand

            default:
                row.what = "(`\(String(describing: payload).prefix(40))`)"
            }
            rows.append(row)
        }
        told.hands.append(rows)
        return told
    }

    private func italian() { UIStrings.override = BlackjackLocalizedStrings.italian }

    override func tearDown() {
        UIStrings.override = nil
        super.tearDown()
    }

    // MARK: - What is pinned

    /// The rows in which the table says something, or its croupier does: line · priority · clip.
    private static func spoken(_ rows: [Row]) -> [String] {
        rows.filter { $0.said != "—" || $0.clip != "—" }.map { "\($0.said) · \($0.priority) · \($0.clip)" }
    }

    /// The labels that change through a hand; the others are in the first snapshot.
    private static let changing = ["hero.cards", "hero.board", "opponent.1.board", "opponent.1", "opponent.2.board",
                                   "opponent.2", "studtable.street", "studtable.pot", "action.checkcall", "hero.stack"]

    private static func changing(_ labels: [String]) -> [String] {
        labels.filter { label in changing.contains { label.hasPrefix("`\($0)` ") } }
    }

    @MainActor
    func testWhatTheTableSaysInTheFirstHand() async throws {
        italian()
        let told = try await tell()
        XCTAssertEqual(Self.spoken(told.hands[0]), Self.firstHandSpoken)
    }

    @MainActor
    func testWhatTheTableSaysInTheSecondHand() async throws {
        italian()
        let told = try await tell()
        // After the fold nothing is said until the showdown (D-087).
        XCTAssertEqual(Self.spoken(told.hands[1]), Self.secondHandSpoken)
    }

    @MainActor
    func testWhatTheButtonsAndTheRaiseBoxOfferAtEachTurn() async throws {
        italian()
        let told = try await tell()
        XCTAssertEqual(told.turns, Self.turnRows)
    }

    @MainActor
    func testWhatTheElementsReadBeforeTheCardsAndAtEachTurn() async throws {
        italian()
        let told = try await tell()
        XCTAssertEqual(told.snapshots.map(\.title), Self.snapshotLabels.map(\.title))
        XCTAssertEqual(told.snapshots.first?.labels, Self.seatedLabels, "every element, before the cards are dealt")
        for (snapshot, expected) in zip(told.snapshots, Self.snapshotLabels) {
            XCTAssertEqual(Self.changing(snapshot.labels), expected.labels, snapshot.title)
        }
    }

    @MainActor
    func testTheRaiseBoxOfTheFifthStreetIsTwoPressesFromTheScriptsRaise() async throws {
        italian()
        let told = try await tell()
        let info = told.offers[2]            // hand 1, third turn: fifth street
        XCTAssertFalse(info.isBet, "The Studente has bet: the box raises.")
        XCTAssertFalse(info.canShove, "The ceiling is the pot, far under the stack: the maximum is not an all-in.")
        var box = RaiseBoxState(minTo: info.minTo, maxTo: info.maxTo, isBet: info.isBet)
        var heard = [Self.boxControls(info, box).joined(separator: "\n")]
        var live: [String] = []
        for _ in 1...2 {
            box.increase()
            live.append(Self.liveValue(info, box))
        }
        XCTAssertEqual(box.value, 120, "Plus, plus: the raise the script asks for.")
        XCTAssertEqual(ClockTowerTutorialHands.stud.hands[0].hero[2], .raise(box.value))
        XCTAssertFalse(box.isAtMax)
        heard.append(Self.boxControls(info, box).joined(separator: "\n"))
        box.toMax()
        live.append(Self.liveValue(info, box))
        XCTAssertEqual(box.value, 300)
        heard.append(Self.boxControls(info, box).joined(separator: "\n"))
        XCTAssertEqual(live, Self.fifthStreetLiveValues)
        XCTAssertEqual(heard, Self.fifthStreetBox)

        // Every step of plus, from the minimum to the ceiling.
        var climbing = RaiseBoxState(minTo: info.minTo, maxTo: info.maxTo, isBet: info.isBet)
        var steps: [Int] = []
        while !climbing.isAtMax {
            climbing.increase()
            steps.append(climbing.value)
        }
        XCTAssertEqual(steps, [110, 120, 130, 155, 180, 205, 255, 300])
    }

    // MARK: - The fact sheet, written out

    /// With `LUMAR_PRINT_STUD_FACTS=<file>` writes everything above as the Markdown of the
    /// fact sheet; otherwise does nothing.
    @MainActor
    func testTheFactSheetCanBeWrittenOut() async throws {
        guard let path = ProcessInfo.processInfo.environment["LUMAR_PRINT_STUD_FACTS"] else { return }
        italian()
        let told = try await tell()
        var out = ""
        for (index, rows) in told.hands.enumerated() {
            out += "\n### Mano \(index + 1)\n\n"
            out += "| Che cosa succede (evento del driver) | Il tavolo dice | Priorità oggi | Annuncio del croupier | Piatto dopo |\n|---|---|---|---|---|\n"
            out += rows.map(\.markdown).joined(separator: "\n") + "\n"
            out += "\n#### Detto\n\n" + Self.spoken(rows).joined(separator: "\n") + "\n"
        }
        out += "\n### I turni\n\n" + told.turns.joined(separator: "\n") + "\n"
        for snapshot in told.snapshots {
            out += "\n**\(snapshot.title)**\n\n" + snapshot.labels.map { "- \($0)" }.joined(separator: "\n") + "\n"
        }
        let info = told.offers[2]
        var box = RaiseBoxState(minTo: info.minTo, maxTo: info.maxTo, isBet: info.isBet)
        out += "\n### Il riquadro, mano 1, quinta strada\n\n**All'apertura**\n\n"
        out += Self.boxControls(info, box).map { "- \($0)" }.joined(separator: "\n") + "\n"
        for press in 1...2 {
            box.increase()
            out += "\n**Dopo «più» \(press)**: dice «\(Self.liveValue(info, box))»\n\n"
            out += Self.boxControls(info, box).map { "- \($0)" }.joined(separator: "\n") + "\n"
        }
        box.toMax()
        out += "\n**Dopo il pulsante del massimo**: dice «\(Self.liveValue(info, box))»\n\n"
        out += Self.boxControls(info, box).map { "- \($0)" }.joined(separator: "\n") + "\n"
        try out.write(toFile: path, atomically: true, encoding: .utf8)
    }

    // MARK: - The pins

    private static let firstHandSpoken: [String] = [
        "— · — · `vo_it_tower_new_hand`",
        "«Le tue carte: re di fiori, re di cuori, nove di quadri.» · alta · —",
        "«lo Studente riceve cinque di fiori scoperta.» · media · —",
        "«il Professore riceve asso di cuori scoperta.» · media · —",
        "«lo Studente apre con l'obbligata di 25.» · media · —",
        "«il Professore chiama.» · bassa · —",
        "«A te la parola.» · alta · `vo_it_tower_your_turn` (file assente)",
        "«lo Studente bussa.» · alta · —",
        "«Ricevi quattro di picche scoperta.» · media · —",
        "«lo Studente riceve otto di cuori scoperta.» · media · —",
        "«il Professore riceve fante di fiori scoperta.» · media · —",
        "«il Professore bussa.» · bassa · —",
        "«A te la parola.» · alta · `vo_it_tower_your_turn` (file assente)",
        "«lo Studente bussa.» · alta · —",
        "«Ricevi re di picche scoperta.» · media · —",
        "«lo Studente riceve cinque di quadri scoperta.» · media · —",
        "«il Professore riceve sei di cuori scoperta.» · media · —",
        "«lo Studente apre a 50.» · bassa · —",
        "«il Professore passa.» · bassa · —",
        "«A te la parola.» · alta · `vo_it_tower_your_turn` (file assente)",
        "«lo Studente chiama.» · alta · —",
        "«Ricevi sette di fiori scoperta.» · media · —",
        "«lo Studente riceve otto di picche scoperta.» · media · —",
        "«lo Studente bussa.» · bassa · —",
        "«A te la parola.» · alta · `vo_it_tower_your_turn` (file assente)",
        "«La tua ultima coperta: due di quadri.» · alta · —",
        "«lo Studente bussa.» · alta · —",
        "«A te la parola.» · alta · `vo_it_tower_your_turn` (file assente)",
        "«Tu: tris di re, kicker nove» · media · `vo_it_tower_showdown`",
        "«lo Studente: doppia coppia, otto e cinque, kicker donna» · media · —",
        "«hai vinto con tris di re, kicker nove» · alta · `vo_it_tower_pot_awarded`",
    ]
    private static let secondHandSpoken: [String] = [
        "— · — · `vo_it_tower_new_hand`",
        "«Le tue carte: sei di fiori, sei di quadri, fante di picche.» · alta · —",
        "«lo Studente riceve quattro di quadri scoperta.» · media · —",
        "«il Professore riceve asso di picche scoperta.» · media · —",
        "«lo Studente apre con l'obbligata di 25.» · media · —",
        "«il Professore chiama.» · bassa · —",
        "«A te la parola.» · alta · `vo_it_tower_your_turn` (file assente)",
        "«lo Studente bussa.» · alta · —",
        "«Ricevi tre di cuori scoperta.» · media · —",
        "«lo Studente riceve donna di fiori scoperta.» · media · —",
        "«il Professore riceve asso di quadri scoperta.» · media · —",
        "«il Professore apre a 100.» · bassa · —",
        "«A te la parola.» · alta · `vo_it_tower_your_turn` (file assente)",
        "«lo Studente: coppia di dieci, kicker donna» · media · `vo_it_tower_showdown`",
        "«il Professore: coppia di assi, kicker re» · media · —",
        "«ha vinto il Professore con coppia di assi, kicker re» · media · `vo_it_tower_pot_awarded`",
    ]
    private static let turnRows: [String] = [
        "| 1 · 1 | Terza strada | 125 | 2975 | «col 25» (Call 25) | «Raise, 50 fiches» | 50 | 175 | «punta il massimo consentito, il piatto» | «tetto pot limit, 175 fiches» | 60, 70, 80, 105 | Call 25 |",
        "| 1 · 2 | Quarta strada | 150 | 2950 | «cek» (Check) | «bett, 50 fiches» | 50 | 150 | «punta il massimo consentito, il piatto» | «tetto pot limit, 150 fiches» | 60, 70, 80, 105 | Check |",
        "| 1 · 3 | Quinta strada | 200 | 2950 | «col 50» (Call 50) | «Raise, 100 fiches» | 100 | 300 | «punta il massimo consentito, il piatto» | «tetto pot limit, 300 fiches» | 110, 120, 130, 155 | Raise a 120 |",
        "| 1 · 4 | Sesta strada | 390 | 2830 | «cek» (Check) | «bett, 50 fiches» | 50 | 390 | «punta il massimo consentito, il piatto» | «tetto pot limit, 390 fiches» | 60, 70, 80, 105 | Check |",
        "| 1 · 5 | Ultima carta | 390 | 2830 | «cek» (Check) | «bett, 50 fiches» | 50 | 390 | «punta il massimo consentito, il piatto» | «tetto pot limit, 390 fiches» | 60, 70, 80, 105 | Check |",
        "| 2 · 1 | Terza strada | 125 | 3195 | «col 25» (Call 25) | «Raise, 50 fiches» | 50 | 175 | «punta il massimo consentito, il piatto» | «tetto pot limit, 175 fiches» | 60, 70, 80, 105 | Call 25 |",
        "| 2 · 2 | Quarta strada | 250 | 3170 | «col 100» (Call 100) | «Raise, 200 fiches» | 200 | 450 | «punta il massimo consentito, il piatto» | «tetto pot limit, 450 fiches» | 210, 220, 230, 255 | Fold |",
    ]
    private static let seatedLabels: [String] = [
        "`hero.cards` — «Non hai carte in questa mano.»",
        "`hero.board` — «Non hai ancora carte scoperte.»",
        "`settings.button` — «Impostazioni»",
        "`table.leave` — «Lascia il tavolo»",
        "`opponent.1.board` — «lo Studente, nessuna scoperta»",
        "`opponent.1` — «lo Studente, 3000 fiches»",
        "`opponent.2.board` — «il Professore, nessuna scoperta»",
        "`opponent.2` — «il Professore, 3000 fiches»",
        "`(distintivo)` — «POT LIMIT»",
        "`studtable.street` — «—»",
        "`studtable.pot` — «Pot di 0 fiches»",
        "`studtable.stakes` — «Ante 25 fiches, obbligata 25, puntata 50.»",
        "`studtable.container` — «Tavolo di Seven-Card Stud, Pot Limit.»",
        "`action.checkcall` — «cek, col»",
        "`action.fold` — «fohld»",
        "`action.raise` — «Raise»",
        "`(nome)` — «Tu»",
        "`hero.stack` — «il tuo stack: 3000 fiches»",
    ]
    private static let snapshotLabels: [(title: String, labels: [String])] = [
        ("Seduti, prima che le carte siano date", [
            "`hero.cards` — «Non hai carte in questa mano.»",
            "`hero.board` — «Non hai ancora carte scoperte.»",
            "`opponent.1.board` — «lo Studente, nessuna scoperta»",
            "`opponent.1` — «lo Studente, 3000 fiches»",
            "`opponent.2.board` — «il Professore, nessuna scoperta»",
            "`opponent.2` — «il Professore, 3000 fiches»",
            "`studtable.street` — «—»",
            "`studtable.pot` — «Pot di 0 fiches»",
            "`action.checkcall` — «cek, col»",
            "`hero.stack` — «il tuo stack: 3000 fiches»",
        ]),
        ("Mano 1, turno 1: terza strada", [
            "`hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri.»",
            "`hero.board` — «Le tue scoperte: nove di quadri.»",
            "`opponent.1.board` — «lo Studente, cinque di fiori»",
            "`opponent.1` — «lo Studente, 2950 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, asso di cuori»",
            "`opponent.2` — «il Professore, 2950 fiches»",
            "`studtable.street` — «Terza strada»",
            "`studtable.pot` — «Pot di 125 fiches»",
            "`action.checkcall` — «col 25»",
            "`hero.stack` — «il tuo stack: 2975 fiches»",
        ]),
        ("Mano 1, turno 2: quarta strada", [
            "`hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri, quattro di picche.»",
            "`hero.board` — «Le tue scoperte: nove di quadri, quattro di picche.»",
            "`opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori»",
            "`opponent.1` — «lo Studente, 2950 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, asso di cuori, fante di fiori»",
            "`opponent.2` — «il Professore, 2950 fiches»",
            "`studtable.street` — «Quarta strada»",
            "`studtable.pot` — «Pot di 150 fiches»",
            "`action.checkcall` — «cek»",
            "`hero.stack` — «il tuo stack: 2950 fiches»",
        ]),
        ("Mano 1, turno 3: quinta strada", [
            "`hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri, quattro di picche, re di picche.»",
            "`hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche.»",
            "`opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri»",
            "`opponent.1` — «lo Studente, 2900 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, ha fouldato»",
            "`opponent.2` — «il Professore, 2950 fiches, ha fatto fould»",
            "`studtable.street` — «Quinta strada»",
            "`studtable.pot` — «Pot di 200 fiches»",
            "`action.checkcall` — «col 50»",
            "`hero.stack` — «il tuo stack: 2950 fiches»",
        ]),
        ("Mano 1, turno 4: sesta strada", [
            "`hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri, quattro di picche, re di picche, sette di fiori.»",
            "`hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche, sette di fiori.»",
            "`opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri, otto di picche»",
            "`opponent.1` — «lo Studente, 2830 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, ha fouldato»",
            "`opponent.2` — «il Professore, 2950 fiches, ha fatto fould»",
            "`studtable.street` — «Sesta strada»",
            "`studtable.pot` — «Pot di 390 fiches»",
            "`action.checkcall` — «cek»",
            "`hero.stack` — «il tuo stack: 2830 fiches»",
        ]),
        ("Mano 1, turno 5: ultima carta", [
            "`hero.cards` — «Le tue carte: re di fiori, re di cuori, due di quadri, nove di quadri, quattro di picche, re di picche, sette di fiori.»",
            "`hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche, sette di fiori.»",
            "`opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri, otto di picche»",
            "`opponent.1` — «lo Studente, 2830 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, ha fouldato»",
            "`opponent.2` — «il Professore, 2950 fiches, ha fatto fould»",
            "`studtable.street` — «Ultima carta»",
            "`studtable.pot` — «Pot di 390 fiches»",
            "`action.checkcall` — «cek»",
            "`hero.stack` — «il tuo stack: 2830 fiches»",
        ]),
        ("Mano 1, finita", [
            "`hero.cards` — «Le tue carte: re di fiori, re di cuori, due di quadri, nove di quadri, quattro di picche, re di picche, sette di fiori.»",
            "`hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche, sette di fiori.»",
            "`opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri, otto di picche»",
            "`opponent.1` — «lo Studente, 2830 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, ha fouldato»",
            "`opponent.2` — «il Professore, 2950 fiches, ha fatto fould»",
            "`studtable.street` — «Ultima carta»",
            "`studtable.pot` — «Pot di 390 fiches»",
            "`action.checkcall` — «cek, col»",
            "`hero.stack` — «il tuo stack: 3220 fiches»",
        ]),
        ("Mano 2, turno 1: terza strada", [
            "`hero.cards` — «Le tue carte: sei di fiori, sei di quadri, fante di picche.»",
            "`hero.board` — «Le tue scoperte: fante di picche.»",
            "`opponent.1.board` — «lo Studente, quattro di quadri»",
            "`opponent.1` — «lo Studente, 2780 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, asso di picche»",
            "`opponent.2` — «il Professore, 2900 fiches»",
            "`studtable.street` — «Terza strada»",
            "`studtable.pot` — «Pot di 125 fiches»",
            "`action.checkcall` — «col 25»",
            "`hero.stack` — «il tuo stack: 3195 fiches»",
        ]),
        ("Mano 2, turno 2: quarta strada", [
            "`hero.cards` — «Le tue carte: sei di fiori, sei di quadri, fante di picche, tre di cuori.»",
            "`hero.board` — «Le tue scoperte: fante di picche, tre di cuori.»",
            "`opponent.1.board` — «lo Studente, quattro di quadri, donna di fiori»",
            "`opponent.1` — «lo Studente, 2780 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, asso di picche, asso di quadri»",
            "`opponent.2` — «il Professore, 2800 fiches»",
            "`studtable.street` — «Quarta strada»",
            "`studtable.pot` — «Pot di 250 fiches»",
            "`action.checkcall` — «col 100»",
            "`hero.stack` — «il tuo stack: 3170 fiches»",
        ]),
        ("Mano 2, finita", [
            "`hero.cards` — «Non hai carte in questa mano.»",
            "`hero.board` — «Non hai ancora carte scoperte.»",
            "`opponent.1.board` — «lo Studente, quattro di quadri, donna di fiori, otto di quadri, tre di picche»",
            "`opponent.1` — «lo Studente, 2680 fiches, ha aperto l'obbligata»",
            "`opponent.2.board` — «il Professore, asso di picche, asso di quadri, sette di picche, quattro di fiori»",
            "`opponent.2` — «il Professore, 3150 fiches»",
            "`studtable.street` — «Ultima carta»",
            "`studtable.pot` — «Pot di 350 fiches»",
            "`action.checkcall` — «cek, col»",
            "`hero.stack` — «il tuo stack: 3170 fiches»",
        ]),
    ]
    private static let fifthStreetLiveValues: [String] = [
        "110 fiches",
        "120 fiches",
        "tetto pot limit, 300 fiches",
    ]
    private static let fifthStreetBox: [String] = [
        [
            "`raise.minus` — «meno», disattivato",
            "`raise.value` — «Raise», valore «100 fiches» (scritto: 100)",
            "`raise.plus` — «più»",
            "`raise.allin` — «punta il massimo consentito, il piatto» (scritto: Piatto)",
            "`raise.cap` — «tetto pot limit, 300 fiches» (scritto: Tetto Pot Limit: 300)",
            "`raise.cancel` — «annulla» (scritto: Annulla)",
            "`raise.confirm` — «conferma Raise a 100 fiches» (scritto: Raise a 100)",
        ].joined(separator: "\n"),
        [
            "`raise.minus` — «meno»",
            "`raise.value` — «Raise», valore «120 fiches» (scritto: 120)",
            "`raise.plus` — «più»",
            "`raise.allin` — «punta il massimo consentito, il piatto» (scritto: Piatto)",
            "`raise.cap` — «tetto pot limit, 300 fiches» (scritto: Tetto Pot Limit: 300)",
            "`raise.cancel` — «annulla» (scritto: Annulla)",
            "`raise.confirm` — «conferma Raise a 120 fiches» (scritto: Raise a 120)",
        ].joined(separator: "\n"),
        [
            "`raise.minus` — «meno»",
            "`raise.value` — «Raise», valore «300 fiches» (scritto: 300)",
            "`raise.plus` — «più», disattivato",
            "`raise.allin` — «punta il massimo consentito, il piatto» (scritto: Piatto)",
            "`raise.cap` — «tetto pot limit, 300 fiches» (scritto: Tetto Pot Limit: 300)",
            "`raise.cancel` — «annulla» (scritto: Annulla)",
            "`raise.confirm` — «tetto pot limit, 300 fiches» (scritto: Piatto)",
        ].joined(separator: "\n"),
    ]
}
