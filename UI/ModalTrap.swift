// ModalTrap.swift
// =====================================================================
// A modal box hides EVERYTHING behind it — the table AND the frame around it
// (D-027, completed by D-118).
//
// D-027 made each table hide its own content while a box is open. But a table does
// not own the whole screen: `GameChrome` wraps it, with the settings button and the
// badges above it, and knew nothing of the box. The end-to-end bench, exploring by
// swipes from inside each of the six boxes, walked out onto the settings button
// every time: six boxes out of six.
//
// So what is behind a modal is declared ONCE, by the screen that presents it, and
// the declaration travels UP the view tree as a preference. Whoever wraps the
// screen reads it and hides itself too. A preference is DERIVED from the state, not
// an event: there is nothing to reset, no order of callbacks to get right, and when
// the screen goes away the value goes with it — the frame cannot be left hidden.

import SwiftUI

/// True while any screen inside the subtree has a modal overlay up.
struct ModalIsOpenKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

extension View {

    /// Declares this content as what lies BEHIND a modal overlay: while the overlay is
    /// open VoiceOver cannot reach it, nor the frame around the screen. Every screen
    /// that presents a box or an end-of-game overlay applies this to what it covers —
    /// instead of hiding its own content directly, which leaves the frame reachable.
    func behindModal(_ isOpen: Bool) -> some View {
        accessibilityHidden(isOpen)
            .preference(key: ModalIsOpenKey.self, value: isOpen)
    }
}
