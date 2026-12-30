// CasinoLobbyView.swift
// =====================================================================
// The generic casino lobby (D-065): ONE screen that renders any `Casino` and lists
// its tables. It replaced the hardcoded RiverwoodView when the Skypool arrived, so a
// new casino is a data change (a `Casino` in the registry) rather than a copied
// screen. Themed per casino (D-066): the Riverwood is warm serif on green, the
// Skypool cool sans on slate.
//
// A row is enterable only if the player can cover the buy-in — the sole economic
// barrier (D-065); otherwise it is visible but disabled and VoiceOver says so. Table
// ids double as accessibility identifiers, preserving the Riverwood's existing ones.

import SwiftUI
import GameWorld

struct CasinoLobbyView: View {
    let casino: Casino
    @ObservedObject var app: AppState

    private var theme: CasinoTheme { CasinoTheme.theme(for: casino) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: casino.displayName)
                        .font(.system(size: 34, weight: .bold, design: theme.titleDesign))
                        .foregroundStyle(theme.primaryText)
                        .accessibilityIdentifier("\(casino.id).title")
                        .accessibilityAddTraits(.isHeader)
                        // Visible name stays English; VoiceOver reads the ear-verified
                        // spoken name (D-060) — this is also the focus-landing element.
                        .accessibilityLabel(Text(verbatim: casino.spokenNameKey.map(uiLocalized) ?? casino.displayName))
                        .voiceOverFocusLanding()   // land VoiceOver here on entry (D-057)
                    Text(verbatim: uiLocalized(casino.taglineKey))
                        .font(.callout).italic()
                        .foregroundStyle(theme.secondaryText)
                }
                .padding(.top, 8)

                Text(verbatim: uiLocalized("riverwood.tables.header"))
                    .font(.headline).foregroundStyle(theme.secondaryText)
                    .accessibilityAddTraits(.isHeader)

                ForEach(casino.tables) { table in
                    tableRow(table)
                }

                // The tutorials of this casino (D-150), under its tables: one row per game that
                // has one. A casino with none has no section at all — it is data, so nothing
                // here comes and goes while the lobby is on screen.
                if !casino.tutorials.isEmpty {
                    Text(verbatim: uiLocalized("tutorial.section.header"))
                        .font(.headline).foregroundStyle(theme.secondaryText)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("\(casino.id).tutorials.header")
                        .padding(.top, 8)
                    ForEach(casino.tutorials) { tutorial in
                        tutorialRow(tutorial)
                    }
                }
            }
            .padding(.horizontal, 18).padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func tableRow(_ table: CasinoTable) -> some View {
        let title = uiLocalized(table.titleKey)
        let styleName = uiLocalized(table.subtitleKey)
        let buyIn = table.buyIn
        let freeSeats = 1
        let affordable = app.canAfford(buyIn)
        return Button {
            // The first time at a game with a tutorial the croupier offers it (D-150).
            if affordable { app.enter(table) }
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "\(title) — \(styleName)")
                        .font(.system(.title3, design: theme.titleDesign).weight(.semibold))
                        .foregroundStyle(affordable ? theme.primaryText : TablePalette.foldedDim)
                    Text(verbatim: uiLocalized("table.row.info", buyIn, freeSeats))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                Image(systemName: affordable ? "chevron.right" : "lock.fill")
                    .foregroundStyle(affordable ? theme.accent : TablePalette.foldedDim)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(theme.panel.opacity(affordable ? 0.55 : 0.28))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(theme.panelEdge.opacity(affordable ? 0.7 : 0.25), lineWidth: 1))
            )
        }
        .disabled(!affordable)
        .accessibilityIdentifier(table.id)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: affordable
            ? uiLocalized("table.row.a11y", title, styleName, buyIn, freeSeats)
            : uiLocalized("table.row.a11y.locked", title, styleName, buyIn)))
    }

    /// One tutorial: the game it teaches, that the fiches are not the player's, and whether
    /// it has been done already. Always open: it costs nothing.
    private func tutorialRow(_ tutorial: CasinoTutorial) -> some View {
        let table = casino.tables.first { $0.id == tutorial.tableID }
        let title = uiLocalized(table?.titleKey ?? "tutorial.section.header")
        let done = app.tutorialIsDone(tutorial, at: casino)
        return Button {
            app.openTutorial(tutorial)
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: uiLocalized(narrated("tutorial.row.title"), title))
                        .font(.system(.title3, design: theme.titleDesign).weight(.semibold))
                        .foregroundStyle(theme.primaryText)
                    Text(verbatim: uiLocalized(own(done ? "tutorial.row.info.done" : "tutorial.row.info", tutorial)))
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                Image(systemName: done ? "checkmark.circle" : "graduationcap")
                    .foregroundStyle(theme.accent)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(theme.panel.opacity(0.55))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(theme.panelEdge.opacity(0.7), lineWidth: 1))
            )
        }
        .accessibilityIdentifier(tutorial.id)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: uiLocalized(own(done ? "tutorial.row.a11y.done" : "tutorial.row.a11y", tutorial), title)))
    }

    /// The key a tutorial's row is written with: the game's own where it has one — the
    /// Machiavelli has no fiches to speak of — and the casino's otherwise.
    private func own(_ key: String, _ tutorial: CasinoTutorial) -> String {
        let game = "\(key).\(tutorial.game)"
        return uiLocalized(game) == game ? narrated(key) : game
    }

    /// The key that names who tells this casino's tutorials — a croupier at the Skypool, the
    /// keeper at the ClockTower — where the casino has one of its own; the common key otherwise.
    private func narrated(_ key: String) -> String { TutorialNarrator.key(key, casinoID: casino.id) }
}
