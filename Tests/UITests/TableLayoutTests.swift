// TableLayoutTests.swift
// =====================================================================
// D-129 — how a table gives its space out as the text grows. The arithmetic is pure, so it
// is proven here; what it looks like is photographed and measured by the bench
// (`TextSizeBenchTests`), because no unit test can see a screen.

import XCTest
import SwiftUI
@testable import UI

final class TableLayoutTests: XCTestCase {

    private func need(_ kind: TableZone.Kind, _ ideal: CGFloat, least: CGFloat? = nil) -> ZoneColumn.Need {
        .init(zone: TableZone(kind: kind, shrinks: least != nil), ideal: ideal, least: least ?? ideal)
    }

    // MARK: - The zones

    /// At the ordinary text size every wish is granted and the felt takes the rest: the
    /// percentages the tables have always had.
    func testWithRoomToSpareEveryBandHasTheHeightItAlwaysHad() {
        let h = ZoneColumn.heights([need(.hugging, 44), need(.band(height: 142), 78), need(.filling, 150),
                                     need(.hugging, 60), need(.band(height: 199), 162, least: 80)], in: 671)
        XCTAssertEqual(h, [44, 142, 226, 60, 199])
    }

    /// A band is never shorter than what is in it: that is what used to be drawn over its
    /// neighbours.
    func testABandGrowsWithItsContent() {
        let h = ZoneColumn.heights([need(.band(height: 100), 130), need(.filling, 200), need(.hugging, 60)], in: 500)
        XCTAssertEqual(h, [130, 310, 60])
    }

    /// Between plenty and not enough, the bands share what there is: the felt keeps the
    /// height its content needs.
    func testWithLittleRoomTheBandsShareWhatIsLeft() {
        let h = ZoneColumn.heights([need(.band(height: 140), 100), need(.filling, 200), need(.band(height: 180), 100)], in: 460)
        XCTAssertEqual(h[1], 200, "the felt must not be squeezed under its content")
        XCTAssertEqual(h[0], 120, accuracy: 0.01)      // half of the 40 it wished for
        XCTAssertEqual(h[2], 140, accuracy: 0.01)      // half of its 80
    }

    /// With less than the content needs, what can shrink does, and nothing else.
    func testWhenRoomRunsOutOnlyTheCardsGiveWay() {
        let h = ZoneColumn.heights([need(.hugging, 44), need(.filling, 200), need(.band(height: 190), 220, least: 90)], in: 414)
        XCTAssertEqual(h, [44, 200, 170])
        XCTAssertEqual(h.reduce(0, +), 414, "the table fills its space exactly")
    }

    func testTwoZonesThatCanShrinkGiveInProportion() {
        let h = ZoneColumn.heights([need(.hugging, 200, least: 100), need(.hugging, 300, least: 100)], in: 350)
        XCTAssertEqual(h[0], 150, accuracy: 0.01)
        XCTAssertEqual(h[1], 200, accuracy: 0.01)
    }

    /// Past the last resort nothing goes below its least, and nothing is negative.
    func testNothingShrinksBelowItsLeast() {
        let h = ZoneColumn.heights([need(.hugging, 200), need(.hugging, 300, least: 100)], in: 150)
        XCTAssertEqual(h, [200, 100])
    }

    // MARK: - Rows that wrap

    private func lines(_ count: Int, _ item: CGFloat, _ width: CGFloat) -> [Int] {
        WrappingRow.lines(count: count, minItemWidth: item, spacing: 8, width: width)
    }

    func testItemsStayOnOneLineWhileTheyFit() {
        XCTAssertEqual(lines(3, 62, 369), [3])
        XCTAssertEqual(lines(4, 66, 369), [4])
        XCTAssertEqual(lines(2, 500, 1200), [2])
    }

    func testAndWrapWhenTheyDoNot() {
        XCTAssertEqual(lines(3, 130, 369), [2, 1])
        XCTAssertEqual(lines(3, 300, 369), [1, 1, 1])
        XCTAssertEqual(lines(3, 900, 369), [1, 1, 1], "wider than the screen: one to a line, never none")
    }

    /// Four buttons go two and two, not three and one.
    func testFourItemsThatDoNotFitGoTwoAndTwo() {
        XCTAssertEqual(lines(4, 100, 369), [2, 2])
    }

    func testAnEmptyRowHasNoLines() { XCTAssertEqual(lines(0, 60, 369), []) }

    // MARK: - The roulette's cells

    /// At the ordinary size the felt is laid out as always; as the text grows there are fewer
    /// cells to a row, and never none.
    func testTheRouletteHasFewerCellsToARowAsTheTextGrows() {
        XCTAssertEqual(RouletteSurfaceLayout.columns(4, slack: 1.5, scale: 1), 4)
        XCTAssertEqual(RouletteSurfaceLayout.columns(4, slack: 1.5, scale: 1.5), 4, "there is still room")
        XCTAssertEqual(RouletteSurfaceLayout.columns(4, slack: 1.5, scale: 1.8), 3)
        XCTAssertEqual(RouletteSurfaceLayout.columns(3, slack: 2, scale: 3.4), 1)
        XCTAssertEqual(RouletteSurfaceLayout.columns(2, slack: 1, scale: 9), 1)
    }

    // MARK: - The ceiling

    /// One ceiling per screen, from the photographs (D-129). Safe areas are already off.
    func testTheCeilingFollowsTheRoomThereIs() {
        XCTAssertEqual(TableText.largest(in: CGSize(width: 393, height: 759)), .accessibility1, "iPhone 15")
        XCTAssertEqual(TableText.largest(in: CGSize(width: 440, height: 860)), .accessibility1, "iPhone Pro Max")
        XCTAssertEqual(TableText.largest(in: CGSize(width: 375, height: 728)), .xxxLarge, "iPhone mini")
        XCTAssertEqual(TableText.largest(in: CGSize(width: 375, height: 647)), .xxLarge, "iPhone SE")
        XCTAssertEqual(TableText.largest(in: CGSize(width: 820, height: 1136)), .accessibility3, "iPad")
        XCTAssertEqual(TableText.largest(in: CGSize(width: 1133, height: 700)), .accessibility1, "iPad lying on its side")
        XCTAssertEqual(TableText.largest(in: CGSize(width: 759, height: 372)), .large, "iPhone lying on its side")
    }

    /// Nobody who keeps the ordinary size sees a ceiling, on any screen.
    func testTheCeilingIsNeverBelowTheOrdinarySize() {
        for width in stride(from: 320.0, through: 1400, by: 60) {
            for height in stride(from: 300.0, through: 1400, by: 50) {
                XCTAssertGreaterThanOrEqual(TableText.largest(in: CGSize(width: width, height: height)), .large)
            }
        }
    }
}
