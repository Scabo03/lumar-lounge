import XCTest
@testable import UI
import GameEngine
import GameWorld

/// The pages of the Rules section as data (D-152): their shape, their examples, and what
/// VoiceOver is given for every item — in both languages, on the real strings.
final class RulesPagesTests: XCTestCase {

    override func setUpWithError() throws { UIStrings.override = try RulesStrings.table("it") }
    override func tearDown() { UIStrings.override = nil }

    private func inEnglish(_ body: () throws -> Void) throws {
        UIStrings.override = try RulesStrings.table("en")
        defer { UIStrings.override = try? RulesStrings.table("it") }
        try body()
    }

    private func page(_ id: RulesPageID) -> RulesPage { RulesCatalog.page(id) }

    // MARK: - The shape of the section

    func testTheTilesAreTheHandsAndThenTheSevenGamesInTheOrderAsked() {
        XCTAssertEqual(RulesCatalog.pages.map(\.id),
                       [.hands, .texas, .omaha, .draw, .stud, .blackjack, .roulette, .machiavelli])
        XCTAssertEqual(RulesPageID.allCases, RulesCatalog.pages.map(\.id), "the tiles are drawn from the cases")
    }

    func testEveryPageHasItsTitleAndTitledSectionsInBothLanguages() throws {
        func check(_ language: String) {
            for page in RulesCatalog.pages {
                let title = RulesText.title(of: page.id), blurb = RulesText.blurb(of: page.id)
                XCTAssertFalse(title.isEmpty || title.hasPrefix("rules."), "\(language) \(page.id): no title")
                XCTAssertFalse(blurb.isEmpty || blurb.hasPrefix("rules."), "\(language) \(page.id): no blurb")
                XCTAssertGreaterThanOrEqual(page.sections.count, 4, "\(page.id): a page says the aim, how a hand goes, and its own rules")
                XCTAssertEqual(Set(page.sections.map(\.key)).count, page.sections.count, "\(page.id): two sections share a key")
                for section in page.sections {
                    let heading = RulesText.visible(section.titleKey)
                    XCTAssertFalse(heading.isEmpty || heading.hasPrefix("rules."), "\(language) \(section.key): no heading")
                    XCTAssertFalse(section.items.isEmpty, "\(section.key): a heading with nothing under it")
                }
                // An item's key is its identifier on screen: two alike could not be told apart.
                XCTAssertEqual(Set(page.items.map(\.id)).count, page.items.count, "\(page.id): two items share a key")
            }
        }
        check("it")
        try inEnglish { check("en") }
    }

    /// The first section of every game says what the game is for.
    func testEveryGamePageOpensOnItsAimAndTellsAHandAndItsOwnRules() {
        for page in RulesCatalog.pages where page.id != .hands {
            let name = page.id.rawValue
            XCTAssertEqual(page.sections.first?.key, "rules.\(name).goal", "\(name): the aim comes first")
            XCTAssertTrue(page.sections.contains { $0.key == "rules.\(name).special" },
                          "\(name): what the app's own tables add is said")
        }
        for id in [RulesPageID.texas, .omaha, .draw, .blackjack, .roulette] {
            XCTAssertTrue(page(id).sections.contains { $0.key == "rules.\(id.rawValue).flow" }, "\(id): how a hand goes")
        }
        // The four poker games share the rule on standing up early, word for word (D-099).
        for id in [RulesPageID.texas, .omaha, .draw, .stud] {
            XCTAssertEqual(page(id).sections.last?.key, "rules.poker.leave", "\(id)")
        }
    }

    /// What the brief asks each page to cover, by the section that covers it.
    func testEachPageCoversTheRulesItWasAskedToCover() {
        let asked: [RulesPageID: [String]] = [
            .hands: ["ranking", "cards", "kicker", "split"],
            .draw: ["flow", "open", "dq", "prog", "limit"],            // ante, opening, nobody opens, the disqualified open
            .omaha: ["two", "pot"],                                    // two and three; Pot Limit
            .stud: ["ante", "streets", "pot", "up"],                   // ante and bring-in, streets, Pot Limit, up cards
            .blackjack: ["values", "natural", "moves", "dealer"],
            .roulette: ["bets", "zero"],
            .machiavelli: ["melds", "turn", "end", "out", "points"],   // combinations, adding on, rearranging, going out, points
        ]
        for (id, sections) in asked {
            for name in sections {
                XCTAssertTrue(page(id).sections.contains { $0.key == "rules.\(id.rawValue).\(name)" }, "\(id) lacks «\(name)»")
            }
        }
    }

    // MARK: - What every item shows and says

    func testEveryItemRendersWholeInBothLanguages() throws {
        func check(_ language: String) {
            for page in RulesCatalog.pages {
                for item in page.items {
                    let rendering = RulesText.rendering(of: item)
                    for text in [rendering.body, rendering.spoken, rendering.title ?? "x", rendering.said ?? "x"] {
                        XCTAssertFalse(text.isEmpty, "\(language) \(item.id): an empty text")
                        XCTAssertFalse(text.contains("rules."), "\(language) \(item.id): a key shows through: \(text)")
                        XCTAssertFalse(text.contains("%") || text.contains("(null)"), "\(language) \(item.id): a placeholder shows through: \(text)")
                    }
                    for row in rendering.rows {
                        XCTAssertFalse(row.label.isEmpty || row.label.hasPrefix("rules."), "\(language) \(item.id): an unnamed row")
                        XCTAssertGreaterThanOrEqual(row.cards.count, 3)
                    }
                    if rendering.isFramed {
                        // The cards are drawn for the eye; for the ear they are IN the label.
                        XCTAssertNotNil(rendering.said, "\(language) \(item.id): an example without the game's words")
                        for row in rendering.rows {
                            XCTAssertTrue(rendering.spoken.contains(CardText.spoken(row.cards)),
                                          "\(language) \(item.id): VoiceOver is not told the cards of «\(row.label)»")
                        }
                    }
                }
            }
        }
        check("it")
        try inEnglish { check("en") }
    }

    /// "Voci brevi che si capiscono anche da sole": a statement is a sentence or two, and an
    /// example is its sentence, its cards and one line. Measured on the Italian the player
    /// hears; the ceilings are a little above the longest there is today, so that a paragraph
    /// pasted into one item fails here.
    func testAnItemIsShortEnoughToBeHeardInOneGo() {
        for page in RulesCatalog.pages {
            for item in page.items {
                let rendering = RulesText.rendering(of: item)
                let ceiling = rendering.rows.count >= 2 ? 420 : (rendering.isFramed ? 300 : 200)
                XCTAssertLessThanOrEqual(rendering.spoken.count, ceiling, "\(item.id) is long to listen to: \(rendering.spoken)")
            }
        }
    }

    // MARK: - The poker hands

    /// "La pagina delle combinazioni deve contenerle tutte": the ten categories of the
    /// engine, from the top, each with a hand that the engine itself calls by that name and
    /// the words the tables say at showdown (D-136, D-138).
    func testTheRankingHasEveryCategoryFromTheTopWithAHandThatMakesIt() {
        let ranking = page(.hands).items.compactMap { item -> (Int, [Card])? in
            if case let .ranking(position, cards) = item { return (position, cards) }
            return nil
        }
        XCTAssertEqual(ranking.map(\.0), Array(1...10))
        XCTAssertEqual(ranking.map { HandEvaluator.evaluate($0.1).category }, HandCategory.allCases.reversed(),
                       "every category, the highest first")
        let expected = ["scala reale", "scala colore al nove", "poker di re", "full di donne sui sette", "colore all'asso",
                        "scala al dieci", "tris di otto, kicker re", "doppia coppia, fanti e quattro, kicker asso",
                        "coppia di assi, kicker re", "carta alta asso"]
        for ((position, cards), words) in zip(ranking, expected) {
            let rank = HandEvaluator.evaluate(cards)
            let rendering = RulesText.rendering(of: .ranking(position: position, cards: cards))
            // The words are the showdown's own function's, and they are the ones pinned here.
            XCTAssertEqual(SpeechMap.handDescription(category: rank.category, bestFive: rank.cards), words)
            XCTAssertEqual(rendering.said, "Il gioco dice: «\(words)»")
            XCTAssertTrue(rendering.spoken.hasSuffix("Il gioco dice: \(words)."), rendering.spoken)
            XCTAssertTrue(rendering.spoken.hasPrefix("\(position). "), "the place in the ranking is said first")
        }
        // The item the brief gives as its example, whole, as VoiceOver gets it.
        XCTAssertEqual(RulesText.rendering(of: .ranking(position: 1, cards: ranking[0].1)).spoken,
                       "1. Scala reale. Dieci, fante, donna, re e asso dello stesso seme. "
                       + "Esempio: asso di picche, re di picche, donna di picche, fante di picche, dieci di picche. "
                       + "Il gioco dice: scala reale.")
    }

    func testTheRankingReadsInEnglishToo() throws {
        try inEnglish {
            guard case let .ranking(_, cards)? = page(.hands).items.first(where: { if case .ranking = $0 { return true } else { return false } })
            else { return XCTFail("no ranking") }
            let rendering = RulesText.rendering(of: .ranking(position: 1, cards: cards))
            XCTAssertEqual(rendering.title, "1. Royal flush")
            XCTAssertEqual(rendering.said, "The game says: “royal flush”")
        }
    }

    /// The kicker example is won on the kicker it says, and the line is the table's own:
    /// «kicker re e nove», the king level and the nine deciding (D-138).
    func testTheKickerExampleIsWonOnTheKickerTheGameNames() throws {
        guard case let .kickers(key, winner, loser)? = page(.hands).items.first(where: { if case .kickers = $0 { return true } else { return false } })
        else { return XCTFail("no kicker example") }
        let won = HandEvaluator.evaluate(winner), lost = HandEvaluator.evaluate(loser)
        XCTAssertTrue(won > lost)
        XCTAssertEqual(won.category, .pair)
        XCTAssertEqual(SpeechMap.describedRanks(category: won.category, bestFive: won.cards),
                       SpeechMap.describedRanks(category: lost.category, bestFive: lost.cards),
                       "the two hands sound the same: that is when the game names more kickers")
        var shown = ShownHands()
        shown.show(seat: 1, category: won.category, bestFive: won.cards)
        shown.show(seat: 2, category: lost.category, bestFive: lost.cards)
        XCTAssertEqual(shown.decider(for: 1), .nine, "the page says the nine decides")
        let rendering = RulesText.rendering(of: .kickers(key: key, winner: winner, loser: loser))
        XCTAssertEqual(rendering.said, "Il gioco dice: «ha vinto Il Novizio con coppia di assi, kicker re e nove»")
        XCTAssertTrue(rendering.body.contains("Decide il nove"))
    }

    func testTheSplitExampleIsATieAndSaysTheTablesLine() throws {
        guard case let .tie(key, first, second)? = page(.hands).items.first(where: { if case .tie = $0 { return true } else { return false } })
        else { return XCTFail("no split example") }
        XCTAssertTrue(HandEvaluator.evaluate(first) == HandEvaluator.evaluate(second), "equal card for card")
        XCTAssertTrue(zip(first, second).allSatisfy { $0.suit != $1.suit }, "of different suits: suits do not decide")
        XCTAssertEqual(RulesText.rendering(of: .tie(key: key, first: first, second: second)).said,
                       "Il gioco dice: «pareggio tra Il Novizio, Il Sasso, entrambi scala al dieci»")
    }

    /// Four hearts on the board and one in hand: a flush anywhere else, and at Omaha the
    /// ace-high the engine finds with exactly two from the hand and three from the board.
    func testTheOmahaExampleIsAFlushOnlyWithoutItsRule() throws {
        guard case let .omaha(key, hole, board)? = page(.omaha).items.first(where: { if case .omaha = $0 { return true } else { return false } })
        else { return XCTFail("no Omaha example") }
        XCTAssertEqual(HandEvaluator.evaluate(hole + board).category, .flush)
        XCTAssertEqual(HandEvaluator.evaluateOmaha(hole: hole, board: board).category, .highCard)
        XCTAssertEqual(hole.filter { $0.suit == .hearts }.count, 1)
        XCTAssertEqual(board.filter { $0.suit == .hearts }.count, 4)
        XCTAssertEqual(RulesText.rendering(of: .omaha(key: key, hole: hole, board: board)).said, "Il gioco dice: «carta alta asso»")
    }

    func testTheMachiavelliExamplesAreCombinationsTheEngineAccepts() {
        let melds = page(.machiavelli).items.compactMap { item -> (String, [Card])? in
            if case let .meld(key, cards) = item { return (key, cards) }
            return nil
        }
        XCTAssertEqual(melds.compactMap { Meld($0.1)?.form }, [.group, .run, .run])
        XCTAssertEqual(melds.map { RulesText.rendering(of: .meld(key: $0.0, cards: $0.1)).said },
                       ["Il gioco dice: «tris di sette»", "Il gioco dice: «scala di cuori dal cinque all'otto»",
                        "Il gioco dice: «scala di picche dalla donna all'asso»"])
        XCTAssertEqual(Meld(melds[2].1)?.cards.last?.rank, .ace, "the ace closes the run after the king")
    }

    // MARK: - Where a game is played

    func testEveryGameSaysWhereItIsPlayedFromTheCasinosOwnData() {
        XCTAssertNil(RulesText.hosts(of: .hands), "the hands are no game")
        let expected: [RulesPageID: [String]] = [
            .texas: ["riverwood", "skypool"], .draw: ["riverwood"], .omaha: ["skypool"], .stud: ["clocktower"],
            .blackjack: ["riverwood", "skypool"], .roulette: ["riverwood", "skypool"], .machiavelli: ["clocktower"],
        ]
        for (id, casinos) in expected {
            XCTAssertEqual(id.hosts.map(\.id), casinos, "\(id)")
            XCTAssertNotNil(RulesText.hosts(of: id))
        }
        // The eye gets the name on the sign, the ear the spelling that was listened to (D-060).
        XCTAssertEqual(RulesText.hosts(of: .omaha)?.visible, "Dove si gioca: Skypool Casinò.")
        XCTAssertEqual(RulesText.hosts(of: .omaha)?.spoken, "Dove si gioca: Skai pul Casinò.")
    }

    // MARK: - The source, as a cheap barrier

    /// What the bench proves on a simulator, kept from being forgotten on the Mac: the Rules
    /// screens post nothing to VoiceOver themselves (D-032 — the scan of `UI/*.swift` does not
    /// go down into this folder), fix no size and cut no text (D-129), and every text they
    /// draw declares its colour (D-123). It says the lines are written, not that they work.
    func testTheRulesSourcesPostNothingFixNoSizeAndColourEveryText() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("UI/Rules")
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
        XCTAssertGreaterThanOrEqual(files.count, 5, "could not find the Rules sources at \(folder.path)")
        for file in files {
            let name = file.lastPathComponent
            let source = try String(contentsOf: file, encoding: .utf8)
            XCTAssertFalse(source.contains("UIAccessibility.post"), "\(name) posts to VoiceOver directly (D-032)")
            XCTAssertFalse(source.contains(".lineLimit("), "\(name) cuts a text short")
            XCTAssertNil(source.range(of: #"\.frame\((width|height):"#, options: .regularExpression), "\(name) fixes a size")
            XCTAssertFalse(source.contains(".disabled("), "\(name): nothing on a rules page is ever switched off")
            let lines = source.components(separatedBy: "\n")
            for (number, line) in lines.enumerated() {
                let drawn = line.trimmingCharacters(in: .whitespaces)
                guard drawn.hasPrefix("Text(verbatim:") || drawn.hasPrefix("Label(") else { continue }
                XCTAssertTrue(lines[number...].prefix(5).contains { $0.contains(".foregroundStyle(") },
                              "\(name):\(number + 1) draws a text without declaring its colour (D-123)")
            }
        }
        let views = try String(contentsOf: folder.appendingPathComponent("RulesViews.swift"), encoding: .utf8)
        XCTAssertTrue(views.contains(".voiceOverFocusLanding()") && views.contains(".voiceOverFocusLanding(when:"),
                      "the page lands on its title; the tiles on their title or on the tile of the page just closed (D-057)")
    }

    // MARK: - Tiles

    func testATileIsOneElementWithItsTitleAndItsBlurb() {
        XCTAssertEqual(RulesText.tileLabel(of: .hands),
                       "Le combinazioni del poker. La classifica delle mani, i kicker, il piatto diviso. Vale per i quattro giochi di poker.")
        XCTAssertEqual(RulesText.title(of: .texas), "Texas Hold'em")
    }

    /// The tiles stand in as many columns as the screen and the text allow: one on an iPhone,
    /// side by side on an iPad, and fewer as the text grows (`RulesIndexView.narrowestTile`).
    func testTheTilesWrapByScreenAndByTextSize() {
        func columns(width: CGFloat, textScale: CGFloat = 1) -> Int {
            WrappingRow.lines(count: RulesPageID.allCases.count, minItemWidth: 300 * textScale, spacing: 12,
                              width: width - 36).first ?? 0
        }
        XCTAssertEqual(columns(width: 393), 1, "iPhone")
        XCTAssertEqual(columns(width: 820), 2, "iPad upright")
        XCTAssertEqual(columns(width: 1180), 3, "iPad on its side")
        XCTAssertEqual(columns(width: 820, textScale: 2.6), 1, "iPad, the largest text: one column again")
    }
}
