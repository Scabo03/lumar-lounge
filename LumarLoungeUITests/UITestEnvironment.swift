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
}
