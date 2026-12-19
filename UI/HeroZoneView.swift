// HeroZoneView.swift
// =====================================================================
// The bottom band: the human player is the protagonist. Two large, face-up
// hole cards next to the current chip stack. No redundant badge — this zone IS
// the human's representation (D-022). Cards stay visible for the whole hand,
// until muck (fold) or showdown.

import SwiftUI
import GameEngine

struct HeroZoneView: View {
    /// Bumped by the view model when a modal box closes, so this zone can take
    /// VoiceOver focus back from the vanished button (D-092).
    var focusReturnToken: Int = 0
    let state: TableState

    private var heroSeat: SeatPresentation? {
        state.heroSeatID.flatMap { id in state.seats.first { $0.id == id } }
    }

    var body: some View {
        HStack(spacing: 16) {
            cards
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(verbatim: uiLocalized("hero.you"))
                    .font(.headline)
                    .foregroundStyle(TablePalette.primaryText)
                Text(verbatim: uiLocalized("seat.chips", heroSeat?.chips ?? 0))
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(TablePalette.accent)
                    .accessibilityLabel(Text(verbatim: uiLocalized("hero.stack.a11y", heroSeat?.chips ?? 0)))
                    .accessibilityIdentifier("hero.stack")   // addressable by the bench (D-114)
                    .voiceOverFocusLanding()   // land VoiceOver on the hero on table entry (D-057)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.black.opacity(0.4))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(TablePalette.accent.opacity(0.6), lineWidth: 1.5))
        )
        // No accessibility modifier on this container: its children (the cards
        // leaf and the stack) stay individually accessible (D-019).
    }

    /// ONE element, dealt or not (D-121): the cards and the dash that stands in for them
    /// are drawn inside it, and only its label changes. They used to be two elements that
    /// replaced each other at every deal and every fold — and an element that appears
    /// while VoiceOver is landing next to it can take the cursor, while one that vanishes
    /// loses it. After a raise this is exactly where the cursor is.
    private var cards: some View {
        let hole = state.heroHole.flatMap { $0.count == 2 ? $0 : nil }
        return HStack(spacing: 8) {
            if let hole {
                CardView(face: .up(hole[0]), big: true)
                CardView(face: .up(hole[1]), big: true)
            } else {
                // No cards (between hands, or mucked after a fold).
                Text(verbatim: uiLocalized("hero.nocards"))
                    .font(.subheadline)
                    .foregroundStyle(TablePalette.secondaryText)
                    .frame(minHeight: 108)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("hero.cards")
        // Focus comes home here when a modal box closes (D-092): the button the player
        // pressed no longer exists, and this zone was never removed from the tree, so
        // nothing else would re-fire. It says where it is, not the whole hand (D-122).
        .voiceOverHomecoming(onChangeOf: focusReturnToken, saying: uiLocalized("hero.cards.home.a11y"),
                             label: hole.map { uiLocalized("hero.cards.a11y", CardText.spoken($0)) }
                                ?? uiLocalized("hero.nocards.a11y"))
    }
}
