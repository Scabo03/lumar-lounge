import XCTest
@testable import UI

/// The shipped localization tables, read from disk the way `PhoneticsTests` reads them:
/// under `swift test` there is no bundle, and a test of what a page SAYS must run on the
/// real words (D-093).
enum RulesStrings {
    static func table(_ language: String) throws -> [String: String] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appendingPathComponent("Resources/\(language).lproj/Localizable.strings")
        return try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String], "could not load \(url.path)")
    }

    /// The strings of the Rules section only.
    static func rules(_ language: String) throws -> [String: String] {
        try table(language).filter { $0.key.hasPrefix("rules.") }
    }

    /// The keys the screens look up by name, outside the pages' own data.
    static let interfaceKeys: Set<String> = [
        "rules.home.header", "rules.home.tile.title", "rules.home.tile.blurb", "rules.home.tile.a11y",
        "rules.home.tile.hint", "rules.index.title", "rules.index.tagline", "rules.tile.a11y", "rules.tile.hint",
        "rules.page.hosts", "rules.page.back",
        "rules.example.said", "rules.example.said.a11y", "rules.example.row.a11y", "rules.example.row.cards",
        "rules.example.row.winner", "rules.example.row.loser", "rules.example.row.first", "rules.example.row.second",
        "rules.example.row.hole", "rules.example.row.board",
        "rules.hands.entry.title", "rules.hands.entry.title.a11y",
    ]

    /// Every key the pages are made of: titles, blurbs, section headings, items.
    static var pageKeys: Set<String> {
        var keys: Set<String> = []
        for page in RulesCatalog.pages {
            keys.formUnion([page.titleKey, page.blurbKey])
            for section in page.sections {
                keys.insert(section.titleKey)
                keys.formUnion(section.items.map(\.id))
            }
        }
        return keys
    }
}

/// The words of the Rules section (D-152): both languages, the two writings of a text, and
/// the rule that a rules page describes and never advises.
final class RulesStringsTests: XCTestCase {

    // MARK: - Both languages

    func testTheTwoTablesHaveTheSameRulesKeys() throws {
        let italian = Set(try RulesStrings.rules("it").keys), english = Set(try RulesStrings.rules("en").keys)
        XCTAssertGreaterThan(italian.count, 250, "the scan must have the pages' strings to scan")
        XCTAssertEqual(italian.subtracting(english), [], "in it.lproj only")
        XCTAssertEqual(english.subtracting(italian), [], "in en.lproj only")
    }

    func testEveryKeyThePagesUseExistsAndNoRulesKeyIsLeftOver() throws {
        let used = RulesStrings.interfaceKeys.union(RulesStrings.pageKeys)
        for language in ["it", "en"] {
            let table = try RulesStrings.rules(language)
            for key in used.sorted() {
                XCTAssertFalse((table[key] ?? "").isEmpty, "\(language): «\(key)» is used by a page and is not in the table")
            }
            // A string nobody reads would go on being translated and checked for nothing.
            let allowed = used.union(used.map { $0 + ".a11y" })
            XCTAssertEqual(Set(table.keys).subtracting(allowed), [], "\(language): rules strings no page uses")
        }
    }

    /// The section's name is spoken by the croupier at the end of every tutorial: «…le trovi
    /// quando vuoi nella sezione Regole della schermata iniziale». It cannot be called
    /// anything else.
    func testTheSectionIsCalledRegole() throws {
        XCTAssertEqual(try RulesStrings.table("it")["rules.home.header"], "Regole")
        XCTAssertEqual(try RulesStrings.table("it")["rules.index.title"], "Regole")
        XCTAssertEqual(try RulesStrings.table("en")["rules.home.header"], "Rules")
        XCTAssertEqual(try RulesStrings.table("en")["rules.index.title"], "Rules")
    }

    // MARK: - Numbers

    /// A statement's numbers come from the engines (`RulesFacts`), so its string must ask for
    /// exactly as many as the page hands it — in both languages and in both writings. One
    /// too few and a number is silently dropped; one too many and the page prints garbage.
    func testEveryStatementAsksForExactlyTheNumbersItIsGiven() throws {
        for language in ["it", "en"] {
            let table = try RulesStrings.rules(language)
            for item in RulesCatalog.pages.flatMap(\.items) {
                let given: Int
                switch item {
                case let .text(_, numbers): given = numbers.count
                case .payout: given = 2          // how many numbers it covers, and what it pays
                case .ranking, .kickers, .tie, .omaha, .meld: given = 0
                }
                for key in [item.id, item.id + ".a11y"] {
                    guard let format = table[key] else { continue }
                    XCTAssertEqual(Self.numbersAskedFor(by: format), given,
                                   "\(language) «\(key)» asks for a different count of numbers than the page gives it: \(format)")
                }
            }
        }
    }

    /// No stray percent sign: a statement with no numbers is shown as it is written, and one
    /// with numbers goes through a format — the same text must be safe both ways.
    func testNoRulesStringCarriesALoosePercentSign() throws {
        for language in ["it", "en"] {
            for (key, value) in try RulesStrings.rules(language) {
                let without = value.replacingOccurrences(of: #"%(\d+\$)?[d@]"#, with: "", options: .regularExpression)
                XCTAssertFalse(without.contains("%"), "\(language) «\(key)» has a percent sign that is not a placeholder: \(value)")
            }
        }
    }

    /// How many `%d` a format takes: the highest position it names, or how many it has.
    static func numbersAskedFor(by format: String) -> Int {
        let ns = format as NSString
        let all = NSRange(location: 0, length: ns.length)
        let positional = try! NSRegularExpression(pattern: #"%(\d+)\$d"#)
            .matches(in: format, range: all).compactMap { Int(ns.substring(with: $0.range(at: 1))) }
        let plain = try! NSRegularExpression(pattern: "%d").numberOfMatches(in: format, range: all)
        return max(positional.max() ?? 0, plain)
    }

    // MARK: - The two writings of a text (D-054, D-060)

    /// The spellings the game ALREADY gives these terms for the Italian voice — in the
    /// tables' own strings and in the tutorials' — and nothing else. "Raise", "Stand",
    /// "Double", "Split", "blackjack", "flop", "river", "kicker" are said as written, so
    /// they are not here. The bring-in has no rendering the user has heard: the page SHOWS
    /// the English name and SAYS only the Italian one, "obbligata".
    static let spellings: [(pattern: String, spoken: String)] = [
        (#"\bsmall blind\b"#, "smòl blaind"), (#"\bbig blind\b"#, "big blaind"),
        (#"\bshowdown\b"#, "sciodaun"), (#"\b[Bb]utton\b"#, "bàtton"), (#"\bturn\b"#, "tern"),
        (#"\bCheck\b"#, "cek"), (#"\bCall\b"#, "col"), (#"\bFold\b"#, "fohld"), (#"\b[Aa]ll-in\b"#, "ol-in"),
        (#"\bHit\b"#, "carta"), (#"\bSurrender\b"#, "resa"), (#" \(bring-in\)"#, ""),
    ]

    static func inTheGamesSpellings(_ text: String) -> String {
        spellings.reduce(text) { $0.replacingOccurrences(of: $1.pattern, with: $1.spoken, options: .regularExpression) }
    }

    /// The two strings that are a FORMAT of their own for the ear, not a respelling.
    private static let spokenFormats: Set<String> = ["rules.example.said.a11y", "rules.hands.entry.title.a11y"]

    /// In Italian, `<key>.a11y` is the visible text with those terms respelled, and NOTHING
    /// else: the two writings of a rule cannot come to say two different rules. And it is
    /// there exactly when it is needed — a term left to the Italian voice as written is the
    /// defect of D-054, and a sibling that respells nothing is a second text to keep in step.
    func testTheItalianSpokenTextIsTheVisibleTextInTheGamesSpellings() throws {
        let table = try RulesStrings.rules("it")
        var respelled = 0
        for (key, visible) in table where !key.hasSuffix(".a11y") {
            let expected = Self.inTheGamesSpellings(visible)
            let sibling = table[key + ".a11y"]
            if Self.spokenFormats.contains(key + ".a11y") { continue }
            if expected == visible {
                XCTAssertNil(sibling, "«\(key).a11y» respells nothing: the visible string is already what VoiceOver should say")
            } else {
                respelled += 1
                XCTAssertEqual(sibling, expected, "«\(key)» carries a term the Italian voice reads wrong: its .a11y must be the same text in the game's spellings")
            }
        }
        XCTAssertGreaterThan(respelled, 30, "the pages do name the game's terms: the check must have found them")
    }

    /// The English voice reads English: where the Italian table needs a sibling, the English
    /// one has the same key (the two tables hold the same keys) saying the visible text.
    func testTheEnglishSpokenTextIsTheVisibleText() throws {
        let table = try RulesStrings.rules("en")
        for (key, spoken) in table where key.hasSuffix(".a11y") && !Self.spokenFormats.contains(key) {
            guard let visible = table[String(key.dropLast(".a11y".count))] else { continue }   // a label of its own
            XCTAssertEqual(spoken, visible, "en «\(key)» must repeat its visible string")
        }
    }

    /// What `RulesText.spoken` hands VoiceOver is the sibling when there is one.
    func testSpokenTakesTheSiblingAndFallsBackToTheVisibleString() throws {
        UIStrings.override = try RulesStrings.table("it")
        defer { UIStrings.override = nil }
        XCTAssertEqual(RulesText.visible("rules.texas.moves.4"), "Fold: si lascia la mano. Le fiches già messe restano nel piatto.")
        XCTAssertEqual(RulesText.spoken("rules.texas.moves.4"), "fohld: si lascia la mano. Le fiches già messe restano nel piatto.")
        XCTAssertEqual(RulesText.spoken("rules.texas.moves.3"), RulesText.visible("rules.texas.moves.3"),
                       "«Raise» is said as written (D-060): no sibling, the visible string is spoken")
    }

    // MARK: - Describe, never advise (D-072, D-091)

    /// A rules page says what the rules are. It never says which move is the good one —
    /// not even at blackjack, where the good move is published. Same vocabulary the
    /// games' own guardians scan for, on every string of the section, in both languages;
    /// and in Italian no second person either: the pages speak of «chi», never of «tu».
    func testNoRulesStringAdvisesAMove() throws {
        let advice = [
            "it": ["conviene", "dovresti", "consigli", "meglio ", "ottimale", "strategia", "suggeri", "prova a",
                   "faresti bene", "attento", "attenzione", "vale la pena", "vale la spesa", "evita", "ricorda",
                   "puoi ", " devi ", "ti serve"],
            "en": ["should", "you'd better", "better to", "recommend", "advice", "advis", "strategy", "optimal",
                   "worth it", "worth the risk", "worth paying", "try to", "be careful", "avoid", "make sure", "remember"],
        ]
        for (language, forbidden) in advice {
            let table = try RulesStrings.rules(language)
            XCTAssertGreaterThan(table.count, 250)
            for (key, value) in table {
                for phrase in forbidden {
                    XCTAssertFalse(value.lowercased().contains(phrase),
                                   "\(language) «\(key)» advises instead of describing — found “\(phrase)” in: \(value)")
                }
            }
        }
    }
}
