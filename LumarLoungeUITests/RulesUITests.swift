// RulesUITests.swift
// =====================================================================
// XCUITest for the Rules section (D-152): Home has it under the casinos, it opens the
// eight tiles in the order asked, every tile opens its own page with its own title and
// its headings, and the way back works from the top and from the bottom of a page.
//
// It also reads the RUNTIME labels of a few items (D-054, D-060): what VoiceOver is
// handed in the running app, which no unit test of the strings can see — the game's
// spelling where the Italian voice needs one, the engines' numbers, and an example's
// cards inside the item's own label.
//
// Structural: plain taps, VoiceOver off. Focus, reading order and the accessibility
// audit are the bench's (`RulesBenchTests`).

import XCTest

@MainActor
final class RulesUITests: XCTestCase {

    /// The tiles in the order asked, with the title each page must open on.
    private static let pages: [(id: String, title: String)] = [
        ("hands", "Le combinazioni del poker"), ("texas", "Texas Hold'em"), ("omaha", "Omaha"),
        ("draw", "Five-Card Draw"), ("stud", "Seven-Card Stud"), ("blackjack", "Blackjack"),
        ("roulette", "Roulette"), ("machiavelli", "Machiavelli"),
    ]

    override func setUp() async throws {
        continueAfterFailure = false
        UITestEnvironment.ensureVoiceOverOff()
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-resetWallet"]
        app.launchArguments += UITestEnvironment.launch
        app.launch()
        XCTAssertTrue(app.staticTexts["home.title"].waitForExistence(timeout: 15), "did not open on Home")
        return app
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Home → the tiles.
    private func openRules(_ app: XCUIApplication) {
        app.buttons["home.rules"].tap()
        XCTAssertTrue(app.staticTexts["rules.title"].waitForExistence(timeout: 10), "the Rules tiles did not open")
    }

    /// The tiles → one page.
    private func open(_ page: String, _ app: XCUIApplication) -> XCUIElement {
        app.buttons["rules.tile.\(page)"].tap()
        let heading = app.staticTexts["rules.page.\(page).title"]
        XCTAssertTrue(heading.waitForExistence(timeout: 10), "the \(page) page did not open")
        return heading
    }

    func testHomeHasTheRulesSectionUnderTheCasinos() {
        let app = launch()
        let header = app.staticTexts["home.rules.header"], tile = app.buttons["home.rules"]
        XCTAssertTrue(header.exists, "Home has no Rules heading")
        XCTAssertEqual(header.label, "Regole", "the tutorials' croupier calls the section by this name")
        XCTAssertTrue(tile.exists, "Home has no Rules tile")
        XCTAssertTrue(tile.label.hasPrefix("Le regole dei giochi."), "the tile reads «\(tile.label)»")
        // Under the casinos, heading first.
        for casino in ["riverwood", "skypool", "clocktower"] {
            XCTAssertLessThan(app.buttons["home.casino.\(casino)"].frame.maxY, header.frame.minY + 1, "\(casino) is not above the Rules")
        }
        XCTAssertLessThan(header.frame.maxY, tile.frame.minY + 1)
        // Nothing of it in a casino: the lobby has no way into the Rules.
        app.buttons["home.casino.riverwood"].tap()
        XCTAssertTrue(app.buttons["riverwood.table.classic"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["home.rules"].exists)
        XCTAssertEqual(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'rules.'")).count, 0)
    }

    func testTheEightTilesAreInOrderAndEachOpensItsPage() {
        let app = launch()
        openRules(app)
        XCTAssertEqual(app.staticTexts["rules.title"].label, "Regole")

        let tiles = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'rules.tile.'")).allElementsBoundByIndex
        XCTAssertEqual(tiles.map(\.identifier), Self.pages.map { "rules.tile.\($0.id)" }, "the tiles, in the order asked")
        // …and in that order on the screen: down the page, and left to right on a wide one.
        let frames = tiles.map(\.frame)
        for (earlier, later) in zip(frames, frames.dropFirst()) {
            XCTAssertTrue(later.minY > earlier.minY + 1 || (abs(later.minY - earlier.minY) <= 1 && later.minX > earlier.minX),
                          "a tile is drawn before the one it follows")
        }

        for page in Self.pages {
            let tile = app.buttons["rules.tile.\(page.id)"]
            XCTAssertTrue(tile.label.hasPrefix(page.title + ". "), "the \(page.id) tile reads «\(tile.label)»")
            let heading = open(page.id, app)
            XCTAssertEqual(heading.label, page.title)
            // A page is its title and its headings: at least four, each with something to say.
            let headings = app.staticTexts.matching(NSPredicate(
                format: "identifier BEGINSWITH 'rules.' AND identifier ENDSWITH '.title' AND NOT identifier BEGINSWITH 'rules.page.'"))
            XCTAssertGreaterThanOrEqual(headings.count, 4, "\(page.id) has \(headings.count) headings")
            XCTAssertFalse(headings.allElementsBoundByIndex.contains { $0.label.isEmpty || $0.label.hasPrefix("rules.") })
            XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'rules.tile.'")).count, 0,
                           "the tiles are still there behind the page")
            app.buttons["chrome.back"].tap()
            XCTAssertTrue(app.staticTexts["rules.title"].waitForExistence(timeout: 10), "Back did not return to the tiles from \(page.id)")
        }

        app.buttons["chrome.back"].tap()
        XCTAssertTrue(app.staticTexts["home.title"].waitForExistence(timeout: 10), "Back did not return Home from the tiles")
    }

    func testThereIsAWayBackAtTheEndOfAPageToo() {
        let app = launch()
        openRules(app)
        _ = open("blackjack", app)
        let back = app.buttons["rules.page.back"]
        XCTAssertTrue(back.exists, "no way back at the end of the page")
        back.tap()                                      // XCUITest scrolls to it: it is the last thing on the page
        XCTAssertTrue(app.staticTexts["rules.title"].waitForExistence(timeout: 10), "the button at the end did not go back")
    }

    /// What VoiceOver is handed, read off the running app.
    func testTheRuntimeLabelsCarryTheGamesSpellingsTheEnginesNumbersAndTheCards() {
        let app = launch()
        openRules(app)

        // The poker hands: one element per step of the ranking, its cards in its label —
        // and no card on the page is an element of its own.
        _ = open("hands", app)
        XCTAssertEqual(element(app, "rules.hands.rank.9").label,
                       "1. Scala reale. Dieci, fante, donna, re e asso dello stesso seme. "
                       + "Esempio: asso di picche, re di picche, donna di picche, fante di picche, dieci di picche. "
                       + "Il gioco dice: scala reale.")
        XCTAssertTrue(element(app, "rules.hands.kicker.example").label.hasSuffix("Il gioco dice: ha vinto Il Novizio con coppia di assi, kicker re e nove."))
        // That no card is an element of its own cannot be asked here: the tree XCUITest sees
        // lists what is hidden from VoiceOver too. The bench walks the page and counts the stops.
        XCTAssertEqual(element(app, "rules.hands.intro.3").label,
                       "Ogni combinazione ha un esempio, con le parole che il gioco usa allo sciodaun.")
        app.buttons["chrome.back"].tap()
        XCTAssertTrue(app.staticTexts["rules.title"].waitForExistence(timeout: 10))

        // Texas: the terms in the spellings the game gives the Italian voice (D-054).
        _ = open("texas", app)
        XCTAssertEqual(element(app, "rules.texas.moves.4").label, "fohld: si lascia la mano. Le fiches già messe restano nel piatto.")
        XCTAssertTrue(element(app, "rules.texas.flow.1").label.contains("bàtton"))
        XCTAssertEqual(element(app, "rules.page.hosts").label, "Dove si gioca: Riverwood Casinò, Skai pul Casinò.")
        app.buttons["chrome.back"].tap()
        XCTAssertTrue(app.staticTexts["rules.title"].waitForExistence(timeout: 10))

        // Blackjack and Roulette: the numbers are the engines'.
        _ = open("blackjack", app)
        XCTAssertTrue(element(app, "rules.blackjack.natural.1").label.contains("Paga 3 a 2: una puntata di 20 fiches ne vince 30."))
        XCTAssertTrue(element(app, "rules.blackjack.moves.1").label.hasPrefix("carta:"), "Hit is «carta» for VoiceOver (D-095)")
        app.buttons["chrome.back"].tap()
        XCTAssertTrue(app.staticTexts["rules.title"].waitForExistence(timeout: 10))
        _ = open("roulette", app)
        XCTAssertTrue(element(app, "rules.roulette.bet.straight").label.hasSuffix("Paga 35 a 1."))
        XCTAssertTrue(element(app, "rules.roulette.bet.color").label.hasSuffix("Paga 1 a 1."))
    }
}
