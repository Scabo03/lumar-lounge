// ModalTrapTests.swift
// =====================================================================
// D-118 — a modal hides everything behind it, the frame included. The PROOF that
// VoiceOver cannot get out of a box is the bench, which explores each one by swipes.
// These are the cheap barriers around it: no screen hides only its own half again.

import XCTest
@testable import UI

final class ModalTrapTests: XCTestCase {

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("UI/\(name)"), encoding: .utf8)
    }

    /// Several layers of one screen may be covered by the same overlay: one is enough.
    func testOneOpenModalIsEnoughToHideTheFrame() {
        func reduced(_ values: [Bool]) -> Bool {
            var value = ModalIsOpenKey.defaultValue
            for next in values { ModalIsOpenKey.reduce(value: &value) { next } }
            return value
        }
        XCTAssertFalse(reduced([]))
        XCTAssertFalse(reduced([false, false]))
        XCTAssertTrue(reduced([true, false]))
        XCTAssertTrue(reduced([false, true]))
    }

    /// Every table declares what is behind its overlays through the one modifier that
    /// also tells the frame. A direct `accessibilityHidden(model…)` hides only the table,
    /// which is exactly the defect.
    func testEveryTableDeclaresWhatIsBehindItsOverlays() throws {
        for name in ["PokerTableView.swift", "OmahaTableView.swift", "StudTableView.swift", "DrawTableView.swift",
                     "MachiavelliTableView.swift", "BlackjackTableView.swift", "RouletteTableView.swift"] {
            let src = try source(name)
            XCTAssertTrue(src.contains(".behindModal(model."), "\(name) must declare what is behind its overlays")
            XCTAssertFalse(src.contains(".accessibilityHidden(model."),
                           "\(name) hides its own content directly: the frame around it stays reachable")
        }
    }

    func testTheFrameHidesItselfBehindAnOpenModal() throws {
        let src = try source("GameChrome.swift")
        XCTAssertTrue(src.contains(".onPreferenceChange(ModalIsOpenKey.self)"))
        XCTAssertTrue(src.contains(".accessibilityHidden(modalIsOpen)"))
    }
}
