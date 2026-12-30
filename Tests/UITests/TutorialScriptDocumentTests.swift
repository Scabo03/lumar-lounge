// TutorialScriptDocumentTests.swift
// =====================================================================
// The tutorials as the app has them, held to the tutorials as they are written (D-148,
// D-150). The scripts in docs/tutorial/ are the source of every word the croupier says and of
// every reason a dimmed button gives: `stringhe.py` carries them into the strings, and this
// is what fails if the app's steps, its strings and the documents stop saying the same thing.
//
// It also keeps the one declared exception to "describe, never advise" inside its fence
// (D-139): advice lives under the `tutorial.` prefix, and nowhere else.

import XCTest
@testable import UI
import GameEngine
import GameWorld

final class TutorialScriptDocumentTests: XCTestCase {

    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private static func strings(_ language: String) -> [String: String] {
        let url = root.appendingPathComponent("Resources/\(language).lproj/Localizable.strings")
        guard let contents = try? String(contentsOf: url, encoding: .utf8),
              let regex = try? NSRegularExpression(pattern: #""([^"]+)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;"#) else { return [:] }
        var result: [String: String] = [:]
        for match in regex.matches(in: contents, range: NSRange(contents.startIndex..., in: contents)) {
            guard let k = Range(match.range(at: 1), in: contents), let v = Range(match.range(at: 2), in: contents) else { continue }
            result[String(contents[k])] = String(contents[v])
        }
        return result
    }

    private static let italian = strings("it")
    private static let english = strings("en")

    /// One step as a script document writes it.
    private struct Written {
        let id: String
        let kind: String
        var phrases: [String: String] = [:]
    }

    private func written(_ game: TutorialGame) throws -> [Written] {
        let url = Self.root.appendingPathComponent("docs/tutorial/copione-\(game.rawValue).md")
        let text = try String(contentsOf: url, encoding: .utf8)
        var steps: [Written] = []
        let markers = ["> **Croupier:**": "main", "> **Prima ripetizione:**": "rep1", "> **Seconda ripetizione:**": "rep2"]
        for line in text.components(separatedBy: "\n") {
            if line.hasPrefix("### "), let heading = line.dropFirst(4).split(separator: "·").first.map({ $0.trimmingCharacters(in: .whitespaces) }) {
                let parts = line.dropFirst(4).components(separatedBy: " · ")
                if parts.count >= 2 { steps.append(Written(id: heading, kind: parts[1])) }
                continue
            }
            for (marker, kind) in markers where line.hasPrefix(marker) {
                guard let open = line.firstIndex(of: "«"), let close = line.lastIndex(of: "»"), !steps.isEmpty else { continue }
                steps[steps.count - 1].phrases[kind] = String(line[line.index(after: open)..<close])
            }
        }
        return steps
    }

    /// What the screen shows where the voice says something else (Blackjack, D-095).
    private func shown(_ text: String, _ game: TutorialGame) -> String {
        guard game == .blackjack else { return text }
        var result = text
        for (said, written) in [("Puntata massima", "Max"), ("Carta", "Hit"), ("Resa", "Surrender")] {
            result = result.replacingOccurrences(of: "\\b\(said)\\b", with: written, options: .regularExpression)
        }
        return result
    }

    // MARK: - The steps are the document's

    func testEveryScriptHasTheStepsOfItsDocumentInOrder() throws {
        for game in TutorialGame.allCases {
            let script = TutorialScript.of(game)
            let document = try written(game)
            XCTAssertEqual(script.steps.map(\.id), document.map(\.id), "\(game): the steps are not the document's")
            XCTAssertEqual(script.steps.map(\.kind.rawValue), document.map(\.kind), "\(game): a step is not of the kind its document says")
        }
    }

    func testTheCountsAreTheOnesTheDocumentsDeclare() {
        XCTAssertEqual(TutorialScript.riverwoodTexas.steps.count, 50)
        XCTAssertEqual(TutorialScript.riverwoodDraw.steps.count, 45)
        XCTAssertEqual(TutorialScript.riverwoodBlackjack.steps.count, 44)
        XCTAssertEqual(TutorialScript.skypoolOmaha.steps.count, 47)
        XCTAssertEqual(TutorialScript.clockTowerStud.steps.count, 45)
        XCTAssertEqual(TutorialScript.clockTowerMachiavelli.steps.count, 50)
    }

    // MARK: - The words are the document's

    func testEveryPhraseIsInTheStringsAsItsDocumentWritesIt() throws {
        for game in TutorialGame.allCases {
            let script = TutorialScript.of(game)
            let document = try written(game)
            for (step, doc) in zip(script.steps, document) {
                let lines: [TutorialLine] = step.kind == .says ? [.main] : [.main, .rep1, .rep2]
                XCTAssertEqual(Set(doc.phrases.keys), Set(lines.map(\.rawValue)),
                               "\(step.id): a step that only says has one phrase, every other has its two repetitions")
                for line in lines {
                    let key = script.phraseKey(step, line)
                    let text = try XCTUnwrap(doc.phrases[line.rawValue], "\(step.id) \(line)")
                    XCTAssertEqual(Self.italian[key], shown(text, game), "\(key) is not what the document says")
                    XCTAssertNotNil(Self.english[key], "\(key) has no English")
                    XCTAssertNotNil(Self.italian[key + ".clip"], "\(key) names no clip")
                    XCTAssertLessThanOrEqual(text.count, 220, "\(key): a phrase this long is two phrases")
                }
            }
        }
    }

    func testAPhraseAsVoiceOverSaysItUsesTheGamesPhoneticSpellings() {
        // The synthesis fallback, and every reason of a dimmed button, is read by VoiceOver.
        XCTAssertEqual(Self.italian["tutorial.texas.t18.rep1.say"], "Restare costa quaranta fiches, e la tua mano le vale. Premi col.")
        XCTAssertEqual(Self.italian["tutorial.texas.t18.fold.say"],
                       "Non fouldare: re e donna dello stesso seme sono una buona mano, e restare costa poco.")
        XCTAssertNil(Self.italian["tutorial.texas.t04.main.say"], "where the two writings are the same there is one")
        for (key, value) in Self.italian where key.hasPrefix("tutorial.") && key.hasSuffix(".say") {
            for english in ["Check", "Call", "Fold", "All-in", "all-in", "showdown", "foldare"] {
                XCTAssertNil(value.range(of: "\\b\(english)\\b", options: .regularExpression),
                             "\(key) would be read as written: \(value)")
            }
        }
    }

    func testAtBlackjackTheSubtitleShowsWhatIsWrittenAndTheVoiceSaysWhatVoiceOverSays() {
        XCTAssertEqual(Self.italian["tutorial.blackjack.b19.rep1"], "Tredici è poco contro un otto. Premi Hit.")
        XCTAssertEqual(Self.italian["tutorial.blackjack.b19.rep1.say"], "Tredici è poco contro un otto. Premi Carta.")
        XCTAssertEqual(Self.italian["tutorial.blackjack.b37.rep1"], "Sedici contro dieci: si perde metà. Premi Surrender.")
        XCTAssertEqual(Self.italian["tutorial.blackjack.b16.rep2"]?.contains("dopo Max"), true)
    }

    func testIdenticalPhrasesShareOneClip() {
        // The same words are one file, across steps and across games (D-146).
        XCTAssertEqual(Self.italian["tutorial.draw.d03.main.clip"], "tut_rw_texas_t03_m")
        XCTAssertEqual(Self.italian["tutorial.blackjack.b04.main.clip"], "tut_rw_texas_t03_m")
        XCTAssertEqual(Self.italian["tutorial.texas.t29.rep2.clip"], "tut_rw_texas_t09_r2")
        XCTAssertEqual(Self.italian["tutorial.texas.t18.main.clip"], "tut_rw_texas_t18_m")
        // …for ONE voice. Each casino's croupier is a voice of its own: the same words said by
        // the Riverwood's croupier and by the Skypool's are two clips (D-154).
        let voiceOf: [String: String] = ["texas": "rw", "draw": "rw", "blackjack": "rw", "omaha": "sky",
                                         "stud": "ct", "machiavelli": "ct"]
        var clipOfText: [String: String] = [:]
        for (key, clip) in Self.italian where key.hasPrefix("tutorial.") && key.hasSuffix(".clip") {
            let phrase = String(key.dropLast(".clip".count))
            let game = String(phrase.split(separator: ".")[1])
            guard let voice = voiceOf[game] else { XCTFail("\(key): a game with no voice"); continue }
            XCTAssertTrue(clip.hasPrefix("tut_\(voice)_"), "\(key) names a clip of another voice: \(clip)")
            let said = voice + "|" + (Self.italian[phrase + ".say"] ?? Self.italian[phrase] ?? "")
            if let other = clipOfText[said] { XCTAssertEqual(clip, other, "two clips for «\(said)»") }
            clipOfText[said] = clip
        }
        let perVoice = Dictionary(grouping: Set(clipOfText.values)) { $0.split(separator: "_")[1] }.mapValues(\.count)
        XCTAssertEqual(perVoice, ["rw": 209, "sky": 76, "ct": 148], "the distinct phrases the documents count, voice by voice")
        XCTAssertEqual(Self.italian["tutorial.omaha.o28.rep2.clip"], "tut_sky_omaha_o09_r2", "within a voice the words are shared")
        // The keeper tells two games: his welcome, his farewell and the start of the tour are
        // said once, and the Machiavelli's six rounds in the box share their repetitions.
        XCTAssertEqual(Self.italian["tutorial.machiavelli.m01.main.clip"], "tut_ct_stud_s01_m")
        XCTAssertEqual(Self.italian["tutorial.machiavelli.m49.main.clip"], "tut_ct_stud_s44_m")
        XCTAssertEqual(Self.italian["tutorial.machiavelli.m43.rep2.clip"], "tut_ct_machiavelli_m19_r2")
        XCTAssertEqual(Self.italian["tutorial.machiavelli.m44.rep1.clip"], "tut_ct_machiavelli_m20_r1")
    }

    func testInEnglishAPhraseHasNoClip() {
        // The clips are Italian: in English every phrase is synthesised (meccanismo, §15).
        XCTAssertTrue(Self.english.keys.filter { $0.hasPrefix("tutorial.") && $0.hasSuffix(".clip") }.isEmpty)
    }

    // MARK: - The reasons of the dimmed buttons

    /// The controls a step asks for, the request it leads up to included.
    private func asked(_ script: TutorialScript, at index: Int) -> Set<TutorialControl> {
        var all = Set(script.steps[index].expected)
        guard script.steps[index].kind == .says else { return all }
        var next = index + 1
        while script.steps.indices.contains(next), script.steps[next].start == .afterPrevious {
            all.formUnion(script.steps[next].expected)
            if script.steps[next].kind != .says { break }
            next += 1
        }
        return all
    }

    /// Whether a step is played inside a box — the raise box, the exchange, the wager. The
    /// table's own buttons are then behind it, out of VoiceOver's reach and of the finger's
    /// (D-118): the step's reasons are for the box's controls.
    private func isInABox(_ step: TutorialStep, _ script: TutorialScript) -> Bool {
        if case .value = step.goal { return true }
        if case let .cursor(target) = step.goal, target.hasPrefix("raise.") { return true }
        let named = Set(step.dimmed.keys).union(step.expected)
        return named.contains { !script.actionControls.contains($0) && $0 != .leave }
    }

    func testAtEveryStepEveryActionButtonIsEitherAskedForOrDimmedWithAReason() {
        for game in TutorialGame.allCases {
            let script = TutorialScript.of(game)
            var checked = 0
            for (index, step) in script.steps.enumerated() where !isInABox(step, script) {
                let wanted = asked(script, at: index)
                for control in script.actionControls where !wanted.contains(control) {
                    XCTAssertNotNil(step.dimmed[control],
                                    "\(step.id): \(control.id) is neither what the step asks for nor dimmed — a dead button")
                }
                for control in step.dimmed.keys {
                    XCTAssertFalse(step.expected.contains(control), "\(step.id): \(control.id) is both asked for and dimmed")
                }
                checked += 1
            }
            XCTAssertGreaterThan(checked, 30, "\(game): the check must actually look at the steps")
        }
    }

    func testEveryReasonExistsInBothLanguages() {
        for game in TutorialGame.allCases {
            let script = TutorialScript.of(game)
            for step in script.steps {
                var keys = [step.waiting]
                for dim in step.dimmed.values {
                    switch dim {
                    case let .always(key): keys.append(key)
                    case let .offTarget(low, high): keys += [low, high]
                    }
                }
                if step.kind == .choose { keys.append("tutorial.\(game.rawValue).\(step.id.lowercased()).choice") }
                for key in keys {
                    XCTAssertNotNil(Self.italian[key], "\(step.id): \(key) is not in the Italian strings")
                    XCTAssertNotNil(Self.english[key], "\(step.id): \(key) is not in the English strings")
                }
            }
        }
    }

    func testNoReasonWrittenInADocumentIsLeftUnused() {
        var used: Set<String> = []
        for game in TutorialGame.allCases {
            let script = TutorialScript.of(game)
            for step in script.steps {
                used.insert(step.waiting)
                for line in [TutorialLine.main, .rep1, .rep2] { used.insert(script.phraseKey(step, line)) }
                used.insert("tutorial.\(game.rawValue).\(step.id.lowercased()).choice")
                for dim in step.dimmed.values {
                    switch dim {
                    case let .always(key): used.insert(key)
                    case let .offTarget(low, high): used.formUnion([low, high])
                    }
                }
            }
        }
        let games = TutorialGame.allCases.map { "tutorial.\($0.rawValue)." }
        let written = Self.italian.keys.filter { key in
            games.contains { key.hasPrefix($0) } && !key.hasSuffix(".say") && !key.hasSuffix(".clip")
        }
        let orphans = written.filter { !used.contains($0) }.sorted()
        XCTAssertEqual(orphans, [], "written in a script, in the strings, and never shown by any step")
    }

    func testEveryTutorialStringIsInBothLanguages() {
        let italian = Self.italian.keys.filter { $0.hasPrefix("tutorial.") || $0.hasPrefix("settings.tutorial.") }
            .filter { !$0.hasSuffix(".say") && !$0.hasSuffix(".clip") }
        XCTAssertGreaterThan(italian.count, 350)
        for key in italian { XCTAssertNotNil(Self.english[key], "\(key) has no English") }
    }

    // MARK: - The exception to "describe, never advise" stays inside its fence (D-139)

    func testAdviceLivesOnlyUnderTheTutorialPrefix() {
        // The reasons of the dimmed buttons ARE advice — "do not fold: staying in is free" —
        // and that is allowed in a tutorial and nowhere else. The fence is the key's prefix,
        // not a list of words: any other key that advised would still be a defect.
        let advising = try! NSRegularExpression(pattern: "^Non (foldare|fouldare|rilanciare|chiamare|puntare|passare|stare|raddoppiare|arrenderti|chiedere|aprire|scartare|limitarti)\\b")
        var inside = 0
        for (key, value) in Self.italian {
            let advises = advising.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)) != nil
            guard advises else { continue }
            XCTAssertTrue(key.hasPrefix("tutorial."), "\(key) advises a move outside a tutorial: \(value)")
            inside += 1
        }
        XCTAssertGreaterThan(inside, 60, "the scan must actually find the tutorials' reasons")
    }

    // MARK: - The prepared hands are the ones the steps talk about

    func testTheExchangesTheDrawAsksForAreTheOnesOfItsPreparedDeals() {
        let script = TutorialScript.riverwoodDraw
        let deals = RiverwoodTutorialHands.draw.deals
        let values = script.steps.compactMap { step -> TutorialValue? in
            if case let .value(value) = step.goal { return value }
            return nil
        }
        XCTAssertEqual(values, [.cards(Set(deals[0].heroDiscards ?? [])), .cards(Set(deals[1].heroDiscards ?? []))])
    }

    func testTheWagerTheBlackjackAsksForIsTheOneOfItsPreparedShoe() {
        let wager = TutorialScript.riverwoodBlackjack.steps.first { $0.id == "B15" }?.goal
        XCTAssertEqual(wager, .value(.amount(RiverwoodTutorialHands.blackjack.bet)))
    }

    func testTheCeilingTheOmahaAsksForIsThePotOfItsPreparedHand() {
        // Four seats see the flop for a big blind each: that is the pot, and at Pot Limit it is
        // the most the player may bet. `PreparedOmahaHandsTests` holds the engine to the same number.
        XCTAssertEqual(TutorialScript.skypoolOmahaCeiling, .amount(160))
        let asked = TutorialScript.skypoolOmaha.steps.compactMap { step -> TutorialValue? in
            if case let .value(value) = step.goal { return value }
            return step.requires
        }
        XCTAssertEqual(asked, [.amount(160), .amount(160)])
        XCTAssertEqual(SkypoolTutorialHands.omaha.hands[1].hero.last, .bet(160))
    }

    /// The one sentence every tutorial ends on, before the farewell (D-153).
    func testEveryTutorialPointsToTheRulesJustBeforeItsFarewell() {
        let sentence = "Le regole di ogni gioco, con tutte le combinazioni, le trovi quando vuoi nella sezione Regole della schermata iniziale."
        for game in TutorialGame.allCases {
            let script = TutorialScript.of(game)
            let steps = script.steps
            XCTAssertEqual(steps.last?.goal, .press(.leave), "\(game): the last step is the way out")
            let rules = steps[steps.count - 2]
            XCTAssertEqual(rules.goal, .spoken)
            XCTAssertEqual(Self.italian[script.phraseKey(rules, .main)], sentence, "\(game)")
        }
        // One voice, one clip: the three games of the Riverwood share theirs.
        let clips = Set(["texas.t49", "draw.d44", "blackjack.b43"].map { Self.italian["tutorial.\($0).main.clip"] })
        XCTAssertEqual(clips, ["tut_rw_texas_t49_m"])
        XCTAssertEqual(Self.italian["tutorial.omaha.o45.main.clip"], "tut_sky_omaha_o45_m")
        XCTAssertEqual(Self.italian["tutorial.stud.s43.main.clip"], "tut_ct_stud_s43_m")
        XCTAssertEqual(Self.italian["tutorial.machiavelli.m48.main.clip"], "tut_ct_stud_s43_m", "the keeper says it once")
    }

    func testTheCombinationsTheMachiavelliAsksForAreTheOnesOfItsPreparedGame() {
        // Six rounds in the box of Piazza: each asks for a selection, and then for Confirm on
        // that same selection. They are the prepared game's own, in its order — and each is a
        // combination the engine accepts. `PreparedMachiavelliGameTests` plays them from the driver.
        let composed = ClockTowerTutorialHands.machiavelli.hero.flatMap { turn -> [[Card]] in
            if case let .lay(combinations) = turn { return combinations }
            return []
        }
        XCTAssertEqual(composed.count, 6)
        for cards in composed { XCTAssertNotNil(MachiavelliRules.classify(cards), "\(cards) is not a combination") }
        let steps = TutorialScript.clockTowerMachiavelli.steps
        let selected = steps.compactMap { step -> TutorialValue? in
            if case let .value(value) = step.goal { return value }
            return nil
        }
        let confirmed = steps.filter { $0.goal == .press(.boxConfirm) }.compactMap(\.requires)
        XCTAssertEqual(selected, composed.map { .cards(Set($0)) })
        XCTAssertEqual(confirmed, selected, "Confirm is asked for on the selection the step before it asked for")
        // The first of them is the run the card drawn at the first turn completes.
        let hearts = [Rank.five, .six, .seven].map { Card($0, .hearts) }
        XCTAssertEqual(selected.first, .cards(Set(hearts)))
        XCTAssertEqual(ClockTowerTutorialHands.machiavelli.hero.first, .draw)
        XCTAssertEqual(steps.filter { $0.goal == .press(.draw) }.count, 1, "the player draws once: at the first turn")
        XCTAssertEqual(steps.filter { $0.goal == .press(.pass) }.count, 4, "and passes four times: the last one goes out")
    }

    func testTheRaiseTheStudAsksForIsTheOneOfItsPreparedHand() {
        // Fifth street of the first hand: the player raises to 120, two presses of "più" above
        // the minimum. `PreparedStudHandsTests` holds the engine to the same number.
        XCTAssertEqual(TutorialScript.clockTowerStudRaise, .amount(120))
        XCTAssertTrue(ClockTowerTutorialHands.stud.hands[0].hero.contains(.raise(120)))
        let asked = TutorialScript.clockTowerStud.steps.compactMap { step -> TutorialValue? in
            if case let .value(value) = step.goal { return value }
            return step.requires
        }
        XCTAssertEqual(asked, [.amount(120), .amount(120)])
        var box = RaiseBoxState(minTo: 100, maxTo: 300, isBet: false)
        box.increase(); box.increase()
        XCTAssertEqual(box.value, 120, "two presses of plus from the minimum")
    }

    func testEveryFindStepLooksForAnElementTheTableHas() {
        let known: Set<String> = ["hero.stack", "hero.cards", "table.pot", "table.board", "opponent.1", "raise.allin",
                                  "drawtable.pot", "drawtable.phase", "blackjack.dealer", "blackjack.stakes",
                                  "omahatable.pot", "omahatable.board", "raise.cap",
                                  "hero.board", "opponent.1.board", "opponent.2.board",
                                  "machiavelli.hand.header", "machiavelli.table.empty", "machiavelli.knob.0",
                                  "machiavelli.box.restart"]
        for game in TutorialGame.allCases {
            for step in TutorialScript.of(game).steps {
                if case let .cursor(target) = step.goal {
                    XCTAssertTrue(known.contains(target), "\(step.id) looks for \(target)")
                }
            }
        }
    }
}
