// FocusLanding.swift
// =====================================================================
// The reusable VoiceOver focus-landing pattern (D-057). When a screen or modal
// appears, VoiceOver's focus must not be left stranded on an element of the screen
// that just went away (the user swipes and hits the end-of-list "tonk" because
// nothing is focused). Every main screen (Home, Riverwood, the tables, Settings)
// and every modal/overlay (Raise box, Draw box, end-of-game overlay) declares its
// FIRST focus element and lands VoiceOver on it when it appears.
//
// The mechanism, all declarative:
//  • post `.screenChanged` so VoiceOver re-scans the new content (guarded for the
//    macOS `swift test` host, where UIKit is absent);
//  • move focus onto THIS element via `@AccessibilityFocusState`, deferred one
//    runloop so the element exists in the tree first (the same timing D-027 uses).
//
// `.screenChanged` fires before any contextual announcement, and the queue holds those
// back until VoiceOver has read the element it landed on (D-122): the new screen is
// scanned, focus lands, and only then do the announcements follow. Left to themselves
// the two did fight: the cursor arrives 0.8 s later and cuts whatever is being said.
//
// Apply `.voiceOverFocusLanding()` to the element that should receive focus.

import SwiftUI

struct VoiceOverFocusLanding: ViewModifier {
    /// Whether THIS element is the one the screen lands on. Always true but on a screen
    /// whose landing depends on where the player comes from (D-152): there every candidate
    /// carries the modifier, so that none of them is a different view for it, and one lands.
    var lands = true
    @AccessibilityFocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($focused)
            .onAppear {
                guard lands else { return }
                // Ask VoiceOver to re-scan the new screen. Routed through the queue,
                // the single point that posts to VoiceOver (D-032/D-057).
                AnnouncementQueue.postScreenChanged()
                // Defer one runloop so the element is in the accessibility tree.
                DispatchQueue.main.async { focused = true }
            }
    }
}

extension View {
    /// Lands VoiceOver focus on this element when it appears, and asks VoiceOver to
    /// re-scan the screen (D-057). Put it on the first meaningful element of every
    /// screen and modal so focus is never stranded after a transition.
    func voiceOverFocusLanding() -> some View { modifier(VoiceOverFocusLanding()) }

    /// `voiceOverFocusLanding()` for a screen that can be entered from two sides (D-152): the
    /// Rules tiles land on their title when the player arrives from Home, and on the tile of
    /// the page just closed when they come back from one. Every candidate takes this, and
    /// the one for which `lands` is true when the screen appears takes the cursor.
    func voiceOverFocusLanding(when lands: Bool) -> some View { modifier(VoiceOverFocusLanding(lands: lands)) }

    /// Claims VoiceOver focus for this element whenever `claim` is true (D-092).
    ///
    /// This is the RETURN path that `voiceOverFocusLanding()` cannot cover. That one
    /// is `onAppear`-driven, which is right for a screen or a modal being presented,
    /// but a modal DISMISSAL is a different shape: the table underneath was never
    /// removed from the tree — it was only `accessibilityHidden` — so nothing appears
    /// and nothing re-fires, while the button the player just pressed has ceased to
    /// exist with the cursor still on it. The blind player is then stranded on
    /// nothing and must hunt for the table by hand.
    ///
    /// So this modifier lands focus on BOTH shapes: the element is newly inserted
    /// while already claiming, or it was there all along and the claim flips false →
    /// true. It posts `.layoutChanged`, not `.screenChanged`, because the screen did
    /// not change — only part of it did.
    func voiceOverFocusClaim(_ claim: Bool) -> some View {
        modifier(VoiceOverFocusClaim(claim: claim))
    }

    /// The edge-triggered form of `voiceOverFocusClaim(_:)`, for a destination that was
    /// on screen all along (D-092). The poker tables never remove the hero zone, so
    /// there is no appearance to hook; instead the view model bumps a token when a box
    /// closes, and focus comes home on the change — and ONLY on the change, so table
    /// entry is left to `voiceOverFocusLanding()` and the two never fight.
    func voiceOverFocusClaim<T: Equatable>(onChangeOf token: T) -> some View {
        modifier(VoiceOverFocusToken(token: token))
    }
}

extension View {
    /// `voiceOverFocusClaim(onChangeOf:)` for an element whose label is LONG: the cursor
    /// comes home when a box closes, and what VoiceOver reads is only WHERE it is (D-122).
    ///
    /// The player's cards are the case. Coming home to them used to read the whole hand —
    /// three seconds at Texas, eight at a full Stud hand — that the player already knew,
    /// and on the phone everything said meanwhile was discarded: the opponents' answers to
    /// the raise. After an exchange it read the hand over the line announcing the new one.
    /// Now the landing says "le tue carte", and the cards are there as soon as it has:
    /// a label that changes under the cursor is not read again (probed on iOS 27).
    ///
    /// - Parameters:
    ///   - short: what the landing says, while it lands.
    ///   - label: the element's label at every other moment.
    func voiceOverHomecoming<T: Equatable>(onChangeOf token: T, saying short: String, label: String) -> some View {
        modifier(VoiceOverHomecoming(token: token, short: short, label: label))
    }
}

/// See `voiceOverHomecoming(onChangeOf:saying:label:)`.
struct VoiceOverHomecoming<T: Equatable>: ViewModifier {
    let token: T
    let short: String
    let label: String
    /// Non-nil while a landing is on its way: the element says only where it is. A count,
    /// so that a second box closed in quick succession restarts the wait of the first.
    @State private var landing: Int?

    func body(content: Content) -> some View {
        content
            .accessibilityLabel(Text(verbatim: landing == nil ? label : short))
            .voiceOverFocusClaim(onChangeOf: token)
            .onChange(of: token) { if AnnouncementQueue.isVoiceOverOn { landing = (landing ?? 0) + 1 } }
            .task(id: landing) {
                guard landing != nil else { return }
                // Until the cursor has arrived — VoiceOver takes the label at that instant —
                // plus a moment, so it is certainly taken. If it never arrives the wait
                // ends by itself: a label must not stay short (D-056).
                while AnnouncementQueue.landingIsPending, !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 50_000_000)
                }
                try? await Task.sleep(nanoseconds: 300_000_000)
                if !Task.isCancelled { landing = nil }
            }
    }
}

/// See `voiceOverFocusClaim(onChangeOf:)`.
struct VoiceOverFocusToken<T: Equatable>: ViewModifier {
    let token: T
    @AccessibilityFocusState private var focused: Bool

    /// How long after the change the element asks for the cursor (D-122).
    ///
    /// Asked for at the very instant a box closes, VoiceOver sometimes loses the request and
    /// goes where it likes — at the poker tables, to the debug badge at the top of the
    /// screen. It happens when the press comes less than a second after the player has
    /// landed on the button, which is how a practised player presses. Asked for three tenths
    /// later, with the box really gone, it was never lost. The numbers are in D-122.
    static var askAfter: TimeInterval { 0.3 }

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($focused)
            .onChange(of: token) {
                // Declared now, requested in a moment: a line said in between waits for it.
                AnnouncementQueue.landingAsked()
                DispatchQueue.main.asyncAfter(deadline: .now() + Self.askAfter) {
                    AnnouncementQueue.postLayoutChanged()
                    DispatchQueue.main.async { focused = true }
                }
            }
    }
}

/// See `voiceOverFocusClaim(_:)`.
struct VoiceOverFocusClaim: ViewModifier {
    let claim: Bool
    @AccessibilityFocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($focused)
            .onAppear { if claim { land() } }
            .onChange(of: claim) { _, now in if now { land() } }
    }

    private func land() {
        AnnouncementQueue.postLayoutChanged()
        // Deferred one runloop so the element is in the tree first (D-027 timing).
        DispatchQueue.main.async { focused = true }
    }
}
