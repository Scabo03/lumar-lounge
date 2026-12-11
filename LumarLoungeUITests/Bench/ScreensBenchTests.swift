// ScreensBenchTests.swift
// =====================================================================
// The screens around the tables, on the bench (D-114): Home, the three casino
// lobbies, Settings. Each is audited, and each must land VoiceOver on its own
// first element when it appears (D-057) — a screen that leaves the cursor on the
// one before it is a dead end for a player who cannot see the change.

import XCTest

@MainActor
final class ScreensBenchTests: BenchTestCase {

    override class var game: String { "screens" }

    func testEveryScreenLandsFocusAndPassesTheAudit() {
        start("audit")

        let title = bench.element("home.title")
        guard bench.wait(30, { title.exists }) else { XCTFail("Home never appeared"); return }
        bench.expectUniqueIdentifiers("home")
        bench.audit("home")

        // Settings: a sheet over Home.
        bench.press(bench.app.buttons["settings.button"], "settings")
        let toggle = bench.element("settings.vomode.switch")
        guard bench.wait(10, { toggle.exists }) else { XCTFail("Settings did not open"); return }
        bench.expectFocus(on: toggle, "the first setting when Settings opens")
        bench.audit("settings")
        bench.press(bench.app.buttons["settings.done"], "close settings")
        XCTAssertTrue(bench.wait(10) { !toggle.exists }, "Settings did not close")

        for casino in ["riverwood", "skypool", "clocktower"] {
            bench.press(bench.app.buttons["home.casino.\(casino)"], "casino \(casino)")
            let lobby = bench.element("\(casino).title")
            guard bench.wait(15, { lobby.exists }) else { XCTFail("the \(casino) lobby never appeared"); continue }
            bench.expectFocus(on: lobby, "the \(casino) lobby title on entering it")
            bench.expectUniqueIdentifiers("\(casino) lobby")
            bench.audit("\(casino) lobby")

            bench.press(bench.app.buttons["chrome.back"], "back to Home")
            guard bench.wait(15, { title.exists }) else { XCTFail("Back did not return Home from \(casino)"); return }
            bench.expectFocus(on: title, "the Home title on coming back from \(casino)")
        }
    }
}
