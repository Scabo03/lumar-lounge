// TexasBenchTests.swift
// =====================================================================
// Texas on the bench (D-114): a real session at the player's real rhythm, with
// VoiceOver on where the system allows it. The checks are the shared ones of
// `BettingTable`; the trace it leaves is judged host-side by `trace-check`.

import XCTest

@MainActor
final class TexasBenchTests: BenchTestCase {

    override class var game: String { "texas" }

    func testSessionAdvancesAndSpeaks() {
        start("session")
        BettingTable(bench: bench, casino: "riverwood", table: "riverwood.table.classic").play()
    }
}

extension TexasBenchTests {
    /// A finger bounce on check/call acts once (D-106).
    func testDoublePressNeverActsTwice() {
        start("doublePress")
        BettingTable(bench: bench, casino: "riverwood", table: "riverwood.table.classic").bounceOnACall()
    }
}
