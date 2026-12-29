// ActionBarView.swift
// =====================================================================
// The action controls: the button bar (Check/Call, Fold, Raise), the Raise box
// (minus, value, plus, all-in + confirm/cancel), and the end-of-game overlay.
//
// Buttons are active only on the human's turn: otherwise they are dimmed AND
// disabled for VoiceOver (D-021). Visible text uses the normal English poker
// terms; VoiceOver labels use the phonetic Italian spelling (D-016). Every
// control has an accessibility identifier for the UI tests.

import SwiftUI
import GameEngine

// MARK: - Action bar

struct ActionBarView: View {
    @ObservedObject var model: TableViewModel
    @ScaledMetric(relativeTo: .headline) private var narrowest = TableText.narrowestButton

    var body: some View {
        let turn = model.humanTurn
        // In a tutorial a button is never disabled (D-139): it is the one the croupier asks
        // for, or it stays in its place, dimmed, and says why it does not act.
        WrappingRow(minItemWidth: narrowest, spacing: 10) {
            ActionButton(title: checkCallTitle(turn),
                         a11yLabel: checkCallLabel(turn),
                         identifier: "action.checkcall",
                         kind: .neutral,
                         enabled: turn != nil,
                         face: model.tutorialFace(.checkCall, name: checkCallLabel(turn))) { model.checkOrCall() }

            ActionButton(title: uiLocalized("action.fold"),
                         a11yLabel: uiLocalized("action.fold.a11y"),
                         identifier: "action.fold",
                         kind: .danger,
                         enabled: turn?.canFold ?? false,
                         face: model.tutorialFace(.fold, name: uiLocalized("action.fold.a11y"))) { model.fold() }

            ActionButton(title: uiLocalized("action.raise"),
                         // EAR-VERIFIED plain render "Raise" (D-060) — no IPA.
                         a11yLabel: uiLocalized("action.raise.a11y"),
                         identifier: "action.raise",
                         kind: .accent,
                         enabled: turn?.canBetOrRaise ?? false,
                         face: model.tutorialFace(.raise, name: uiLocalized("action.raise.a11y"))) { model.openRaiseBox() }
        }
        .padding(.vertical, 4)
        // No identifier on this container: the buttons (action.*) are the leaves.
    }

    private func checkCallTitle(_ turn: HumanTurnInfo?) -> String {
        guard let turn else { return uiLocalized("action.checkcall.idle") }
        return turn.canCheck ? uiLocalized("action.check") : uiLocalized("action.call", turn.callAmount)
    }

    private func checkCallLabel(_ turn: HumanTurnInfo?) -> String {
        guard let turn else { return uiLocalized("action.checkcall.idle.a11y") }   // phonetic (D-054)
        return turn.canCheck ? uiLocalized("action.check.a11y") : uiLocalized("action.call.a11y", turn.callAmount)
    }
}

// MARK: - Reusable buttons

private enum ButtonKind { case neutral, danger, accent }

private struct ActionButton: View {
    let title: String
    let a11yLabel: String
    let identifier: String
    let kind: ButtonKind
    let enabled: Bool
    /// How the button looks and reads in a tutorial; nil at a table played for chips.
    var face: TutorialButtonFace? = nil
    let action: () -> Void

    /// Drawn lit: on the player's turn at a real table; when not dimmed in a tutorial.
    private var lit: Bool { face.map { !$0.isDimmed } ?? enabled }

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.headline)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(lit ? foreground : TablePalette.foldedDim)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(lit ? background : Color.white.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(lit ? background.opacity(0.9) : Color.white.opacity(0.12),
                                      lineWidth: 1)
                )
                .overlay(TutorialHighlight(on: face?.isHighlighted ?? false))
        }
        // The same modifier with another value, never a modifier that comes and goes (D-119):
        // in a tutorial the button is always enabled, and the move is stopped in the model.
        .disabled(face == nil && !enabled)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(Text(verbatim: face?.label ?? a11yLabel))
        .accessibilityHint(Text(verbatim: face?.hint ?? ""))
    }

    private var background: Color {
        switch kind {
        case .neutral: return Color(red: 0.16, green: 0.36, blue: 0.52)
        case .danger: return Color(red: 0.52, green: 0.14, blue: 0.16)
        case .accent: return Color(red: 0.34, green: 0.30, blue: 0.10)
        }
    }
    private var foreground: Color { .white }
}

// MARK: - Raise box

struct RaiseBoxView: View {
    @ObservedObject var model: TableViewModel
    let box: RaiseBoxState

    var body: some View {
        VStack(spacing: 16) {
            Text(verbatim: box.isBet ? uiLocalized("raise.title.bet") : uiLocalized("raise.title.raise"))
                .font(.headline)
                .foregroundStyle(TablePalette.primaryText)
                // Hidden from VoiceOver: the adjustable value below already carries
                // the dialog name, so the reader isn't told "Rilancio" twice (D-027).
                .accessibilityHidden(true)

            HStack(spacing: 12) {
                // +/- are ordinary VoiceOver buttons (double-tap): each changes the
                // value and then announces the new amount (D-027). The value in the
                // middle is a readable element so swiping onto it also reads "N fiche".
                stepButton("−", identifier: "raise.minus",
                           a11yLabel: uiLocalized("raise.minus.a11y"),
                           enabled: !box.isAtMin) { model.raiseMinus() }

                Text(verbatim: "\(box.value)")
                    .font(.title.weight(.bold).monospacedDigit())
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .foregroundStyle(TablePalette.accent)
                    .frame(minWidth: 90)
                    .accessibilityElement()
                    .accessibilityIdentifier("raise.value")
                    // PHONETIC label (D-049): "reis"/"bett", never the visible English
                    // "Raise"/"Bet" — Italian VoiceOver reads "Raise" as "Ace".
                    .accessibilityLabel(Text(verbatim: box.isBet ? uiLocalized("raise.title.bet.a11y") : uiLocalized("raise.title.raise.a11y")))
                    .accessibilityValue(Text(verbatim: uiLocalized("announce.raise.value", box.value)))
                    // Land VoiceOver on the adjustable amount when the box opens, so the
                    // reader immediately hears "reis, N fiche" instead of the now-hidden
                    // table behind it (D-027, via the shared focus-landing pattern D-057).
                    .voiceOverFocusLanding()

                stepButton("+", identifier: "raise.plus",
                           a11yLabel: uiLocalized("raise.plus.a11y"),
                           enabled: !box.isAtMax) { model.raisePlus() }

                stepButton(uiLocalized("raise.allin"), identifier: "raise.allin",
                           a11yLabel: uiLocalized("raise.allin.a11y"),
                           enabled: true, wide: true,
                           face: model.tutorialFace(.raiseAllIn, name: uiLocalized("raise.allin.a11y"))) { model.raiseAllIn() }
            }

            HStack(spacing: 12) {
                let cancelFace = model.tutorialFace(.raiseCancel, name: uiLocalized("raise.cancel.a11y"))
                Button { model.cancelRaise() } label: {
                    Text(verbatim: uiLocalized("raise.cancel"))
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(cancelFace?.isDimmed == true ? TablePalette.foldedDim : .white)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.14)))
                }
                .accessibilityIdentifier("raise.cancel")
                .accessibilityLabel(Text(verbatim: cancelFace?.label ?? uiLocalized("raise.cancel.a11y")))

                let confirmFace = model.tutorialFace(.raiseConfirm, name: confirmLabel)
                Button { model.confirmRaise() } label: {
                    Text(verbatim: confirmTitle)
                        .font(.headline.weight(.bold)).frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(.black)
                        .background(RoundedRectangle(cornerRadius: 12)
                            .fill(TablePalette.accent.opacity(confirmFace?.isDimmed == true ? 0.4 : 1)))
                        .overlay(TutorialHighlight(on: confirmFace?.isHighlighted ?? false))
                }
                .accessibilityIdentifier("raise.confirm")
                .accessibilityLabel(Text(verbatim: confirmFace?.label ?? confirmLabel))
                .accessibilityHint(Text(verbatim: confirmFace?.hint ?? ""))
            }
        }
        .padding(20)
        .frame(maxWidth: 360)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(red: 0.10, green: 0.12, blue: 0.15))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(TablePalette.accent, lineWidth: 2))
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("raisebox")
    }

    private var confirmTitle: String {
        box.isAtMax ? uiLocalized("raise.allin") : uiLocalized("raise.confirm.to", box.value)
    }
    private var confirmLabel: String {
        box.isAtMax ? uiLocalized("raise.confirm.allin.a11y", box.value) : uiLocalized("raise.confirm.a11y", box.value)
    }

    private func stepButton(_ title: String, identifier: String, a11yLabel: String,
                            enabled: Bool, wide: Bool = false, face: TutorialButtonFace? = nil,
                            action: @escaping () -> Void) -> some View {
        let lit = enabled && face?.isDimmed != true
        return Button(action: action) {
            Text(verbatim: title)
                .font(.title2.weight(.bold)).minimumScaleFactor(0.5).lineLimit(1)
                .padding(.horizontal, wide ? 4 : 0)
                .frame(minWidth: wide ? 72 : 52, minHeight: 52)
                .foregroundStyle(lit ? .white : TablePalette.foldedDim)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(lit ? 0.16 : 0.05)))
        }
        .disabled(!enabled)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(Text(verbatim: face?.label ?? a11yLabel))
    }
}

// MARK: - End of game overlay

struct EndOverlay: View {
    let outcome: GameOutcome
    let onReturn: () -> Void
    /// The "return to <casino>" button label — casino-specific (D-065).
    var returnLabel: String = uiLocalized("endgame.return")

    var body: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 24) {
                Text(verbatim: uiLocalized(outcome == .won ? "endgame.won" : "endgame.lost"))
                    .font(.largeTitle.weight(.bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(TablePalette.primaryText)
                    .accessibilityIdentifier("endgame.message")
                    .accessibilityAddTraits(.isHeader)
                    .voiceOverFocusLanding()   // land VoiceOver on the outcome (D-057)

                Button(action: onReturn) {
                    Text(verbatim: returnLabel)
                        .font(.headline.weight(.bold))
                        .padding(.horizontal, 28).padding(.vertical, 14)
                        .foregroundStyle(.black)
                        .background(Capsule().fill(TablePalette.accent))
                }
                .accessibilityIdentifier("endgame.button")
            }
            .padding(36)
            .background(RoundedRectangle(cornerRadius: 20).fill(TablePalette.cardBack))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(TablePalette.accent, lineWidth: 2))
        }
    }
}
