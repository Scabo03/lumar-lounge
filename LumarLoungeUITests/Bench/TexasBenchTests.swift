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
    /// The opponents' colour on the spoken channel (D-133): with `-benchColour always` every
    /// moment that has a sound plays it, and the trace judge checks that none ever lands
    /// over, or in front of, a promised line (`colour-never-over-a-promised-line`).
    func testColourNeverCoversAPromisedLine() {
        start("colour", extraArguments: ["-benchColour", "always"])
        // At the Skypool's classic table: its palette has a sound for the moments a Texas
        // session reaches most (the Squalo raising, the Professionista calling, the Ragazzo
        // losing). The Riverwood's sounds are exercised at the Draw table.
        var table = BettingTable(bench: bench, casino: "skypool", table: "skypool.table.classic")
        table.defaultDecisions = 14
        table.play()
    }

    /// A burst of amounts in the raise box, then the raise (D-137): iOS still owes the last
    /// amount's finish when the opponents answer. The judge checks that no line already said comes back
    /// (`said-line-is-not-repeated`), and that none is lost for it.
    func testABurstOfAmountsRepeatsNothing() {
        start("raiseBurst", extraArguments: ["-benchRaiseBurst", "8"])
        BettingTable(bench: bench, casino: "riverwood", table: "riverwood.table.classic").raiseInBursts(3)
    }

    /// A finger bounce on check/call acts once (D-106).
    func testDoublePressNeverActsTwice() {
        start("doublePress")
        BettingTable(bench: bench, casino: "riverwood", table: "riverwood.table.classic").bounceOnACall()
    }
}
