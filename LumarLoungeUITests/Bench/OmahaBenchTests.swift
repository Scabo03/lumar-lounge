// OmahaBenchTests.swift
// =====================================================================
// Omaha on the bench (D-114): a real session at the player's real rhythm, with
// VoiceOver on where the system allows it. The checks are the shared ones of
// `BettingTable`; the trace it leaves is judged host-side by `trace-check`.

import XCTest

@MainActor
final class OmahaBenchTests: BenchTestCase {

    override class var game: String { "omaha" }

    func testSessionAdvancesAndSpeaks() {
        start("session")
        BettingTable(bench: bench, casino: "skypool", table: "skypool.table.marble").play()
    }

    /// The Skypool's colour on the spoken channel (D-133); see `TexasBenchTests`.
    func testColourNeverCoversAPromisedLine() {
        start("colour", extraArguments: ["-benchColour", "always"])
        var table = BettingTable(bench: bench, casino: "skypool", table: "skypool.table.marble")
        table.defaultDecisions = 14
        table.play()
    }

    /// A finger bounce on check/call acts once (D-106).
    func testDoublePressNeverActsTwice() {
        start("doublePress")
        BettingTable(bench: bench, casino: "skypool", table: "skypool.table.marble").bounceOnACall()
    }
}
