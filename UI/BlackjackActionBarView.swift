// BlackjackActionBarView.swift
// =====================================================================
// The five moves, and the wager box.
//
// On the button labels: the visible titles keep the English terms the game is
// played in, as everywhere else in the project, while the VoiceOver label is
// the ITALIAN word. That is deliberate and provisional (D-090). The Italian
// words — carta, stai, raddoppia, dividi, resa — are real words in the
// language the voice speaks, so they are correct BY CONSTRUCTION and cannot
// mispronounce the way an invented English-ish spelling did for three
// sessions with "raise" (D-049/D-054/D-059/D-060). Ear samples of both the
// English and the Italian candidates are waiting for the user's verdict; if
// English is preferred, only these `.a11y` strings change.

import SwiftUI
import GameEngine
import GameWorld

private enum BlackjackButtonKind { case neutral, danger, accent, quiet }

private struct BlackjackActionButton: View {
    let title: String
    let a11yLabel: String
    let identifier: String
    /// Explicit place in the reading order (D-096): the five moves come straight
    /// after the player's stack, never after the chrome at the top of the screen.
    let sortPriority: Double
    let kind: BlackjackButtonKind
    let enabled: Bool
    /// How the button looks and reads in a tutorial; nil at a table played for chips.
    var face: TutorialButtonFace? = nil
    let action: () -> Void

    private var lit: Bool { face.map { !$0.isDimmed } ?? enabled }

    private var background: Color {
        switch kind {
        case .neutral: return Color.white.opacity(0.12)
        case .danger:  return Color(red: 0.45, green: 0.13, blue: 0.13)
        case .accent:  return Color(red: 0.16, green: 0.38, blue: 0.24)
        case .quiet:   return Color.white.opacity(0.07)
        }
    }

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundColor(lit ? TablePalette.primaryText : TablePalette.foldedDim)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(background.opacity(lit ? 1 : 0.35))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(TutorialHighlight(on: face?.isHighlighted ?? false, cornerRadius: 10))
        }
        // The same modifier with another value (D-119): in a tutorial the button is always
        // enabled, and the move is stopped in the model.
        .disabled(face == nil && !enabled)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(Text(verbatim: face?.label ?? a11yLabel))
        .accessibilityHint(Text(verbatim: face?.hint ?? ""))
        .accessibilitySortPriority(sortPriority)
    }
}

struct BlackjackActionBarView: View {
    @ObservedObject var model: BlackjackTableViewModel
    @ScaledMetric(relativeTo: .headline) private var narrowest: CGFloat = 84

    private var turn: BlackjackTurnContext? { model.turn }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                BlackjackActionButton(title: uiLocalized("blackjack.action.hit"),
                                      a11yLabel: uiLocalized("blackjack.action.hit.a11y"),
                                      identifier: "action.hit", sortPriority: 70, kind: .accent,
                                      enabled: model.decisionIsShown && (turn?.legal.canHit ?? false),
                                      face: model.tutorialFace(.hit, name: uiLocalized("blackjack.action.hit.a11y"))) { model.hit() }

                BlackjackActionButton(title: uiLocalized("blackjack.action.stand"),
                                      a11yLabel: uiLocalized("blackjack.action.stand.a11y"),
                                      identifier: "action.stand", sortPriority: 69, kind: .neutral,
                                      enabled: model.decisionIsShown && (turn?.legal.canStand ?? false),
                                      face: model.tutorialFace(.stand, name: uiLocalized("blackjack.action.stand.a11y"))) { model.stand() }
            }

            WrappingRow(minItemWidth: narrowest, lineSpacing: 6) {
                BlackjackActionButton(title: uiLocalized("blackjack.action.double"),
                                      a11yLabel: uiLocalized("blackjack.action.double.a11y"),
                                      identifier: "action.double", sortPriority: 68, kind: .quiet,
                                      enabled: model.decisionIsShown && (turn?.legal.canDouble ?? false),
                                      face: model.tutorialFace(.double, name: uiLocalized("blackjack.action.double.a11y"))) { model.double() }

                BlackjackActionButton(title: uiLocalized("blackjack.action.split"),
                                      a11yLabel: uiLocalized("blackjack.action.split.a11y"),
                                      identifier: "action.split", sortPriority: 67, kind: .quiet,
                                      enabled: model.decisionIsShown && (turn?.legal.canSplit ?? false),
                                      face: model.tutorialFace(.split, name: uiLocalized("blackjack.action.split.a11y"))) { model.split() }

                BlackjackActionButton(title: uiLocalized("blackjack.action.surrender"),
                                      a11yLabel: uiLocalized("blackjack.action.surrender.a11y"),
                                      identifier: "action.surrender", sortPriority: 66, kind: .danger,
                                      enabled: model.decisionIsShown && (turn?.legal.canSurrender ?? false),
                                      face: model.tutorialFace(.surrender, name: uiLocalized("blackjack.action.surrender.a11y"))) { model.surrender() }
            }
        }
    }
}

// MARK: - The wager box

struct BlackjackBetBoxView: View {
    @ObservedObject var model: BlackjackTableViewModel
    let box: BlackjackBetBox
    @ScaledMetric(relativeTo: .title) private var numeral: CGFloat = 40

    var body: some View {
        VStack(spacing: 14) {
            Text(verbatim: uiLocalized("blackjack.bet.title"))
                .font(.title3.weight(.semibold))
                .foregroundColor(TablePalette.primaryText)
                .accessibilityHidden(true)

            Text(verbatim: uiLocalized("blackjack.bet.display", box.value))
                .font(.system(size: numeral, weight: .bold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.5)
                .foregroundColor(TablePalette.accent)
                .accessibilityElement(children: .ignore)
                .accessibilityIdentifier("bet.value")
                .accessibilityLabel(Text(verbatim: uiLocalized("blackjack.bet.title")))
                .accessibilityValue(Text(verbatim: uiLocalized("blackjack.bet.value.a11y", box.value)))
                .voiceOverFocusLanding()

            HStack(spacing: 10) {
                stepButton("−", identifier: "bet.minus",
                           a11yLabel: uiLocalized("blackjack.bet.minus.a11y"),
                           enabled: !box.isAtMin,
                           face: model.tutorialFace(.betMinus, name: uiLocalized("blackjack.bet.minus.a11y"))) { model.betMinus() }

                stepButton("+", identifier: "bet.plus",
                           a11yLabel: uiLocalized("blackjack.bet.plus.a11y"),
                           enabled: !box.isAtMax,
                           face: model.tutorialFace(.betPlus, name: uiLocalized("blackjack.bet.plus.a11y"))) { model.betPlus() }

                stepButton(uiLocalized("blackjack.bet.max"), identifier: "bet.max",
                           a11yLabel: uiLocalized("blackjack.bet.max.a11y"),
                           enabled: !box.isAtMax, wide: true,
                           face: model.tutorialFace(.betMax, name: uiLocalized("blackjack.bet.max.a11y"))) { model.betMax() }
            }

            let confirmName = uiLocalized("blackjack.bet.confirm.a11y", box.value)
            let confirmFace = model.tutorialFace(.betConfirm, name: confirmName)
            Button(action: { model.confirmBet() }) {
                Text(verbatim: uiLocalized("blackjack.bet.confirm"))
                    .font(.headline)
                    .foregroundColor(TablePalette.primaryText)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color(red: 0.16, green: 0.38, blue: 0.24).opacity(confirmFace?.isDimmed == true ? 0.4 : 1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(TutorialHighlight(on: confirmFace?.isHighlighted ?? false, cornerRadius: 10))
            }
            .accessibilityIdentifier("bet.confirm")
            .accessibilityLabel(Text(verbatim: confirmFace?.label ?? confirmName))
            .accessibilityHint(Text(verbatim: confirmFace?.hint ?? ""))
        }
        .padding(20)
        .frame(maxWidth: 360)
        .background(Color(red: 0.10, green: 0.12, blue: 0.14))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .stroke(TablePalette.accent.opacity(0.5), lineWidth: 1))
        // The container is made an element FIRST and named SECOND, like every other
        // box. In the opposite order the identifier is not given to the container: it
        // is pushed down onto every child, replacing theirs — all six controls were
        // reported as "betbox" and none could be addressed by its own name (found by
        // the end-to-end bench, D-114). Nothing a player sees or hears changes.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("betbox")
    }

    private func stepButton(_ title: String,
                            identifier: String,
                            a11yLabel: String,
                            enabled: Bool,
                            wide: Bool = false,
                            face: TutorialButtonFace? = nil,
                            action: @escaping () -> Void) -> some View {
        // In a tutorial a button of the box that the step holds still stays reachable and
        // says why (D-139): it is dimmed, never disabled.
        let lit = face.map { !$0.isDimmed && enabled } ?? enabled
        return Button(action: action) {
            Text(verbatim: title)
                .font(.title3.weight(.semibold))
                .foregroundColor(lit ? TablePalette.primaryText : TablePalette.foldedDim)
                .frame(maxWidth: wide ? .infinity : 64, minHeight: 46)
                .background(Color.white.opacity(lit ? 0.12 : 0.05))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .disabled(face?.isDimmed == true ? false : !enabled)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(Text(verbatim: face?.label ?? a11yLabel))
    }
}
