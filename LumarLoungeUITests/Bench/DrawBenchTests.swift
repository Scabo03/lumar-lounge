// DrawBenchTests.swift
// =====================================================================
// Draw on the bench (D-114): a real session at the player's real rhythm, with
// VoiceOver on where the system allows it. The checks are the shared ones of
// `BettingTable`; the trace it leaves is judged host-side by `trace-check`.

import XCTest

@MainActor
final class DrawBenchTests: BenchTestCase {

    override class var game: String { "draw" }

    func testSessionAdvancesAndSpeaks() {
        start("session")
        var table = BettingTable(bench: bench, casino: "riverwood", table: "riverwood.table.draw")
        table.hasRaiseBox = false
        table.play()
    }

    /// The Riverwood's colour at the Whiskey table (D-133); see `TexasBenchTests`.
    func testColourNeverCoversAPromisedLine() {
        start("colour", extraArguments: ["-benchColour", "always"])
        var table = BettingTable(bench: bench, casino: "riverwood", table: "riverwood.table.draw")
        table.hasRaiseBox = false
        table.defaultDecisions = 14
        table.play()
    }

    /// A finger bounce on check/call acts once (D-106).
    func testDoublePressNeverActsTwice() {
        start("doublePress")
        BettingTable(bench: bench, casino: "riverwood", table: "riverwood.table.draw").bounceOnACall()
    }
}
