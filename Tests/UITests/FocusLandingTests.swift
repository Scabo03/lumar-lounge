import XCTest

/// Every main screen and every modal/overlay must land VoiceOver focus on its first
/// element when it appears (D-057), so focus is never stranded on the previous
/// screen after a transition. VoiceOver focus itself can't be asserted in a unit
/// test, so this guards the declaration: each screen source must apply the shared
/// `.voiceOverFocusLanding()` pattern at least once.
final class FocusLandingTests: XCTestCase {

    func testEveryScreenAndModalDeclaresAFocusLanding() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        // source file → the screen/modal it hosts.
        let hosts = [
            "UI/HomeView.swift": "Home",
            "UI/CasinoLobbyView.swift": "Casino lobby (Riverwood / Skypool)",
            "UI/GameChrome.swift": "Settings",
            "UI/TableLayout.swift": "Texas, Draw and Omaha tables (the hero's fiches, HeroHeader)",
            "UI/StudTableView.swift": "Stud table (hero)",
            "UI/ActionBarView.swift": "Raise box + end-of-game overlay",
            "UI/OmahaActionBarView.swift": "Omaha Pot-Limit raise box",
            "UI/DrawBoxView.swift": "Draw exchange box",
            "UI/Rules/RulesViews.swift": "Rules tiles and Rules pages",
        ]
        for (rel, what) in hosts {
            let src = try String(contentsOf: root.appendingPathComponent(rel), encoding: .utf8)
            XCTAssertTrue(src.contains("voiceOverFocusLanding()"),
                          "\(what) (\(rel)) must land VoiceOver focus on its first element (D-057)")
        }
        // Three tables share the element that lands (D-129): each must have it on screen.
        for rel in ["UI/HeroZoneView.swift", "UI/DrawTableView.swift", "UI/OmahaTableView.swift"] {
            let src = try String(contentsOf: root.appendingPathComponent(rel), encoding: .utf8)
            XCTAssertTrue(src.contains("HeroHeader("), "\(rel) must show the hero's fiches, where focus lands (D-057)")
        }
    }
}
