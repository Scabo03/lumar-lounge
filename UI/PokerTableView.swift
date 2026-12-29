// PokerTableView.swift
// =====================================================================
// The first PLAYABLE screen (M1.7): a layered Hold'em table where the human is
// the protagonist at the bottom and the bots are abstracted badges at the top.
//
//   ┌───────────────────────────────┐
//   │  opponents (badges)           │  top band
//   ├───────────────────────────────┤
//   │  table: board · pot · button  │  centre
//   ├───────────────────────────────┤
//   │  Check/Call   Fold   Raise     │  action bar
//   ├───────────────────────────────┤
//   │  🂡 🂮   your cards + stack     │  bottom band (hero)
//   └───────────────────────────────┘
//
// A pure listener + input forwarder: it renders `TableViewModel.state` and sends
// the human's taps to the model, which forwards them to GameWorld's
// HumanActionProvider. No game logic here. Accessibility is first-class (D-016).

import SwiftUI
import GameEngine
import GameWorld
import Audio

/// The playable table screen (M1.7), now opened from the Riverwood with a table's
/// rules and a cash-out callback (M2.1). The persistent chrome is applied by the
/// app root; here the table also offers a "Leave table" control (D-036).
struct TableScreen: View {
    @StateObject private var model: TableViewModel

    /// - Parameter tutorial: the tutorial to play at this table (D-150), or nil for a table
    ///   played for chips.
    init(rules: TableRules, audio: AudioEngine, mode: AppVoiceOverMode,
         returnLabel: String = uiLocalized("endgame.return"),
         casinoAudio: CasinoAudio = .riverwood, tutorial: TutorialLaunch? = nil,
         onLeave: @escaping (Int) -> Void) {
        let fastMode = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        // No seed → fresh random cards every hand in production (D-047).
        _model = StateObject(wrappedValue: TableViewModel(seed: BenchLaunch.seed, fastMode: fastMode, audio: audio, mode: mode,
                                                          rules: rules, returnLabel: returnLabel,
                                                          casinoAudio: casinoAudio,
                                                          tutorial: tutorial?.director(for: .texas),
                                                          onDeclineTutorial: tutorial?.onDeclined ?? {},
                                                          onLeave: onLeave))
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ZoneColumn {
                    LeaveTableBar(pending: model.pendingLeave, inATutorial: model.tutorial != nil) { model.requestLeave() }
                        .padding(.horizontal, 2)
                    OpponentBadgesView(state: model.state, names: model.names)
                        .tableZone(.band(height: geometry.size.height * 0.20))
                    // A tutorial's table has the subtitle band above the felt, in the felt's own
                    // zone: it takes its height from the felt, and nothing above or below moves
                    // (D-141). The model's tutorial never changes, so neither does this branch.
                    if let director = model.tutorial {
                        VStack(spacing: 6) {
                            TutorialBand(director: director)
                            TableCenterView(state: model.state, names: model.names)
                        }
                        .tableZone(.filling, shrinks: true)
                    } else {
                        TableCenterView(state: model.state, names: model.names)
                            .tableZone(.filling, shrinks: true)     // the board's cards, with the player's own
                    }
                    ActionBarView(model: model)
                    HeroZoneView(focusReturnToken: model.focusReturnToken, state: model.state)
                        .tableZone(.band(height: geometry.size.height * 0.28), shrinks: true)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                // Trap accessibility inside a modal overlay: when the Raise box
                // (or the end-of-game overlay) is up, the whole table behind it — and
                // the frame around the table (D-118) — is removed from the VoiceOver
                // tree, so swiping can't wander onto background elements and the
                // overlay's own controls are the only things reachable (D-027).
                .behindModal(model.raiseBox != nil || model.outcome != nil)

                if let box = model.raiseBox {
                    ZStack {
                        Color.black.opacity(0.45).ignoresSafeArea()
                            .onTapGesture { model.cancelRaise() }
                            .accessibilityHidden(true)
                        RaiseBoxView(model: model, box: box)
                            // The bench's fast finger (D-137); nothing without its argument.
                            .task {
                                guard let presses = BenchLaunch.raiseBurst else { return }
                                try? await Task.sleep(nanoseconds: 1_500_000_000)
                                for _ in 0..<presses where !Task.isCancelled {
                                    model.raisePlus()
                                    try? await Task.sleep(nanoseconds: 600_000_000)
                                }
                                try? await Task.sleep(nanoseconds: 1_000_000_000)
                                if !Task.isCancelled { model.confirmRaise() }
                            }
                    }
                }

                if let outcome = model.outcome {
                    EndOverlay(outcome: outcome, onReturn: { model.returnToCasino() },
                               returnLabel: model.returnLabel)
                }

                if let director = model.tutorial { TutorialOverlay(director: director) }
            }
        }
        .task { await model.run() }
    }
}

// MARK: - Centre: the table itself (community cards, pot, button)

struct TableCenterView: View {
    let state: TableState
    let names: [Int: String]

    var body: some View {
        ZStack {
            TableFelt(cloth: TablePalette.felt, edge: TablePalette.feltEdge)
                .accessibilityElement()
                .accessibilityIdentifier("table.container")
                .accessibilityLabel(Text(verbatim: uiLocalized("table.a11y")))

            VStack(spacing: 10) {
                buttonIndicator
                board
                pot
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)      // the felt's edge stays clear of what stands on it
        }
    }

    private var buttonIndicator: some View {
        Text(verbatim: buttonText)
            .font(.footnote.weight(.semibold))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(TablePalette.accent)
            .accessibilityIdentifier("table.button")
            .accessibilityLabel(Text(verbatim: buttonA11y))
    }

    private var board: some View {
        HStack(spacing: 6) {
            if state.board.isEmpty {
                Text(verbatim: uiLocalized("board.empty"))
                    .font(.subheadline)
                    .foregroundStyle(TablePalette.secondaryText)
            } else {
                FittedCardRow(faces: state.board.map { .up($0) }, spacing: 6, candidates: [40, 37, 34, 31, 28],
                              axes: [.horizontal, .vertical])
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.25)))
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("table.board")
        .accessibilityLabel(Text(verbatim: boardA11y))
    }

    private var pot: some View {
        Text(verbatim: uiLocalized("pot.label", state.pot))
            .font(.headline.monospacedDigit())
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(TablePalette.primaryText)
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(Capsule().fill(Color.black.opacity(0.4)))
            .overlay(Capsule().strokeBorder(TablePalette.accent.opacity(0.7), lineWidth: 1))
            .accessibilityIdentifier("table.pot")
            .accessibilityLabel(Text(verbatim: uiLocalized("pot.a11y", state.pot)))
    }

    private var buttonText: String {
        guard let id = state.buttonSeatID, let name = names[id] else { return uiLocalized("button.none") }
        return uiLocalized("button.holder", name)
    }
    private var buttonA11y: String {
        guard let id = state.buttonSeatID, let name = names[id] else { return uiLocalized("button.none") }
        return uiLocalized("button.a11y", name)
    }
    private var boardA11y: String {
        state.board.isEmpty ? uiLocalized("board.a11y.empty") : uiLocalized("board.a11y", CardText.spoken(state.board))
    }
}

#if DEBUG
#Preview {
    AppRootView()
}
#endif
