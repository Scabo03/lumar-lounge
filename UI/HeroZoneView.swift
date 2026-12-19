// HeroZoneView.swift
// =====================================================================
// The bottom band: the human player is the protagonist. Two large, face-up
// hole cards under the current chip stack (D-129). No redundant badge — this zone IS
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
        VStack(alignment: .leading, spacing: 6) {
            HeroHeader(chips: heroSeat?.chips ?? 0, accent: TablePalette.accent)
                .layoutPriority(1)      // the texts take what they need, the cards the rest (D-129)
            cards
        }
        // A container of its own, so the order declared inside it stays inside it (D-129).
        // It is not an element, and has no name.
        .accessibilityElement(children: .contain)
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.black.opacity(0.4))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(TablePalette.accent.opacity(0.6), lineWidth: 1.5))
        )
    }

    /// ONE element, dealt or not (D-121): the cards and the dash that stands in for them
    /// are drawn inside it, and only its label changes. They used to be two elements that
    /// replaced each other at every deal and every fold — and an element that appears
    /// while VoiceOver is landing next to it can take the cursor, while one that vanishes
    /// loses it. After a raise this is exactly where the cursor is.
    private var cards: some View {
        let hole = state.heroHole.flatMap { $0.count == 2 ? $0 : nil }
        return HStack(spacing: 0) {
            HandCardRow(cards: hole, card: CGSize(width: 78, height: 108), spacing: 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("hero.cards")
        .accessibilitySortPriority(HeroHeader.cardsPriority)
        // Focus comes home here when a modal box closes (D-092): the button the player
        // pressed no longer exists, and this zone was never removed from the tree, so
        // nothing else would re-fire. It says where it is, not the whole hand (D-122).
        .voiceOverHomecoming(onChangeOf: focusReturnToken, saying: uiLocalized("hero.cards.home.a11y"),
                             label: hole.map { uiLocalized("hero.cards.a11y", CardText.spoken($0)) }
                                ?? uiLocalized("hero.nocards.a11y"))
    }
}
