// TutorialTableTests.swift
// =====================================================================
// The tutorial around its table (D-150): the player's chips, which a tutorial never touches;
// the offer of the first time; and the director's own work — the croupier's phrase going out
// on the table's spoken channel, the reason of a dimmed button, the subtitles.

import XCTest
@testable import UI
import GameWorld
import Audio

@MainActor
final class TutorialAccountTests: XCTestCase {

    private final class MemStore: ChipsStore {
        var value: Int?
        func loadChips() -> Int? { value }
        func saveChips(_ chips: Int) { value = chips }
    }

    private var store = MemStore()
    private var progress = TutorialProgress(store: UserDefaults(suiteName: "lumar.tests.tutorial")!)

    override func setUp() async throws {
        let domain = "lumar.tests.tutorial.\(UUID().uuidString)"
        progress = TutorialProgress(store: UserDefaults(suiteName: domain)!)
        store = MemStore()
        store.value = 3000
    }

    /// An account with real money in it: free play off, so a buy-in would show.
    private func app() -> AppState {
        let state = AppState(account: PlayerAccount(store: store, freePlay: false), tutorials: progress)
        state.openCasino(Casinos.riverwood)
        return state
    }

    private func table(_ id: String) -> CasinoTable { Casinos.riverwood.tables.first { $0.id == id }! }
    private func tutorial(_ game: String) -> CasinoTutorial { Casinos.riverwood.tutorials.first { $0.game == game }! }

    // MARK: - Fiches that are not the player's

    func testATutorialOpenedFromTheListNeverTouchesTheChips() {
        for game in ["texas", "draw", "blackjack"] {
            let state = app()
            state.openTutorial(tutorial(game))
            XCTAssertEqual(state.tableEntry, .tutorial(offer: false))
            XCTAssertEqual(state.screen, .table(table(tutorial(game).tableID)))
            XCTAssertEqual(state.chips, 3000, "\(game): no buy-in is paid for a tutorial")
            XCTAssertEqual(store.value, 3000)

            // Whatever the table reports on the way out — a tutorial ends with more fiches than
            // it began with — none of it reaches the account.
            state.leaveTable(cashingOut: 1180)
            XCTAssertEqual(state.chips, 3000, "\(game): nothing is cashed out of a tutorial")
            XCTAssertEqual(store.value, 3000)
            XCTAssertEqual(state.screen, .casino(Casinos.riverwood))
            XCTAssertEqual(state.tableEntry, .play)
        }
    }

    func testLeavingATutorialHalfWayLeavesTheChipsAsTheyWere() {
        let state = app()
        state.openTutorial(tutorial("blackjack"))
        state.leaveTutorial()
        XCTAssertEqual(state.chips, 3000)
        XCTAssertEqual(store.value, 3000)
    }

    func testATutorialCanBeOpenedWithNoChipsAtAll() {
        store.value = 0
        let state = app()
        state.openTutorial(tutorial("draw"))
        XCTAssertEqual(state.screen, .table(table("riverwood.table.draw")), "a tutorial costs nothing")
        state.leaveTutorial()
        XCTAssertEqual(store.value, 0)
    }

    // MARK: - The offer of the first time

    func testTheFirstTimeAtAGameTheTableOpensOnTheOfferBeforeTheBuyIn() {
        let state = app()
        state.enter(table("riverwood.table.classic"))
        XCTAssertEqual(state.tableEntry, .tutorial(offer: true))
        XCTAssertEqual(state.chips, 3000, "the offer comes before the buy-in")
        XCTAssertEqual(store.value, 3000)
    }

    func testTurningTheOfferDownPaysTheBuyInAndStartsTheRealTable() {
        let state = app()
        let classic = table("riverwood.table.classic")
        state.enter(classic)
        state.declineTutorial(at: classic)
        XCTAssertEqual(state.tableEntry, .play)
        XCTAssertEqual(state.screen, .table(classic), "the same table, now played for chips")
        XCTAssertEqual(state.chips, 2000)
        state.leaveTable(cashingOut: 1300)
        XCTAssertEqual(state.chips, 3300, "and it cashes out like any table")
    }

    func testAcceptingTheOfferNeverTouchesTheChips() {
        let state = app()
        state.enter(table("riverwood.table.blackjack"))
        // The player says yes: the tutorial goes on at the same table, and then they leave.
        state.leaveTable(cashingOut: 1240)
        XCTAssertEqual(state.chips, 3000)
    }

    func testOnceOfferedTheTableIsASitDownLikeAnyOther() {
        progress.markOffered(.texas, at: "riverwood")
        let state = app()
        state.enter(table("riverwood.table.classic"))
        XCTAssertEqual(state.tableEntry, .play)
        XCTAssertEqual(state.chips, 2000)
    }

    func testTheTwoTexasTablesOfferTheSameTutorial() {
        let state = app()
        XCTAssertEqual(state.tutorialToOffer(at: table("riverwood.table.classic"))?.id, "riverwood.tutorial.texas")
        XCTAssertEqual(state.tutorialToOffer(at: table("riverwood.table.fast"))?.id, "riverwood.tutorial.texas")
        progress.markOffered(.texas, at: "riverwood")
        XCTAssertNil(state.tutorialToOffer(at: table("riverwood.table.fast")), "once for the game, not once per table")
        XCTAssertNotNil(state.tutorialToOffer(at: table("riverwood.table.draw")), "each game has its own offer")
    }

    func testATableThePlayerCannotAffordOffersNothing() {
        store.value = 500
        let state = app()
        state.enter(table("riverwood.table.classic"))
        XCTAssertEqual(state.screen, .casino(Casinos.riverwood), "the row is locked, offer or no offer")
    }

    func testTheTrialCommandBringsTheOfferBack() {
        progress.markOffered(.draw, at: "riverwood")
        progress.forgetOffers(at: ["riverwood"])
        XCTAssertFalse(progress.wasOffered(.draw, at: "riverwood"))
    }

    // MARK: - Which games have one

    func testTheRiverwoodHasThreeTutorialsAndTheRouletteNone() {
        XCTAssertEqual(Casinos.riverwood.tutorials.map(\.id),
                       ["riverwood.tutorial.texas", "riverwood.tutorial.draw", "riverwood.tutorial.blackjack"])
        let state = app()
        XCTAssertNil(state.tutorialToOffer(at: table("riverwood.table.roulette")), "the Roulette has no tutorial for now (D-149)")
        XCTAssertNil(Casinos.riverwood.tutorial(for: table("riverwood.table.roulette")))
    }

    func testTheSkypoolHasTheTutorialOfItsSpecialityAndOfNothingElse() {
        XCTAssertEqual(Casinos.skypool.tutorials.map(\.id), ["skypool.tutorial.omaha"])
        XCTAssertEqual(Casinos.skypool.tutorials.first?.tableID, "skypool.table.marble")
        // The Skypool hosts Texas, Blackjack and Roulette too: those have their tutorial at the
        // Riverwood and only there (D-139), so here the croupier offers nothing at their tables.
        let state = AppState(account: PlayerAccount(store: store, freePlay: true), tutorials: progress)
        state.openCasino(Casinos.skypool)
        for table in Casinos.skypool.tables {
            XCTAssertEqual(state.tutorialToOffer(at: table)?.id, table.id == "skypool.table.marble" ? "skypool.tutorial.omaha" : nil,
                           "\(table.id)")
        }
    }

    func testTheOmahaTutorialNeverTouchesTheChips() {
        store.value = 500        // not even the Marble's buy-in: a tutorial costs nothing
        let state = AppState(account: PlayerAccount(store: store, freePlay: false), tutorials: progress)
        state.openCasino(Casinos.skypool)
        let tutorial = Casinos.skypool.tutorials[0]
        state.openTutorial(tutorial)
        XCTAssertEqual(state.tableEntry, .tutorial(offer: false))
        XCTAssertEqual(state.screen, .table(Casinos.skypool.tables.first { $0.id == "skypool.table.marble" }!))
        state.leaveTable(cashingOut: 2240)
        XCTAssertEqual(state.chips, 500)
        XCTAssertEqual(store.value, 500)
        XCTAssertEqual(state.screen, .casino(Casinos.skypool))
    }

    func testTheOfferAtTheMarbleIsItsOwnAndNotTheRiverwoods() {
        progress.markOffered(.texas, at: "riverwood")
        store.value = 20_000
        let state = AppState(account: PlayerAccount(store: store, freePlay: false), tutorials: progress)
        state.openCasino(Casinos.skypool)
        let marble = Casinos.skypool.tables.first { $0.id == "skypool.table.marble" }!
        state.enter(marble)
        XCTAssertEqual(state.tableEntry, .tutorial(offer: true), "the first time at the Omaha of the Skypool")
        XCTAssertEqual(state.chips, 20_000, "the offer comes before the buy-in")
    }

    func testTheClockTowerHasTheTutorialsOfItsTwoGames() {
        XCTAssertEqual(Casinos.clockTower.tutorials.map(\.id),
                       ["clocktower.tutorial.stud", "clocktower.tutorial.machiavelli"])
        let state = AppState(account: PlayerAccount(store: store, freePlay: false), tutorials: progress)
        state.openCasino(Casinos.clockTower)
        let stud = Casinos.clockTower.tables.first { $0.id == "clocktower.table.stud" }!
        XCTAssertEqual(state.tutorialToOffer(at: stud)?.id, "clocktower.tutorial.stud")
        state.enter(stud)
        XCTAssertEqual(state.tableEntry, .tutorial(offer: true))
        state.leaveTable(cashingOut: 3170)
        XCTAssertEqual(state.chips, 3000, "a tutorial's fiches never reach the account")
    }

    func testTheMachiavelliIsOfferedBeforeItsBuyInAndCostsNothing() {
        store.value = 3000
        let state = AppState(account: PlayerAccount(store: store, freePlay: false), tutorials: progress)
        state.openCasino(Casinos.clockTower)
        let machiavelli = Casinos.clockTower.tables.first { $0.id == "clocktower.table.machiavelli" }!
        XCTAssertEqual(state.tutorialToOffer(at: machiavelli)?.id, "clocktower.tutorial.machiavelli")
        // The offer of one game says nothing about the other's: the Stud's is still to make.
        progress.markOffered(.machiavelli, at: "clocktower")
        XCTAssertNil(state.tutorialToOffer(at: machiavelli))
        XCTAssertNotNil(state.tutorialToOffer(at: Casinos.clockTower.tables.first { $0.id == "clocktower.table.stud" }!))
        // From the list it is always there, and the account is not touched: at the real table
        // the buy-in is staked; in the lesson there is no stake at all.
        state.openTutorial(Casinos.clockTower.tutorials[1])
        XCTAssertEqual(state.tableEntry, .tutorial(offer: false))
        XCTAssertEqual(state.screen, .table(machiavelli))
        state.leaveTable(cashingOut: 0)
        XCTAssertEqual(state.chips, 3000)
        XCTAssertEqual(store.value, 3000)
    }

    func testEveryTutorialIsPlayedAtATableOfItsCasinoAndOfItsGame() {
        for casino in Casinos.all {
            for tutorial in casino.tutorials {
                let table = casino.tables.first { $0.id == tutorial.tableID }
                XCTAssertEqual(table?.game.tutorialKey, tutorial.game, "\(tutorial.id)")
                XCTAssertNotNil(AppState.tutorialGame(tutorial), "\(tutorial.id) names a game with no script")
            }
        }
    }

    func testThePhraseGivesWayToTheCursorWithNoSwitchToTurnItOff() throws {
        // The first of the eight choices is decided (D-161): the phrase gives way and starts
        // again. The trial switch is gone from the Settings, and so are its strings.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for language in ["it", "en"] {
            let strings = try String(contentsOf: root.appendingPathComponent("Resources/\(language).lproj/Localizable.strings"), encoding: .utf8)
            XCTAssertFalse(strings.contains("settings.tutorial.yields"), "\(language): the switch's strings are still there")
        }
        let settings = try String(contentsOf: root.appendingPathComponent("UI/GameChrome.swift"), encoding: .utf8)
        XCTAssertFalse(settings.contains("yields"), "the Settings still have the switch")
        XCTAssertTrue(settings.contains("settings.tutorial.reoffer"), "the command that brings the offer back stays while the builds are being tried")
    }
}

@MainActor
final class TutorialDirectorTests: XCTestCase {

    private var audio = RecordingAudioService()
    private var queue = AnnouncementQueue()
    private var conductor: SpeechConductor!
    private var said: [String] = []
    private var running: Task<Void, Never>?

    override func setUp() async throws {
        UIStrings.override = BlackjackLocalizedStrings.italian
        AnnouncementQueue.forgetLandings()
        audio = RecordingAudioService()
        queue = AnnouncementQueue()
        queue.voiceOverOverride = false
        queue.interAnnouncementGap = 0.01
        said = []
        queue.synthesisObserver = { [weak self] text in self?.said.append(text) }
        conductor = SpeechConductor(audio: audio, queue: queue)
    }

    override func tearDown() async throws {
        running?.cancel()
        _ = await running?.value
        UIStrings.override = nil
        AnnouncementQueue.forgetLandings()
    }

    private func director(_ game: TutorialGame, offer: Bool, declined: @escaping () -> Void = {}) -> TutorialDirector {
        let store = UserDefaults(suiteName: "lumar.tests.director.\(UUID().uuidString)")!
        let director = TutorialDirector(script: .of(game), casinoID: "riverwood", offer: offer,
                                        progress: TutorialProgress(store: store))
        director.attach(conductor: conductor, announcements: queue, audio: audio, labelOf: { _ in nil }, onDeclined: declined)
        running = Task { await director.run() }
        return director
    }

    private func wait(_ what: String, _ condition: () -> Bool) async {
        for _ in 0..<150 {
            if condition() { return }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTFail("never happened: \(what)")
    }

    // MARK: - The phrase goes out on the table's channel

    func testAPhraseIsACroupierClipOnTheTablesConductor() async {
        _ = director(.texas, offer: true)
        await wait("the offer is said") { self.audio.croupierPlays.contains(SoundID("tut_rw_texas_t00_m")) }
        XCTAssertTrue(said.isEmpty, "a clip is the croupier's voice: VoiceOver says nothing")
    }

    func testWithoutItsFileAPhraseIsAPromisedLineOfVoiceOver() async {
        audio.missing = ["tut_rw_draw_d00_m"]
        _ = director(.draw, offer: true)
        await wait("the offer is said by VoiceOver") { !self.said.isEmpty }
        XCTAssertEqual(said.first, "Prima volta al tavolo del Draw, vero? Se vuoi che ti insegni il gioco, premi Raise. "
                       + "Se lo conosci già, premi cek o col e do le carte.", "in the game's phonetic spellings")
        XCTAssertFalse(audio.croupierPlays.contains(SoundID("tut_rw_draw_d00_m")))
    }

    func testOpenedFromTheListTheCroupierStartsFromTheWelcome() async {
        _ = director(.blackjack, offer: false)
        await wait("the welcome is said") { self.audio.croupierPlays.contains(SoundID("tut_rw_blackjack_b01_m")) }
        XCTAssertFalse(audio.croupierPlays.contains(SoundID("tut_rw_blackjack_b00_m")), "no offer: the player asked for it")
    }

    // MARK: - What the buttons read

    func testTheButtonsOfTheOfferReadTheirNamesAndTheDimmedOneItsReason() async {
        let director = director(.texas, offer: true)
        await wait("the offer is on") { director.face(for: .raise, name: "Raise").isHighlighted }

        let yes = director.face(for: .raise, name: "Raise")
        XCTAssertEqual(yes.label, "Raise")
        XCTAssertFalse(yes.isDimmed)
        XCTAssertEqual(yes.hint, "Vuoi la lezione? Raise per sì, cek o col per giocare subito.", "the instruction, in brief")

        let fold = director.face(for: .fold, name: "fohld")
        XCTAssertTrue(fold.isDimmed)
        XCTAssertEqual(fold.label, "fohld. Per scegliere servono gli altri due: Raise per la lezione, cek o col per giocare.",
                       "the name first, then the reason — in the label, where it is always read")
        XCTAssertFalse(fold.isHighlighted)
    }

    func testAtAChoiceTheTwoOptionsAreWrittenLargeWhateverThePlayerHasChosen() async {
        let director = director(.blackjack, offer: true)
        await wait("the choice is on screen") { !director.band.isEmpty }
        XCTAssertEqual(director.band, "Hit: il croupier ti insegna. Stand: giochi subito.")
        XCTAssertFalse(director.bandIsReadable, "the croupier says it: VoiceOver does not find it")
    }

    // MARK: - A dimmed button

    func testADimmedButtonSoundsTheRefusalAndGivesItsReasonOnScreenAndToVoiceOver() async {
        let director = director(.texas, offer: true)
        await wait("the offer is on") { director.face(for: .raise, name: "Raise").isHighlighted }
        XCTAssertEqual(director.verdict(for: .fold), .refused(reasonKey: "tutorial.texas.t00.fold"))
        director.refuse(.fold)
        XCTAssertTrue(audio.played.contains { $0.id == SoundCatalog.uiCancel && $0.category == .ui })
        XCTAssertEqual(director.card, "Per scegliere servono gli altri due: Raise per la lezione, Check o Call per giocare.",
                       "whoever plays by sight reads why, as the button is written")
        await wait("VoiceOver gives the reason") { self.said.contains { $0.hasPrefix("Per scegliere servono gli altri due") } }
        XCTAssertTrue(said.contains("Per scegliere servono gli altri due: Raise per la lezione, cek o col per giocare."))
    }

    /// One reason at a time is on its way to the player's ear (D-150): a second press does
    /// not queue behind the first, it replaces whatever was waiting.
    func testOnlyTheLastOfSeveralReasonsWaitsBehindTheOneOnItsWay() async {
        queue.pacedWhenSilent = true            // a line takes its time, as it does to an ear
        let director = director(.texas, offer: true)
        await wait("the offer is on") { director.face(for: .raise, name: "Raise").isHighlighted }
        func reasons() -> Int { said.filter { $0.hasPrefix("Per scegliere servono gli altri due") }.count }
        director.refuse(.fold); director.refuse(.fold); director.refuse(.fold); director.refuse(.fold)
        XCTAssertEqual(reasons(), 1, "the first is on its way; the others wait, one in place of the other")
        await heard()                                            // the first has been said
        await wait("the last one follows") { reasons() == 2 }
        await heard()
        try? await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(reasons(), 2, "four presses, two reasons: the one on its way, and the last")
    }

    /// VoiceOver has said the line in progress. A finish that comes at once is a line it
    /// dropped, and the queue would post it again (D-108): this one comes after a plausible time.
    private func heard() async {
        try? await Task.sleep(nanoseconds: 450_000_000)
        queue.announcementFinished(wasSuccessful: true)
    }

    /// …and a reason that was waiting is not said once its step is over: it would answer a
    /// question nobody is asking any more.
    func testAReasonThatWaitedIsNotSaidOnceItsStepIsOver() async {
        queue.pacedWhenSilent = true
        let director = director(.texas, offer: true)
        await wait("the offer is on") { director.face(for: .raise, name: "Raise").isHighlighted }
        func reasons() -> Int { said.filter { $0.hasPrefix("Per scegliere servono gli altri due") }.count }
        director.refuse(.fold); director.refuse(.fold)         // one on its way, one waiting
        XCTAssertEqual(reasons(), 1)
        director.accepted(.raise)                              // the player takes the lesson: the step is over
        await heard()
        try? await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertEqual(reasons(), 1, "the one that waited belonged to a step that is over")
    }

    // MARK: - The lesson, taken or not

    func testTurningTheOfferDownTellsTheTableAndSaysNothingMore() async {
        var declined = 0
        let director = director(.draw, offer: true) { declined += 1 }
        await wait("the offer is on") { director.face(for: .raise, name: "Raise").isHighlighted }
        XCTAssertEqual(director.verdict(for: .checkCall), .expected(consumed: true))
        director.accepted(.checkCall)
        XCTAssertEqual(declined, 1)
        XCTAssertTrue(director.isOver)
        XCTAssertTrue(director.permits(.turn), "the game is no longer held")
    }

    // MARK: - Subtitles

    func testSubtitlesAreShownOnlyIfChosenAndOneClauseAtATime() async {
        let director = director(.texas, offer: false)                       // T01, the welcome
        await wait("the welcome is said") { self.audio.croupierPlays.contains(SoundID("tut_rw_texas_t01_m")) }
        XCTAssertEqual(director.band, "", "nothing has been chosen: nothing is written")
        // The croupier is leading up to the choice of T02: Raise is already the right answer.
        await wait("the choice can be answered") { director.verdict(for: .raise) == .expected(consumed: true) }
        director.accepted(.raise)
        XCTAssertTrue(director.subtitlesOn)
        await wait("the tour begins, written") { director.band == "Ti faccio fare il giro del tavolo." }
        XCTAssertTrue(director.bandIsReadable, "with subtitles on VoiceOver can read the band")
        XCTAssertEqual(director.lastPhrase, "Ti faccio fare il giro del tavolo. Tu ascolta soltanto: dopo lo esplori da solo.")
    }

    func testWithoutSubtitlesTheBandStaysEmptyAndHidden() async {
        let director = director(.texas, offer: false)
        await wait("the choice can be answered") { director.verdict(for: .checkCall) == .expected(consumed: true) }
        director.accepted(.checkCall)
        XCTAssertFalse(director.subtitlesOn)
        await wait("the tour begins") { self.audio.croupierPlays.contains(SoundID("tut_rw_texas_t03_m")) }
        XCTAssertEqual(director.band, "", "the table is the real one, to the point")
        XCTAssertFalse(director.bandIsReadable)
    }

    func testAPhraseIsCutIntoClausesAtItsFullStops() {
        XCTAssertEqual(TutorialDirector.clauses(of: "Hai lasciato. La mano va avanti senza di te: il tavolo corre. Premi Fold."),
                       ["Hai lasciato.", "La mano va avanti senza di te: il tavolo corre.", "Premi Fold."])
        XCTAssertEqual(TutorialDirector.clauses(of: "Vuoi la lezione? Raise per sì."), ["Vuoi la lezione?", "Raise per sì."])
        XCTAssertEqual(TutorialDirector.clauses(of: ""), [])
    }

    func testAnElementIsRecognisedByWhatVoiceOverReadsOfIt() {
        XCTAssertTrue(TutorialDirector.reads("Pot di 0 fiches", as: "Pot di 0 fiches"))
        XCTAssertTrue(TutorialDirector.reads("Il Novizio, 1160 fiches, ha il bàtton", as: "Il Novizio, 1160 fiches"))
        XCTAssertFalse(TutorialDirector.reads("Pot di 60 fiches", as: "Pot di 0 fiches"))
        XCTAssertFalse(TutorialDirector.reads("anything", as: ""))
    }
}
