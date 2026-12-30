// PreparedMachiavelliLinesTests.swift
// =====================================================================
// What the Machiavelli table SAYS and READS through the prepared game of its tutorial, in
// Italian, word for word (D-142).
//
// The custode's phrases are recorded, and they speak over a table that goes on talking as
// it always does: "lo Studente cala scala di picche dal dieci alla donna", the title on a
// combination's knob, what the composition box answers to every card selected. A phrase may
// only promise what the table will then say. So the game is played here, from its driver,
// by a player who composes every move the way the box does — through the table's own
// `MachiavelliWorkspace`, on the ribbon the box shows — and every line is rendered by the
// table's own `MachiavelliSpeechMap`, with the strings that ship. These are the lines quoted
// in docs/reports/2026-12-skypool-clocktower/machiavelli-fatti.md: if a title, a string or a
// rule changes, this fails before a recorded phrase turns false.
//
// WHAT THIS DOES NOT RUN. The table's model has no tutorial yet, so the prepared game cannot
// be played through `MachiavelliTableViewModel` itself. Which event speaks, with which cue
// and priority, and why a button is blocked are therefore written here the way the model
// writes them (`present`, `passBlockedReason`, `drawBlockedReason`, `openBox`): the WORDS
// are the table's, the wiring is a copy. The day the model takes a prepared game, this test
// should play it through the model and drop the copy.

import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio

/// The player of the prepared game, composing each move as the box does. It writes down what
/// the table offered and answered at every step, and is asked for it afterwards (D-116).
private actor BoxPlayer: MachiavelliTurnProvider {
    private var script: [PreparedMachiavelliTurn]
    private(set) var turns: [[String]] = []

    init(_ script: [PreparedMachiavelliTurn]) { self.script = script }

    func provideTurn(for context: MachiavelliBotContext) async -> MachiavelliTurnPlan {
        // As `runHumanTurn` builds it.
        var workspace = MachiavelliWorkspace(hand: context.hand, table: context.table.map { $0.cards })
        var said = Self.table(workspace)
        guard !script.isEmpty else {
            turns.append(said + ["NOT IN THE SCRIPT"])
            return MachiavelliTurnPlan(finalTable: workspace.finalArrangement, terminal: .draw)
        }
        switch script.removeFirst() {
        case .draw:
            said.append("press Pesca")
            turns.append(said)
            return MachiavelliTurnPlan(finalTable: workspace.finalArrangement, terminal: .draw)

        case let .lay(combinations):
            for combination in combinations {
                // As `openBox` builds it.
                var box = MachiavelliBoxState(
                    handCards: workspace.handCards.map { MachiavelliChainCard(index: $0.index, card: $0.card, isHand: true) },
                    tableGroups: workspace.tableEntries.map { group in
                        group.map { MachiavelliChainCard(index: $0.index, card: $0.card, isHand: false) }
                    },
                    selected: [])
                said.append("press Piazza")
                said.append("box: \(MachiavelliSpeechMap.describeSelection(box.selectedCards))")
                said.append("ribbon: \(Self.ribbon(box).joined(separator: " · "))")
                let ribbon = box.allCards
                for card in combination {
                    guard let entry = ribbon.first(where: { $0.card == card }) else {
                        said.append("NOT ON THE RIBBON: \(card)")
                        continue
                    }
                    // As `toggleBoxCard` answers.
                    box.selected.append(entry.index)
                    said.append("tap \(CardText.spoken(card)) [\(entry.isHand ? "hand" : "table"), chain.card.\(entry.index)]: "
                                + MachiavelliSpeechMap.describeSelection(box.selectedCards))
                }
                let inRibbonOrder = combination.compactMap { card in ribbon.firstIndex { $0.card == card } }
                if inRibbonOrder != inRibbonOrder.sorted() { said.append("NOT IN THE RIBBON'S ORDER") }
                said.append("pool: " + box.poolEntries.map {
                    uiLocalized("machiavelli.card.a11y.selected", CardText.spoken($0.card))
                }.joined(separator: " · "))
                // As `confirmBox` does and answers.
                guard workspace.selectionIsLegalCombination(box.selected) else {
                    said.append("CONFIRM IS LOCKED")
                    continue
                }
                workspace.placeCombination(box.selected)
                said.append("press Conferma: "
                            + uiLocalized("machiavelli.box.confirmed", MachiavelliSpeechMap.meldTitle(box.selectedCards) ?? ""))
                said += Self.table(workspace)
            }
            said.append(workspace.canPass ? "press Passa" : "PASS IS BLOCKED")
            turns.append(said)
            return MachiavelliTurnPlan(finalTable: workspace.finalArrangement, terminal: .meld)
        }
    }

    /// What VoiceOver finds on the table, in its order, while the turn is the player's: the
    /// knobs (or the empty table), the three buttons with their hints, the hand.
    private static func table(_ workspace: MachiavelliWorkspace) -> [String] {
        var lines: [String] = []
        let groups = workspace.tableEntries
        if groups.isEmpty { lines.append("table: \(uiLocalized("machiavelli.table.empty"))") }
        for (index, group) in groups.enumerated() {
            let cards = group.map { $0.card }
            let actions = cards.enumerated().map { uiLocalized("machiavelli.knob.card", $0.offset + 1, CardText.spoken($0.element)) }
            lines.append("knob.\(index): \(MachiavelliSpeechMap.knobTitle(cards)) [\(actions.joined(separator: " · "))]")
        }
        // As `passBlockedReason` and `drawBlockedReason` decide, on the player's own turn.
        var pass: String?
        if !workspace.canPass {
            if workspace.placedCount == 0 {
                pass = uiLocalized("machiavelli.pass.blocked.nothing")
            } else if let broken = workspace.meldCards.first(where: { MachiavelliRules.classify($0) == nil }) {
                pass = uiLocalized("machiavelli.pass.blocked.invalid", MachiavelliSpeechMap.brokenTitle(broken))
            } else {
                pass = uiLocalized("machiavelli.pass.blocked")
            }
        }
        let draw = workspace.mustDraw ? nil : uiLocalized("machiavelli.draw.blocked")
        let buttons: [(key: String, blocked: String?)] = [
            ("machiavelli.action.piazza", nil), ("machiavelli.action.pass", pass), ("machiavelli.action.draw", draw)]
        lines.append("buttons: " + buttons
            .map { "\(uiLocalized($0.key)) (\($0.blocked ?? uiLocalized($0.key + ".hint")))" }.joined(separator: " · "))
        lines.append("header: \(uiLocalized("machiavelli.hand.header.a11y", workspace.handCards.count))")
        lines.append("hand: \(workspace.handCards.map { CardText.spoken($0.card) }.joined(separator: " · "))")
        return lines
    }

    /// The box's ribbon as VoiceOver reads it: the hand, the "Tavolo" divider, and each
    /// combination behind the divider that carries its title.
    private static func ribbon(_ box: MachiavelliBoxState) -> [String] {
        var read = box.handCards.map { CardText.spoken($0.card) }
        read.append("‹\(uiLocalized("machiavelli.box.tabledivider.a11y"))›")
        for group in box.tableGroups {
            read.append("‹\(MachiavelliSpeechMap.knobTitle(group.map { $0.card }))›")
            read += group.map { CardText.spoken($0.card) }
        }
        return read
    }
}

final class PreparedMachiavelliLinesTests: XCTestCase {

    private let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    override func setUpWithError() throws {
        let url = root.appendingPathComponent("Resources/it.lproj/Localizable.strings")
        UIStrings.override = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
    }

    override func tearDown() { UIStrings.override = nil }

    private let game = ClockTowerTutorialHands.machiavelli
    private let hero = 0

    /// Plays the prepared game with a player who uses the box, and returns what the driver
    /// told and what the player met.
    private func play() async throws -> (events: [MachiavelliEventPayload], turns: [[String]]) {
        let player = BoxPlayer(game.hero)
        let driver = game.makeDriver(hero: player)
        let stream = await driver.events(as: .player(hero))
        let listening = Task { () -> [MachiavelliEventPayload] in
            var seen: [MachiavelliEventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }
        _ = try await driver.playHand(shoe: game.shoe, firstToAct: game.firstToAct)
        await driver.endSession()
        return (await listening.value, await player.turns)
    }

    /// Whether the custode's clip for a cue is among the files that ship.
    private func isBundled(_ sound: SoundID) -> Bool {
        FileManager.default.fileExists(atPath: root.appendingPathComponent("Resources/Audio/\(sound.rawValue).mp3").path)
    }

    /// One spoken item, as the model hands it to the conductor: the custode's clip where the
    /// file ships, then what VoiceOver says.
    private func item(_ cue: MachiavelliSpeechMap.Cue, synthesis: String? = nil, fallback: Bool = false,
                      _ priority: AnnouncementPriority) -> String {
        let voice = MachiavelliSpeechMap.voice(cue)
        var parts: [String] = []
        if isBundled(voice.sound) {
            parts.append("clip \(voice.sound.rawValue)")
        } else if fallback {
            parts.append("«\(uiLocalized(voice.fallbackKey))»")       // no file: VoiceOver says the cue itself
        }
        if let synthesis { parts.append("«\(synthesis)»") }
        return "[\(priority)] " + parts.joined(separator: " + ")
    }

    // MARK: - What the table says

    func testWhatTheTableSaysThroughThePreparedGame() async throws {
        let names = [0: uiLocalized("machiavelli.name.you"), 1: uiLocalized("machiavelli.name.student")]
        XCTAssertEqual(names, [0: "Tu", 1: "lo Studente"])

        // The clips of the custode that ship today: the other cues are VoiceOver alone.
        let shipped = [MachiavelliSpeechMap.Cue.handStart, .yourTurn, .meld, .drew, .playerDrew, .handEnd, .matchEnd,
                       .opponentShift, .playerShift]
            .map { MachiavelliSpeechMap.voice($0).sound }.filter(isBundled).map(\.rawValue)
        XCTAssertEqual(shipped, ["vo_it_clock_your_turn", "vo_it_clock_meld", "vo_it_clock_match_end",
                                 "vo_it_clock_opponent_shift", "vo_it_clock_player_shift"])

        let played = try await play()
        var state = MachiavelliTableState(
            seats: [MachiavelliSeatPresentation(id: 0, position: 0), MachiavelliSeatPresentation(id: 1, position: 1)],
            heroSeatID: hero, phase: .idle)
        var said: [String] = []
        var dot: [String] = []

        // The lines of `MachiavelliTableViewModel.present`, event by event.
        for payload in played.events {
            state = MachiavelliTableReducer.reduce(state, payload)
            switch payload {
            case .handBegan:
                said.append("deal: " + item(.handStart, synthesis: MachiavelliSpeechMap.newHand(count: state.seat(hero)?.handCount ?? 0), .medium))

            case let .tableChanged(seat, table, placed, rearranged) where seat != hero:
                let titles = table.filter { meld in meld.contains { placed.contains($0) } }.compactMap { MachiavelliSpeechMap.meldTitle($0) }
                let line = MachiavelliSpeechMap.opponentMelded(name: names[seat] ?? "", titles: titles,
                                                               placed: placed.count, rearranged: rearranged)
                said.append("opponent lays: " + item(rearranged ? .opponentShift : .meld, synthesis: line,
                                                     MachiavelliSpeechMap.opponentMovePriority))

            case let .tableChanged(_, _, _, rearranged):
                said.append(rearranged
                    ? "player has passed: " + item(.playerShift, synthesis: MachiavelliSpeechMap.youRearranged(), .medium)
                    : "player has passed: nothing is said")

            case let .playerDrew(seat, _) where seat != hero:
                said.append("opponent draws: " + item(.drew, synthesis: MachiavelliSpeechMap.opponentDrew(name: names[seat] ?? ""),
                                                      MachiavelliSpeechMap.opponentMovePriority))

            case let .privateDraw(seat, card) where seat == hero:
                said.append("player has drawn: " + item(.playerDrew, synthesis: MachiavelliSpeechMap.youDrew(card),
                                                        MachiavelliSpeechMap.ownDrawPriority))

            case let .turnBegan(seat) where seat == hero:
                // `runHumanTurn`: the turn is offered once everything before it has been presented.
                said.append("turn: " + item(.yourTurn, fallback: true, .high))
                if let opponent = state.seat(1) {
                    dot.append(uiLocalized("machiavelli.dot.a11y", names[1] ?? "", opponent.handCount, opponent.score))
                }

            case let .handEnded(_, _, scores, _):
                let entries = state.seats.sorted { $0.position < $1.position }.map { (name: names[$0.id] ?? "", points: scores[$0.id] ?? 0) }
                said.append("hand ends: " + item(.handEnd, synthesis: MachiavelliSpeechMap.handScores(entries: entries), .high))

            case let .matchEnded(winner, _, _):
                said.append("game ends: " + item(.matchEnd, synthesis: MachiavelliSpeechMap.matchResult(heroWon: winner == hero,
                                                                                                    winnerName: names[winner] ?? ""), .high))
            default:
                break
            }
        }

        XCTAssertEqual(said, [
            "deal: [medium] «Hai in mano 13 carte.»",
            "turn: [high] clip vo_it_clock_your_turn",
            "player has drawn: [high] «Hai pescato: sei di cuori.»",
            "opponent lays: [high] clip vo_it_clock_meld + «lo Studente cala scala di picche dal dieci alla donna.»",
            "turn: [high] clip vo_it_clock_your_turn",
            "player has passed: nothing is said",
            "opponent lays: [high] clip vo_it_clock_meld + «lo Studente cala poker di nove.»",
            "turn: [high] clip vo_it_clock_your_turn",
            "player has passed: [medium] clip vo_it_clock_player_shift + «Hai rimaneggiato il tavolo.»",
            "opponent lays: [high] clip vo_it_clock_meld + «lo Studente cala poker di quattro.»",
            "turn: [high] clip vo_it_clock_your_turn",
            "player has passed: [medium] clip vo_it_clock_player_shift + «Hai rimaneggiato il tavolo.»",
            "opponent lays: [high] clip vo_it_clock_meld + «lo Studente cala scala di picche dal fante all'asso.»",
            "turn: [high] clip vo_it_clock_your_turn",
            "player has passed: [medium] clip vo_it_clock_player_shift + «Hai rimaneggiato il tavolo.»",
            "hand ends: [high] «Fine mano. Tu 56 punti, lo Studente 24 punti.»",
            "game ends: [high] clip vo_it_clock_match_end + «Hai vinto la partita.»",
        ])
        // Where a clip does not ship, the cue that IS the line is said by VoiceOver.
        XCTAssertEqual(uiLocalized(MachiavelliSpeechMap.voice(.yourTurn).fallbackKey), "A te la mossa.")

        // What the Studente's element reads when each turn of the player's begins. The points
        // are those of a hand that has ended: through the game they read zero.
        XCTAssertEqual(dot, [
            "lo Studente, 13 carte, 0 punti",
            "lo Studente, 10 carte, 0 punti",
            "lo Studente, 6 carte, 0 punti",
            "lo Studente, 2 carte, 0 punti",
            "lo Studente, 1 carte, 0 punti",
        ])
        // After the hand has ended it reads his points; the player's own are nowhere on screen.
        XCTAssertEqual(state.seat(1).map { uiLocalized("machiavelli.dot.a11y", names[1] ?? "", $0.handCount, $0.score) },
                       "lo Studente, 1 carte, 24 punti")
        // What the three buttons give as their reason while the turn is not the player's.
        XCTAssertEqual(uiLocalized("machiavelli.blocked.turn"), "Non è il tuo turno.")
        XCTAssertEqual(uiLocalized("machiavelli.blocked.turn.of", names[1] ?? ""), "Non è il tuo turno: gioca lo Studente.")
        XCTAssertEqual(state.seat(1)?.score, 24)
        XCTAssertEqual(state.seat(0)?.score, 56)
        XCTAssertEqual(state.heroHand, [], "Nothing is left in the hand the table shows.")
        XCTAssertEqual(state.melds.map { MachiavelliSpeechMap.knobTitle($0) }, [
            "scala di cuori dal cinque al sette", "tris di nove", "scala di picche dal fante al re",
            "scala di quadri dal sette al nove", "tris di quattro", "scala di fiori dal due al sei",
            "tris di dieci", "tris di assi",
        ])
    }

    // MARK: - What the player finds, turn by turn

    func testWhatThePlayerFindsAndHearsTurnByTurn() async throws {
        let turns = try await play().turns
        XCTAssertEqual(turns.count, 5)
        guard turns.count == 5 else { return }
        let expected: [[String]] = [
            // 1 · Nothing on the table and nothing to lay: Pesca.
            [
                "table: Tavolo vuoto.",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Non hai ancora calato nessuna carta.) · Pesca (Chiudi il turno pescando una carta.)",
                "header: La tua mano, 13 carte.",
                "hand: re di picche · cinque di cuori · sette di cuori · dieci di cuori · asso di cuori · sette di quadri · otto di quadri · asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori",
                "press Pesca",
            ],
            // 2 · The Studente's run is on the table. Five, six and seven of hearts; then Passa.
            [
                "knob.0: scala di picche dal dieci alla donna [carta 1, dieci di picche · carta 2, fante di picche · carta 3, donna di picche]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Non hai ancora calato nessuna carta.) · Pesca (Chiudi il turno pescando una carta.)",
                "header: La tua mano, 14 carte.",
                "hand: re di picche · cinque di cuori · sei di cuori · sette di cuori · dieci di cuori · asso di cuori · sette di quadri · otto di quadri · asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori",
                "press Piazza",
                "box: Nessuna carta selezionata",
                "ribbon: " + [
                    "re di picche", "cinque di cuori", "sei di cuori", "sette di cuori", "dieci di cuori",
                    "asso di cuori", "sette di quadri", "otto di quadri", "asso di quadri", "due di fiori",
                    "tre di fiori", "cinque di fiori", "sei di fiori", "dieci di fiori",
                    "‹Tavolo. Sotto, le carte già calate.›", "‹scala di picche dal dieci alla donna›",
                    "dieci di picche", "fante di picche", "donna di picche"
                ].joined(separator: " · "),
                "tap cinque di cuori [hand, chain.card.1]: 1 carte dello stesso rango, cinque",
                "tap sei di cuori [hand, chain.card.13]: 2 carte di cuori, scala incompleta",
                "tap sette di cuori [hand, chain.card.2]: 3 carte, scala di cuori dal cinque al sette, valida",
                "pool: cinque di cuori, selezionata · sei di cuori, selezionata · sette di cuori, selezionata",
                "press Conferma: Calata scala di cuori dal cinque al sette.",
                "knob.0: scala di picche dal dieci alla donna [carta 1, dieci di picche · carta 2, fante di picche · carta 3, donna di picche]",
                "knob.1: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Chiudi il turno avendo calato almeno una carta.) · Pesca (Hai già calato delle carte.)",
                "header: La tua mano, 11 carte.",
                "hand: re di picche · dieci di cuori · asso di cuori · sette di quadri · otto di quadri · asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori",
                "press Passa",
            ],
            // 3 · Four nines have come. The king on the run of spades, which goes to the end of the table; then a nine between the seven and the eight of diamonds.
            [
                "knob.0: scala di picche dal dieci alla donna [carta 1, dieci di picche · carta 2, fante di picche · carta 3, donna di picche]",
                "knob.1: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.2: poker di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di quadri · carta 4, nove di fiori]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Non hai ancora calato nessuna carta.) · Pesca (Chiudi il turno pescando una carta.)",
                "header: La tua mano, 11 carte.",
                "hand: re di picche · dieci di cuori · asso di cuori · sette di quadri · otto di quadri · asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori",
                "press Piazza",
                "box: Nessuna carta selezionata",
                "ribbon: " + [
                    "re di picche", "dieci di cuori", "asso di cuori", "sette di quadri", "otto di quadri",
                    "asso di quadri", "due di fiori", "tre di fiori", "cinque di fiori", "sei di fiori",
                    "dieci di fiori", "‹Tavolo. Sotto, le carte già calate.›",
                    "‹scala di picche dal dieci alla donna›", "dieci di picche", "fante di picche",
                    "donna di picche", "‹scala di cuori dal cinque al sette›", "cinque di cuori", "sei di cuori",
                    "sette di cuori", "‹poker di nove›", "nove di picche", "nove di cuori", "nove di quadri",
                    "nove di fiori"
                ].joined(separator: " · "),
                "tap re di picche [hand, chain.card.8]: 1 carte dello stesso rango, re",
                "tap dieci di picche [table, chain.card.11]: 2 carte di picche, scala incompleta",
                "tap fante di picche [table, chain.card.12]: 3 carte di picche, scala incompleta",
                "tap donna di picche [table, chain.card.13]: 4 carte, scala di picche dal dieci al re, valida",
                "pool: re di picche, selezionata · dieci di picche, selezionata · fante di picche, selezionata · donna di picche, selezionata",
                "press Conferma: Calata scala di picche dal dieci al re.",
                "knob.0: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.1: poker di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di quadri · carta 4, nove di fiori]",
                "knob.2: scala di picche dal dieci al re [carta 1, dieci di picche · carta 2, fante di picche · carta 3, donna di picche · carta 4, re di picche]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Chiudi il turno avendo calato almeno una carta.) · Pesca (Hai già calato delle carte.)",
                "header: La tua mano, 10 carte.",
                "hand: dieci di cuori · asso di cuori · sette di quadri · otto di quadri · asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori",
                "press Piazza",
                "box: Nessuna carta selezionata",
                "ribbon: " + [
                    "dieci di cuori", "asso di cuori", "sette di quadri", "otto di quadri", "asso di quadri",
                    "due di fiori", "tre di fiori", "cinque di fiori", "sei di fiori", "dieci di fiori",
                    "‹Tavolo. Sotto, le carte già calate.›", "‹scala di cuori dal cinque al sette›",
                    "cinque di cuori", "sei di cuori", "sette di cuori", "‹poker di nove›", "nove di picche",
                    "nove di cuori", "nove di quadri", "nove di fiori", "‹scala di picche dal dieci al re›",
                    "dieci di picche", "fante di picche", "donna di picche", "re di picche"
                ].joined(separator: " · "),
                "tap sette di quadri [hand, chain.card.4]: 1 carte dello stesso rango, sette",
                "tap otto di quadri [hand, chain.card.5]: 2 carte di quadri, scala incompleta",
                "tap nove di quadri [table, chain.card.19]: 3 carte, scala di quadri dal sette al nove, valida",
                "pool: sette di quadri, selezionata · otto di quadri, selezionata · nove di quadri, selezionata",
                "press Conferma: Calata scala di quadri dal sette al nove.",
                "knob.0: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.1: tris di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di fiori]",
                "knob.2: scala di picche dal dieci al re [carta 1, dieci di picche · carta 2, fante di picche · carta 3, donna di picche · carta 4, re di picche]",
                "knob.3: scala di quadri dal sette al nove [carta 1, sette di quadri · carta 2, otto di quadri · carta 3, nove di quadri]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Chiudi il turno avendo calato almeno una carta.) · Pesca (Hai già calato delle carte.)",
                "header: La tua mano, 8 carte.",
                "hand: dieci di cuori · asso di cuori · asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori",
                "press Passa",
            ],
            // 4 · Four fours have come. A four among the clubs; then the ten off the run of spades, with the two tens.
            [
                "knob.0: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.1: tris di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di fiori]",
                "knob.2: scala di picche dal dieci al re [carta 1, dieci di picche · carta 2, fante di picche · carta 3, donna di picche · carta 4, re di picche]",
                "knob.3: scala di quadri dal sette al nove [carta 1, sette di quadri · carta 2, otto di quadri · carta 3, nove di quadri]",
                "knob.4: poker di quattro [carta 1, quattro di picche · carta 2, quattro di cuori · carta 3, quattro di quadri · carta 4, quattro di fiori]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Non hai ancora calato nessuna carta.) · Pesca (Chiudi il turno pescando una carta.)",
                "header: La tua mano, 8 carte.",
                "hand: dieci di cuori · asso di cuori · asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori",
                "press Piazza",
                "box: Nessuna carta selezionata",
                "ribbon: " + [
                    "dieci di cuori", "asso di cuori", "asso di quadri", "due di fiori", "tre di fiori",
                    "cinque di fiori", "sei di fiori", "dieci di fiori", "‹Tavolo. Sotto, le carte già calate.›",
                    "‹scala di cuori dal cinque al sette›", "cinque di cuori", "sei di cuori", "sette di cuori",
                    "‹tris di nove›", "nove di picche", "nove di cuori", "nove di fiori",
                    "‹scala di picche dal dieci al re›", "dieci di picche", "fante di picche", "donna di picche",
                    "re di picche", "‹scala di quadri dal sette al nove›", "sette di quadri", "otto di quadri",
                    "nove di quadri", "‹poker di quattro›", "quattro di picche", "quattro di cuori",
                    "quattro di quadri", "quattro di fiori"
                ].joined(separator: " · "),
                "tap due di fiori [hand, chain.card.0]: 1 carte dello stesso rango, due",
                "tap tre di fiori [hand, chain.card.1]: 2 carte di fiori, scala incompleta",
                "tap cinque di fiori [hand, chain.card.2]: 3 carte di fiori, scala incompleta",
                "tap sei di fiori [hand, chain.card.3]: 4 carte di fiori, scala incompleta",
                "tap quattro di fiori [table, chain.card.24]: 5 carte, scala di fiori dal due al sei, valida",
                "pool: due di fiori, selezionata · tre di fiori, selezionata · cinque di fiori, selezionata · sei di fiori, selezionata · quattro di fiori, selezionata",
                "press Conferma: Calata scala di fiori dal due al sei.",
                "knob.0: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.1: tris di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di fiori]",
                "knob.2: scala di picche dal dieci al re [carta 1, dieci di picche · carta 2, fante di picche · carta 3, donna di picche · carta 4, re di picche]",
                "knob.3: scala di quadri dal sette al nove [carta 1, sette di quadri · carta 2, otto di quadri · carta 3, nove di quadri]",
                "knob.4: tris di quattro [carta 1, quattro di picche · carta 2, quattro di cuori · carta 3, quattro di quadri]",
                "knob.5: scala di fiori dal due al sei [carta 1, due di fiori · carta 2, tre di fiori · carta 3, quattro di fiori · carta 4, cinque di fiori · carta 5, sei di fiori]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Chiudi il turno avendo calato almeno una carta.) · Pesca (Hai già calato delle carte.)",
                "header: La tua mano, 4 carte.",
                "hand: dieci di cuori · asso di cuori · asso di quadri · dieci di fiori",
                "press Piazza",
                "box: Nessuna carta selezionata",
                "ribbon: " + [
                    "dieci di cuori", "asso di cuori", "asso di quadri", "dieci di fiori",
                    "‹Tavolo. Sotto, le carte già calate.›", "‹scala di cuori dal cinque al sette›",
                    "cinque di cuori", "sei di cuori", "sette di cuori", "‹tris di nove›", "nove di picche",
                    "nove di cuori", "nove di fiori", "‹scala di picche dal dieci al re›", "dieci di picche",
                    "fante di picche", "donna di picche", "re di picche", "‹scala di quadri dal sette al nove›",
                    "sette di quadri", "otto di quadri", "nove di quadri", "‹tris di quattro›",
                    "quattro di picche", "quattro di cuori", "quattro di quadri",
                    "‹scala di fiori dal due al sei›", "due di fiori", "tre di fiori", "quattro di fiori",
                    "cinque di fiori", "sei di fiori"
                ].joined(separator: " · "),
                "tap dieci di cuori [hand, chain.card.4]: 1 carte dello stesso rango, dieci",
                "tap dieci di fiori [hand, chain.card.5]: 2 carte dello stesso rango, dieci",
                "tap dieci di picche [table, chain.card.14]: 3 carte, tris di dieci, valida",
                "pool: dieci di cuori, selezionata · dieci di fiori, selezionata · dieci di picche, selezionata",
                "press Conferma: Calata tris di dieci.",
                "knob.0: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.1: tris di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di fiori]",
                "knob.2: scala di picche dal fante al re [carta 1, fante di picche · carta 2, donna di picche · carta 3, re di picche]",
                "knob.3: scala di quadri dal sette al nove [carta 1, sette di quadri · carta 2, otto di quadri · carta 3, nove di quadri]",
                "knob.4: tris di quattro [carta 1, quattro di picche · carta 2, quattro di cuori · carta 3, quattro di quadri]",
                "knob.5: scala di fiori dal due al sei [carta 1, due di fiori · carta 2, tre di fiori · carta 3, quattro di fiori · carta 4, cinque di fiori · carta 5, sei di fiori]",
                "knob.6: tris di dieci [carta 1, dieci di picche · carta 2, dieci di cuori · carta 3, dieci di fiori]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Chiudi il turno avendo calato almeno una carta.) · Pesca (Hai già calato delle carte.)",
                "header: La tua mano, 2 carte.",
                "hand: asso di cuori · asso di quadri",
                "press Passa",
            ],
            // 5 · The Studente's ace is on the run. Off it again, with the two aces: the hand is empty.
            [
                "knob.0: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.1: tris di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di fiori]",
                "knob.2: scala di picche dal fante all'asso [carta 1, fante di picche · carta 2, donna di picche · carta 3, re di picche · carta 4, asso di picche]",
                "knob.3: scala di quadri dal sette al nove [carta 1, sette di quadri · carta 2, otto di quadri · carta 3, nove di quadri]",
                "knob.4: tris di quattro [carta 1, quattro di picche · carta 2, quattro di cuori · carta 3, quattro di quadri]",
                "knob.5: scala di fiori dal due al sei [carta 1, due di fiori · carta 2, tre di fiori · carta 3, quattro di fiori · carta 4, cinque di fiori · carta 5, sei di fiori]",
                "knob.6: tris di dieci [carta 1, dieci di picche · carta 2, dieci di cuori · carta 3, dieci di fiori]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Non hai ancora calato nessuna carta.) · Pesca (Chiudi il turno pescando una carta.)",
                "header: La tua mano, 2 carte.",
                "hand: asso di cuori · asso di quadri",
                "press Piazza",
                "box: Nessuna carta selezionata",
                "ribbon: " + [
                    "asso di cuori", "asso di quadri", "‹Tavolo. Sotto, le carte già calate.›",
                    "‹scala di cuori dal cinque al sette›", "cinque di cuori", "sei di cuori", "sette di cuori",
                    "‹tris di nove›", "nove di picche", "nove di cuori", "nove di fiori",
                    "‹scala di picche dal fante all'asso›", "fante di picche", "donna di picche", "re di picche",
                    "asso di picche", "‹scala di quadri dal sette al nove›", "sette di quadri", "otto di quadri",
                    "nove di quadri", "‹tris di quattro›", "quattro di picche", "quattro di cuori",
                    "quattro di quadri", "‹scala di fiori dal due al sei›", "due di fiori", "tre di fiori",
                    "quattro di fiori", "cinque di fiori", "sei di fiori", "‹tris di dieci›", "dieci di picche",
                    "dieci di cuori", "dieci di fiori"
                ].joined(separator: " · "),
                "tap asso di cuori [hand, chain.card.0]: 1 carte dello stesso rango, assi",
                "tap asso di quadri [hand, chain.card.1]: 2 carte dello stesso rango, assi",
                "tap asso di picche [table, chain.card.11]: 3 carte, tris di assi, valida",
                "pool: asso di cuori, selezionata · asso di quadri, selezionata · asso di picche, selezionata",
                "press Conferma: Calata tris di assi.",
                "knob.0: scala di cuori dal cinque al sette [carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di cuori]",
                "knob.1: tris di nove [carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di fiori]",
                "knob.2: scala di picche dal fante al re [carta 1, fante di picche · carta 2, donna di picche · carta 3, re di picche]",
                "knob.3: scala di quadri dal sette al nove [carta 1, sette di quadri · carta 2, otto di quadri · carta 3, nove di quadri]",
                "knob.4: tris di quattro [carta 1, quattro di picche · carta 2, quattro di cuori · carta 3, quattro di quadri]",
                "knob.5: scala di fiori dal due al sei [carta 1, due di fiori · carta 2, tre di fiori · carta 3, quattro di fiori · carta 4, cinque di fiori · carta 5, sei di fiori]",
                "knob.6: tris di dieci [carta 1, dieci di picche · carta 2, dieci di cuori · carta 3, dieci di fiori]",
                "knob.7: tris di assi [carta 1, asso di picche · carta 2, asso di cuori · carta 3, asso di quadri]",
                "buttons: Piazza (Apri il riquadro per comporre una combinazione.) · Passa (Chiudi il turno avendo calato almeno una carta.) · Pesca (Hai già calato delle carte.)",
                "header: La tua mano, 0 carte.",
                "hand: ",
                "press Passa",
            ],
        ]
        for (index, turn) in turns.enumerated() {
            XCTAssertEqual(turn, expected[index], "turn \(index + 1)")
        }
    }
}
