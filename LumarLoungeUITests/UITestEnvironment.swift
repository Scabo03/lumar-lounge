// UITestEnvironment.swift
// =====================================================================
// What every UI test needs to be true of the device before it starts (D-114).

import XCTest

enum UITestEnvironment {

    /// The structural tests press with a plain tap. With VoiceOver on, a plain tap
    /// only moves the cursor — so a simulator left with VoiceOver on (a bench run
    /// that was interrupted) would fail every one of them for a reason that has
    /// nothing to do with the app. Each test therefore states the condition it
    /// needs instead of assuming it.
    @MainActor
    static func ensureVoiceOverOff() {
        guard #available(iOS 27.0, *) else { return }
        let service = XCUIDevice.shared.voiceOverService
        if service.isEnabled { try? service.disable() }
    }

    /// Italian, whatever language the device is set to: several tests pin the
    /// Italian labels VoiceOver reads.
    static let italian = ["-AppleLanguages", "(it)", "-AppleLocale", "it_IT"]

    /// What every structural test launches with: Italian, and a table that opens as a TABLE.
    /// These tests start from a fresh install, and on a fresh install the croupier offers the
    /// tutorial the first time the player sits at the Texas, the Draw or the Blackjack
    /// (D-150): the first hand would never come, and the buttons would read the offer's
    /// reasons. `-benchTutorial none` makes the app keep the tutorials' progress in a throwaway
    /// store where every one has been offered already. The offer itself is played by the bench.
    static let launch = italian + ["-benchTutorial", "none"]
}
