// RouletteEndToEndTests.swift
// =====================================================================
// D-103 — the roulette table end to end: real chips through the view model
// (DEBUG_FREE_PLAY OFF), the focus discipline, the spin wait, and subtree
// stability (source guards for what a unit test cannot exercise live).

import XCTest
@testable import UI
@testable import GameWorld
@testable import GameEngine
import Audio

@MainActor
final class RouletteEndToEndTests: XCTestCase {

    private func model(_ rules: RouletteTableRules = .riverwood, seed: UInt64 = 7, fastMode: Bool = true,
                       onLeave: @escaping (Int) -> Void = { _ in }) -> RouletteTableViewModel {
        let name = "RouletteE2E.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: name)!
        store.removePersistentDomain(forName: name)
        return RouletteTableViewModel(seed: seed, fastMode: fastMode, audio: NullAudioService(),
                                      mode: AppVoiceOverMode(store: store),
                                      rules: rules, returnLabel: "back", onLeave: onLeave)
    }

    private func waitUntil(_ c: @escaping () -> Bool, _ msg: String = "") async throws {
        var t = 0
        while !c(), t < 400 { try await Task.sleep(nanoseconds: 15_000_000); t += 1 }
        XCTAssertTrue(c(), msg)
    }

    // MARK: - A real spin moves real chips (free play OFF)

    func testConfirmingASpinMovesRealChips() async throws {
        // The outcome is deterministic given the seed: compute the expected settlement.
        var wheel = RouletteWheel(seed: 7)
        let pocket = wheel.spin()
        let expected = RouletteResolver.resolve(bets: [.red: 10, .black: 10], pocket: pocket)

        let m = model(seed: 7)
        let run = Task { await m.run() }
        try await waitUntil({ m.awaitingBets }, "should reach betting")
        let start = m.state.chips
        m.placeMinimum(.red)          // 10
        m.increase(.black)            // 10
        XCTAssertEqual(m.slip.totalStaked, 20)
        m.confirm()
        // Wait for the round to fully complete (chips settled, next composition offered).
        try await waitUntil({ m.state.roundNumber == 1 && m.state.phase == .betting }, "round completes")
        XCTAssertEqual(m.state.chips, start - expected.totalStaked + expected.totalReturned,
                       "chips = start - staked + returned")
        m.requestLeave()
        run.cancel()
    }

    func testZeroRefundReachesTheChipsThroughTheTable() async throws {
        // Find a seed whose first spin is zero.
        var zeroSeed: UInt64?
        for s in UInt64(1)...3000 { var w = RouletteWheel(seed: s); if w.spin() == 0 { zeroSeed = s; break } }
        let seed = try XCTUnwrap(zeroSeed)
        let m = model(seed: seed)
        let run = Task { await m.run() }
        try await waitUntil({ m.awaitingBets })
        let start = m.state.chips
        m.placeMinimum(.red); m.placeMinimum(.even)   // two even-money bets, 20 total
        m.confirm()
        try await waitUntil({ m.state.roundNumber == 1 && m.state.phase == .betting }, "round completes")
        XCTAssertEqual(m.state.chips, start, "zero returns the even-money stakes in full")
        m.requestLeave()
        run.cancel()
    }

    func testLeavingCashesOutTheChipsInHand() async throws {
        var cashedOut: Int?
        let m = model(onLeave: { cashedOut = $0 })
        let run = Task { await m.run() }
        try await waitUntil({ m.awaitingBets })
        m.requestLeave()
        XCTAssertEqual(cashedOut, m.state.chips, "leaving cashes out what is in hand (D-090)")
        run.cancel()
    }

    // MARK: - Focus lands, never stranded (D-092) — source guards

    func testTheFeltAnchorClaimsFocusAfterConfirmAndOutcome() throws {
        let src = try source("RouletteTableView.swift")
        // The felt/status element lands focus on entry and RECLAIMS it on every phase
        // transition (the token the view model bumps after confirm and after the outcome).
        XCTAssertTrue(src.contains("voiceOverFocusLanding()"), "focus lands on entry")
        XCTAssertTrue(src.contains("voiceOverFocusClaim(onChangeOf: model.focusToken)"),
                      "focus reclaims after confirm/outcome")
        // Removing a symbol under the cursor hands focus to the band total — and nothing
        // else does: not the number of bets, which changes when one is placed (D-127).
        XCTAssertTrue(src.contains("voiceOverFocusClaim(onChangeOf: model.symbolRemovedToken)"),
                      "the band total reclaims focus when a symbol is removed")
        XCTAssertFalse(src.contains("voiceOverFocusClaim(onChangeOf: model.slip"),
                       "placing a bet must not move the cursor")
    }

    /// D-127: the cursor is asked for only when the element under it is gone — the band's
    /// symbol, at zero. Placing, adding and removing on the felt's own cell leave it alone.
    func testOnlyASymbolThatVanishesAsksForTheCursor() {
        let m = model()
        m.placeMinimum(.red); m.placeMinimum(.even); m.tapCell(.odd); m.increase(.red)
        XCTAssertEqual(m.symbolRemovedToken, 0, "placing a bet is not a change of context")
        m.decrease(.even)
        XCTAssertFalse(m.slip.contains(.even))
        XCTAssertEqual(m.symbolRemovedToken, 0, "the cell is still there, and so is the player")
        m.decreaseFromTheBand(.red)
        XCTAssertEqual(m.slip.amount(on: .red), m.minimumBet)
        XCTAssertEqual(m.symbolRemovedToken, 0, "the symbol still has fiches on it")
        m.decreaseFromTheBand(.red)
        XCTAssertFalse(m.slip.contains(.red))
        XCTAssertEqual(m.symbolRemovedToken, 1, "the symbol is gone: the total takes the cursor")
    }

    // MARK: - The cursor comes home while the wheel turns (D-122)

    /// Confirms a bet at the real pace and reports how the focus token moved: during the
    /// spin, and then at the result. `meanwhile` is what the player does after pressing.
    private func spinAndWatchTheCursor(meanwhile: () -> Void = {}) async throws -> (duringTheSpin: Int, atTheResult: Int) {
        let m = model(fastMode: false)
        m.homecomingDelay = 0.1
        let run = Task { await m.run() }
        defer { run.cancel() }
        try await waitUntil({ m.awaitingBets }, "should reach betting")
        m.placeMinimum(.red)
        let before = m.focusToken
        m.confirm()
        XCTAssertEqual(m.focusToken, before, "asked for at the very press, VoiceOver ignores it")
        meanwhile()
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(m.state.phase, .spinning, "the wheel must still be turning")
        let during = m.focusToken - before
        try await waitUntil({ m.state.phase != .spinning }, "the result must come")
        let atResult = m.focusToken - before
        m.requestLeave()
        return (during, atResult)
    }

    /// The felt asks for the cursor while the wheel turns, and the result asks for nothing:
    /// asking there moved the cursor at the instant of the result and cut it, every spin.
    func testTheCursorComesHomeDuringTheSpinAndNotAtTheResult() async throws {
        let moves = try await spinAndWatchTheCursor()
        XCTAssertEqual(moves.duringTheSpin, 1)
        XCTAssertEqual(moves.atTheResult, 1, "the result must have the voice to itself")
    }

    /// A player who has moved the cursor after pressing keeps it where they put it.
    func testAPlayerWhoMovedTheCursorKeepsIt() async throws {
        let moves = try await spinAndWatchTheCursor { AnnouncementQueue.cursorArrived(on: "Alzati") }
        XCTAssertEqual(moves.duringTheSpin, 0)
    }

    // MARK: - Subtree stability (D-052) — source guard

    func testCellsAreStableLeavesWhoseValueChangesNotTheirStructure() throws {
        let src = try source("RouletteTableView.swift")
        // Each cell is one ignored leaf with an accessibilityValue that changes; there is
        // no `if placed { … } else { … }` swapping the accessible element on state.
        XCTAssertTrue(src.contains(".accessibilityElement(children: .ignore)"))
        XCTAssertTrue(src.contains(".accessibilityValue("))
        XCTAssertTrue(src.contains(".accessibilityAdjustableAction"),
                      "the cell/symbol is adjustable: swipe up/down changes the fiches")
    }

    // MARK: - The spin wait is not a silent freeze (D-103/D-104) — source guard

    func testTheSpinWaitIsGovernedByTheRealWheelMp3AndTheBallClosesIt() throws {
        let vm = try source("RouletteTableViewModel.swift")
        // The wait is sized to the real wheel mp3 (delivered in D-104), the short floor
        // only if the file were absent.
        XCTAssertTrue(vm.contains("audio.duration(of: SoundCatalog.fxRouletteWheelSpin) ?? RoulettePacing.spinFloor"),
                      "the wheel mp3's duration governs the wait")
        // The ball settles over the wheel's tail, closing the spin before the outcome.
        XCTAssertTrue(vm.contains("SoundCatalog.fxRouletteBall"),
                      "the delivered ball cue closes the spin")
        // The roulette croupier was REMOVED with its synthesis fallback (D-104): no cue,
        // no fallback line may creep back in.
        XCTAssertFalse(vm.contains("voRouletteNoMoreBets"),
                       "the roulette croupier voice was removed (D-104)")
        XCTAssertFalse(vm.contains("roulette.no.more.bets"),
                       "the removed croupier's fallback line must not return")
    }

    // MARK: - The win sting is never quieter than a loss (D-104) — source guard

    func testTheWinStingUsesTheBundledRouletteWinCue() throws {
        // `fx_roulette_win` is bundled (as a copy of the call's chip sound — see
        // `RouletteAudioCablingTests`), so the sting plays it directly.
        let vm = try source("RouletteTableViewModel.swift")
        XCTAssertTrue(vm.contains("SoundCatalog.fxRouletteWin"),
                      "the win sting plays the bundled roulette win cue")
    }

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("UI/\(name)"), encoding: .utf8)
    }
}
