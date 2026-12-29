// DrawBoxView.swift
// =====================================================================
// The modal card-exchange box for the human's draw turn (D-044). A dedicated
// accessibility modal (D-027): the table behind is trapped, focus is pulled into
// the box on open. The five cards are shown large and are individually selectable
// with a tap; each selected card gets a DOUBLE visual signal — a bright brass
// border AND a dark X mark on its face — so a low-vision user catches at least one.
//
// Accessibility: every card is a VoiceOver button with an explicit label that
// includes its rank, suit and selection state; toggling announces the new state
// (via the queue's live value). A count element and an always-active Confirm
// button follow. No Cancel — deselecting all cards is equivalent (0 discards =
// stand pat). A rejected fifth selection is announced ("non puoi scartare più di
// quattro carte", posted by the model).

import SwiftUI
import GameEngine

struct DrawBoxView: View {
    @ObservedObject var model: DrawTableViewModel
    let box: DrawBoxState
    /// The width of the table the box stands on.
    let room: CGFloat

    /// The five cards grow with the text as far as the box is wide, and no further (D-129):
    /// at the larger sizes the outer two used to leave the screen. A number, and not a row
    /// that picks its own size: each card here is a button, and must stay the same view.
    @TextScale(relativeTo: .title3) private var scale
    private var card: CGSize {
        let row = min(room, Self.widest) - 2 * Self.margin - 4 * Self.gap
        let width = min(64 * scale, row / 5)
        return CGSize(width: width, height: width * 92 / 64)
    }
    private static let widest: CGFloat = 420, margin: CGFloat = 20, gap: CGFloat = 8

    var body: some View {
        VStack(spacing: 16) {
            Text(verbatim: uiLocalized("draw.box.title"))
                .font(.headline).foregroundStyle(TablePalette.primaryText)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .accessibilityLabel(Text(verbatim: uiLocalized("draw.box.title.a11y", box.discardCount)))
                // Land VoiceOver on the title (which reads the instruction + count) when
                // the box opens (D-044, via the shared focus-landing pattern D-057).
                .accessibilityIdentifier("draw.box.title")   // addressable by the bench (D-114)
                .voiceOverFocusLanding()

            HStack(spacing: Self.gap) {
                ForEach(Array(box.cards.enumerated()), id: \.offset) { index, card in
                    cardButton(card, index: index)
                }
            }

            Text(verbatim: countText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TablePalette.accent)
                .accessibilityIdentifier("draw.box.count")
                .accessibilityLabel(Text(verbatim: countText))

            let confirmFace = model.tutorialFace(.drawConfirm, name: confirmLabel)
            Button { model.confirmDraw() } label: {
                Text(verbatim: confirmTitle)
                    .font(.headline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(.black)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .fill(TablePalette.accent.opacity(confirmFace?.isDimmed == true ? 0.4 : 1)))
                    .overlay(TutorialHighlight(on: confirmFace?.isHighlighted ?? false))
            }
            .accessibilityIdentifier("draw.confirm")
            .accessibilityLabel(Text(verbatim: confirmFace?.label ?? confirmLabel))
            .accessibilityHint(Text(verbatim: confirmFace?.hint ?? ""))
        }
        .padding(Self.margin)
        .frame(maxWidth: Self.widest)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(red: 0.10, green: 0.09, blue: 0.07))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(TablePalette.accent, lineWidth: 2)))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("drawbox")
    }

    private func cardButton(_ card: Card, index: Int) -> some View {
        let selected = box.isSelected(card)
        return Button { model.toggleDrawCard(card) } label: {
            ZStack {
                CardView(face: .up(card), size: .exact(self.card.width, self.card.height))
                // Dark mark on the face (second selection signal, for low vision).
                // ALWAYS present — toggled by opacity, never added/removed — so the
                // button's accessibility subtree stays structurally stable across a
                // selection and VoiceOver keeps a single, un-shifting element (D-046).
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.black.opacity(0.42))
                    .opacity(selected ? 1 : 0)
                Image(systemName: "xmark")
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(.white)
                    .opacity(selected ? 1 : 0)
            }
            // Bright brass border (first selection signal).
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(selected ? TablePalette.accent : Color.clear, lineWidth: 4)
            )
            // Collapse the card face's own a11y element: the button is ONE leaf whose
            // label we supply, so selecting only updates the label — it never restructures
            // the subtree nor moves the focus (D-046).
            .accessibilityElement(children: .ignore)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("draw.card.\(index)")
        // In a tutorial a card the script keeps says why it is not to be discarded (D-139).
        .accessibilityLabel(Text(verbatim: model.tutorialFace(model.tutorialControl(for: card),
                                                              name: cardLabel(card, selected: selected))?.label
                                 ?? cardLabel(card, selected: selected)))
    }

    private func cardLabel(_ card: Card, selected: Bool) -> String {
        let name = CardText.spoken(card)
        return selected
            ? uiLocalized("draw.card.a11y.selected", name)
            : uiLocalized("draw.card.a11y.unselected", name)
    }

    private var countText: String {
        box.discardCount == 0
            ? uiLocalized("draw.box.count.zero")
            : uiLocalized("draw.box.count.n", box.discardCount)
    }
    private var confirmTitle: String {
        box.discardCount == 0 ? uiLocalized("draw.confirm.standpat") : uiLocalized("draw.confirm.n", box.discardCount)
    }
    private var confirmLabel: String {
        box.discardCount == 0
            ? uiLocalized("draw.confirm.standpat.a11y")
            : uiLocalized("draw.confirm.n.a11y", box.discardCount)
    }
}
