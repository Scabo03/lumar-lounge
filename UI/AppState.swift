// AppState.swift
// =====================================================================
// The app-level navigation + wallet state (D-035/D-036, generalised in D-065): where
// the player is (Home → Casino → Table) and how many CHIPS they own. The chips
// themselves live in GameWorld (`PlayerAccount`); this observable mirrors them for
// SwiftUI and drives navigation. Injected into the view tree from the app root.
//
// Navigation is now casino-agnostic: a screen is Home, a specific `Casino`, or a
// specific `CasinoTable`. Sitting down deducts the table's buy-in; leaving returns to
// the casino the table belongs to (D-065). The old Riverwood-specific entry points
// are gone — the same code path serves every casino.

import Foundation
import GameWorld

@MainActor
public final class AppState: ObservableObject {

    /// The three explicit levels of the app (D-035/D-065). The table level carries the
    /// concrete `CasinoTable` so the root can build the right game screen (Texas, Draw
    /// or Omaha) with the right rules.
    public enum Screen: Equatable {
        case home
        case casino(Casino)
        case table(CasinoTable)
        /// The Rules section's tiles (D-152). `returningFrom` is the page the player has just
        /// closed, so that the cursor comes back to its tile; nil on arriving from Home.
        case rules(returningFrom: RulesPageID?)
        /// One page of the Rules section.
        case rulesPage(RulesPageID)
    }

    /// How the player came to the table on screen (D-150).
    public enum TableEntry: Equatable, Sendable {
        /// Sat down, buy-in paid: a table played for chips.
        case play
        /// A tutorial: the table's own fiches, no buy-in, nothing cashed out. With `offer` the
        /// croupier first asks whether the player wants the lesson at all.
        case tutorial(offer: Bool)
    }

    @Published public var screen: Screen = .home
    @Published public private(set) var chips: Int
    /// Meaningful while `screen` is a table.
    @Published public private(set) var tableEntry: TableEntry = .play

    private let account: PlayerAccount
    private let tutorials: TutorialProgress
    /// The casino a table was entered from, so leaving returns there (D-065).
    private var casinoContext: Casino?

    public init(account: PlayerAccount, tutorials: TutorialProgress = .shared) {
        self.account = account
        self.tutorials = tutorials
        self.chips = account.chips
    }

    // MARK: - Navigation

    public func goHome() { screen = .home }

    /// Enters a casino's lobby. Remembers it so leaving a table returns here.
    public func openCasino(_ casino: Casino) {
        casinoContext = casino
        screen = .casino(casino)
    }

    // MARK: - Rules (D-152)

    /// Opens the Rules section from Home.
    public func openRules() { screen = .rules(returningFrom: nil) }

    /// Opens one page of the Rules section.
    public func openRulesPage(_ page: RulesPageID) { screen = .rulesPage(page) }

    /// Closes the page on screen and goes back to the tiles, remembering which one it was.
    public func closeRulesPage() {
        guard case let .rulesPage(page) = screen else { return }
        screen = .rules(returningFrom: page)
    }

    /// Whether the player can sit at a table with the given buy-in.
    public func canAfford(_ buyIn: Int) -> Bool { account.canAfford(buyIn) }

    /// Sits at a table: deducts its buy-in (chips → table fiches) and navigates.
    /// Returns the starting fiches (the buy-in), or nil if the player can't afford it.
    /// In free-play mode the buy-in is ignored but the fiches are still granted (D-050).
    @discardableResult
    public func sitDown(_ table: CasinoTable) -> Int? {
        guard account.buyIn(table.buyIn) else { return nil }
        chips = account.chips
        tableEntry = .play
        screen = .table(table)
        return table.buyIn
    }

    // MARK: - Tutorials (D-150)

    /// The game a tutorial teaches, as the UI knows it.
    public static func tutorialGame(_ tutorial: CasinoTutorial) -> TutorialGame? {
        TutorialGame(rawValue: tutorial.game)
    }

    /// The tutorial the croupier still has to offer at this table: the game has one in this
    /// casino, and it has never been offered.
    public func tutorialToOffer(at table: CasinoTable) -> CasinoTutorial? {
        guard let casino = Casinos.casino(hosting: table.id), let tutorial = casino.tutorial(for: table),
              let game = Self.tutorialGame(tutorial), !tutorials.wasOffered(game, at: casino.id) else { return nil }
        return tutorial
    }

    /// The player picks a table in the lobby. The first time at a game that has a tutorial,
    /// the table opens on its THRESHOLD: the croupier offers the lesson, and the chips are not
    /// touched until the player has answered. Otherwise it is a sit-down like any other.
    public func enter(_ table: CasinoTable) {
        guard account.canAfford(table.buyIn) else { return }
        guard tutorialToOffer(at: table) != nil else { sitDown(table); return }
        tableEntry = .tutorial(offer: true)
        screen = .table(table)
    }

    /// Opens a tutorial from the lobby's list. No buy-in: the fiches are the table's.
    public func openTutorial(_ tutorial: CasinoTutorial) {
        guard let table = Casinos.casino(hosting: tutorial.tableID)?.tables.first(where: { $0.id == tutorial.tableID })
        else { return }
        tableEntry = .tutorial(offer: false)
        screen = .table(table)
    }

    /// The player turned the lesson down at the offer: the buy-in is paid NOW, and the same
    /// table starts again as a table played for chips.
    public func declineTutorial(at table: CasinoTable) {
        guard account.buyIn(table.buyIn) else { leaveTutorial(); return }
        chips = account.chips
        tableEntry = .play
    }

    /// Leaves a tutorial. The account is not touched: no buy-in was paid, nothing is cashed
    /// out, and the chips are what they were — whenever the player leaves (D-142).
    public func leaveTutorial() {
        tableEntry = .play
        screen = casinoContext.map(Screen.casino) ?? .home
    }

    public func tutorialIsDone(_ tutorial: CasinoTutorial, at casino: Casino) -> Bool {
        Self.tutorialGame(tutorial).map { tutorials.isDone($0, at: casino.id) } ?? false
    }

    /// Stands up: converts the remaining table fiches back to chips and returns to the
    /// casino the table belongs to. A bust cashes out 0.
    public func leaveTable(cashingOut remaining: Int) {
        // A tutorial's fiches never reach the account, whoever calls this (D-142).
        if case .tutorial = tableEntry { leaveTutorial(); return }
        account.cashOut(remaining)
        chips = account.chips
        screen = casinoContext.map(Screen.casino) ?? .home
    }
}
