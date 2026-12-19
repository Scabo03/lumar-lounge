// FocusHandoffTests.swift
// =====================================================================
// D-092: an element that vanishes as the result of an action must declare
// where VoiceOver focus goes.
//
// `voiceOverFocusLanding()` (D-057) covers APPEARANCE, and that is all it can
// cover: it hangs off `onAppear`. Every table in the project presents its
// modal boxes OVER content that is never removed from the tree — only
// `accessibilityHidden` — so when the box closes nothing appears, nothing
// re-fires, and the cursor is left on a button that no longer exists. These
// are source guards: what they protect is structural (a declared hand-off on
// every dismissal path), and structure is exactly what a static check can see.

import XCTest
@testable import UI

final class FocusHandoffTests: XCTestCase {

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("UI/\(name)"), encoding: .utf8)
    }

    /// Every view model that owns a modal box bumps a focus token when it closes —
    /// and does it in the property's `didSet`, so no dismissal path (confirm,
    /// cancel, tap on the scrim) can be added later that forgets to.
    func testEveryModalOwningViewModelDeclaresAFocusHandOffOnDismissal() throws {
        let models = ["TableViewModel.swift", "OmahaTableViewModel.swift",
                      "StudTableViewModel.swift", "DrawTableViewModel.swift",
                      "MachiavelliTableViewModel.swift"]
        for name in models {
            let src = try source(name)
            XCTAssertTrue(src.contains("focusReturnToken += 1"),
                          "\(name) must hand focus on when its box closes.")
            XCTAssertTrue(src.contains("didSet"),
                          "\(name) must bump it in didSet, so EVERY dismissal path is covered.")
        }
    }

    /// …and every table has an element that claims that focus back.
    func testEveryTableHasAFocusDestinationForADismissedBox() throws {
        let views = ["HeroZoneView.swift", "OmahaTableView.swift", "StudTableView.swift",
                     "DrawTableView.swift", "MachiavelliTableView.swift"]
        for name in views {
            let src = try source(name)
            // Either form: the plain claim, or the one that says only where it landed (D-122).
            XCTAssertTrue(src.contains("voiceOverFocusClaim(onChangeOf:") || src.contains("voiceOverHomecoming(onChangeOf:"),
                          "\(name) must claim focus back when a box closes.")
        }
    }

    /// Blackjack is the other shape, and the one the player feels most: the wager box
    /// opens EVERY round, so the stranding happens every round. The destination is newly
    /// inserted (the hand is dealt after the box closes), and — D-109 — the claim is tied
    /// to a DEAL TOKEN that bumps each round, so focus re-lands EVERY round. The old
    /// constant `index == 0` claim fired once (onAppear) and never again, stranding the
    /// cursor on the vanished confirm button from the second round on. Only the first hand
    /// claims (split hands pass a constant), so a split never snatches the cursor.
    func testBlackjackLandsOnTheDealtHandEveryRoundViaTheDealToken() throws {
        let view = try source("BlackjackTableView.swift")
        XCTAssertTrue(view.contains("voiceOverFocusClaim(onChangeOf: index == 0 ? dealFocusToken"),
                      "The hand total claims focus via the deal token — first hand only, and every round.")

        // The destination is the HAND element (it leads with the total, the information the
        // wager was just chosen for), not the dealer or the stakes.
        let handRange = try XCTUnwrap(view.range(of: "private func handView"))
        let claimRange = try XCTUnwrap(view.range(of: "voiceOverFocusClaim(onChangeOf: index == 0 ? dealFocusToken"))
        XCTAssertLessThan(handRange.lowerBound, claimRange.lowerBound,
                          "The claim belongs to the player's hand element.")

        // And the view model advances that token as each hand is dealt, so the claim
        // re-fires every round rather than once per session (the stranding defect).
        let model = try source("BlackjackTableViewModel.swift")
        XCTAssertTrue(model.contains("dealFocusToken += 1"),
                      "The deal token advances each deal, so focus re-lands every round.")

        // THE ACTUAL FIX (D-109 regression): the token claim only fires if the element is
        // a STABLE target. `onChange` never fires on a freshly-inserted view, and
        // `state.hands` is cleared to [] each round — so hand 0's total must be rendered
        // OUTSIDE the ForEach (always present, a placeholder between rounds), with the
        // ForEach handling ONLY the split hands. Otherwise the claim never lands.
        XCTAssertTrue(view.contains("handView(state.hands.first, index: 0)"),
                      "Hand 0's total must be an always-present, stable focus anchor.")
        XCTAssertTrue(view.contains(".dropFirst()"),
                      "The ForEach must render only the split hands (1+), not hand 0.")
    }

    /// A modal dismissal is not a screen change, so it must not be announced as
    /// one — a `.screenChanged` here would re-scan and re-announce the whole table
    /// every single hand.
    func testTheHandOffIsALayoutChangeNotAScreenChange() throws {
        let src = try source("FocusLanding.swift")
        XCTAssertTrue(src.contains("postLayoutChanged()"),
                      "The return path posts a layout change.")

        // And posting still happens in exactly one file (D-032).
        let queue = try source("AnnouncementQueue.swift")
        XCTAssertTrue(queue.contains("UIAccessibility.post(notification: .layoutChanged"),
                      "The new post lives with the others, in the queue.")
    }
}
