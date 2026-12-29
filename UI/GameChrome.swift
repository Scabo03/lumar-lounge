// GameChrome.swift
// =====================================================================
// The persistent app chrome (D-033/D-035): a reusable shell around any main screen
// with a top bar (an optional LEADING action — back / leave table — on the left, a
// permanent Settings button on the right), an optional CHIPS balance row, and the
// Settings sheet. Every screen (Home, Riverwood, Table) is wrapped in it, so the
// settings button and wallet are consistent everywhere.

import SwiftUI
import GameWorld
import Audio

/// A labelled action for the chrome's leading slot (back, leave table, …).
public struct ChromeAction {
    let label: String
    let systemImage: String
    let identifier: String
    let action: () -> Void
    public init(label: String, systemImage: String, identifier: String, action: @escaping () -> Void) {
        self.label = label; self.systemImage = systemImage; self.identifier = identifier; self.action = action
    }
}

public struct GameChrome<Content: View>: View {
    @ObservedObject var voMode: AppVoiceOverMode
    /// The chips balance to show under the bar (nil at the table, where fiches show).
    let chips: Int?
    let leading: ChromeAction?
    /// The full-screen backdrop — themed per casino so each place has its own surround
    /// (D-066). Defaults to the app's dark base (Home / Riverwood, unchanged).
    let background: Color
    /// How far the text may grow in here, or nil for the whole range (D-129). The Settings
    /// sheet is not in here: it scrolls, and always takes the player's own size.
    let largestText: DynamicTypeSize?
    @State private var showingSettings = false
    /// The screen inside has a modal overlay up: the frame is behind it too (D-118).
    @State private var modalIsOpen = false
    private let content: Content

    public init(voMode: AppVoiceOverMode, chips: Int? = nil, leading: ChromeAction? = nil,
                background: Color = Color(red: 0.05, green: 0.06, blue: 0.08),   // = TablePalette.background
                largestText: DynamicTypeSize? = nil,
                @ViewBuilder content: () -> Content) {
        self.voMode = voMode
        self.chips = chips
        self.leading = leading
        self.background = background
        self.largestText = largestText
        self.content = content()
    }

    public var body: some View {
        ZStack(alignment: .top) {
            background.ignoresSafeArea()
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    topBar
                    if let chips { chipsBar(chips) }
                }
                // Behind an open box the frame is as unreachable as the table (D-118).
                .accessibilityHidden(modalIsOpen)
                content
            }
            .textGrows(upTo: largestText)
        }
        .onPreferenceChange(ModalIsOpenKey.self) { modalIsOpen = $0 }
        .sheet(isPresented: $showingSettings) { SettingsView(voMode: voMode) }
    }

    private var topBar: some View {
        HStack {
            if let leading {
                Button(action: leading.action) {
                    Label(leading.label, systemImage: leading.systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(TablePalette.primaryText)
                        .padding(.horizontal, 10).frame(height: 44)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                }
                .accessibilityIdentifier(leading.identifier)
            } else {
                Spacer().frame(width: 1)
            }
            Spacer()
            // ⚠️ TEMPORANEO (D-050): visible badge whenever free-play test mode is on.
            if DebugFlags.freePlay { freePlayBadge }
            // ⚠️ TEMPORANEO (D-107): recording indicator while the diagnostic trace is on.
            if DebugFlags.diagnostics && Diagnostics.shared.isEnabled { diagnosticsBadge }
            Button { showingSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title2)
                    .foregroundStyle(TablePalette.primaryText)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.12))
                        .overlay(Circle().strokeBorder(TablePalette.accent.opacity(0.8), lineWidth: 1)))
            }
            .accessibilityIdentifier("settings.button")
            .accessibilityLabel(Text(uiLocalized("settings.button.a11y")))
            .accessibilityHint(Text(uiLocalized("settings.button.hint")))
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    /// ⚠️ TEMPORANEO (D-050): the free-play indicator. Non-invasive, high-contrast,
    /// and VoiceOver-announceable ("Modalità test gioco libero attiva").
    private var freePlayBadge: some View {
        Text(verbatim: uiLocalized("debug.freeplay.badge"))
            .finePrint(.heavy)
            .lineLimit(1).minimumScaleFactor(0.6)     // a temporary badge takes no height from a table (D-129)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(Color.orange))
            .foregroundStyle(.black)
            .accessibilityElement()
            .accessibilityIdentifier("debug.freeplay.badge")
            .accessibilityLabel(Text(uiLocalized("debug.freeplay.a11y")))
    }

    /// ⚠️ TEMPORANEO (D-107): the diagnostic-recording indicator. Passive — it never
    /// speaks or plays; it only signals that a trace is being written.
    private var diagnosticsBadge: some View {
        Text(verbatim: uiLocalized("debug.diagnostics.badge"))
            .finePrint(.heavy)
            .lineLimit(1).minimumScaleFactor(0.6)     // a temporary badge takes no height from a table (D-129)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(Color.red))
            .foregroundStyle(.white)
            .accessibilityElement()
            .accessibilityIdentifier("debug.diagnostics.badge")
            .accessibilityLabel(Text(uiLocalized("debug.diagnostics.a11y")))
    }

    private func chipsBar(_ chips: Int) -> some View {
        HStack {
            Text(verbatim: uiLocalized("chrome.chips", chips))
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(TablePalette.accent)
                .accessibilityIdentifier("chrome.chips")
                .accessibilityLabel(Text(verbatim: uiLocalized("chrome.chips.a11y", chips)))
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.top, 2)
    }
}

// MARK: - Settings screen (reusable; grows with future options)

struct SettingsView: View {
    @ObservedObject var voMode: AppVoiceOverMode
    @Environment(\.dismiss) private var dismiss
    /// ⚠️ TEMPORANEO (D-107): mirrors the recorder so the toggle can stop it.
    @State private var recording = Diagnostics.shared.isEnabled
    /// ⚠️ TEMPORANEO (D-147, D-150): the tutorials' trial controls.
    @State private var croupierYields = TutorialProgress.shared.yieldsToCursor
    @State private var offersForgotten = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(uiLocalized("settings.vomode.label"), isOn: $voMode.isEnabled)
                        .accessibilityIdentifier("settings.vomode.switch")
                        .accessibilityLabel(Text(uiLocalized("settings.vomode.a11y")))
                        .accessibilityHint(Text(uiLocalized("settings.vomode.hint")))
                        .voiceOverFocusLanding()   // land VoiceOver on the first setting (D-057)
                } footer: {
                    Text(uiLocalized("settings.vomode.desc") + "\n\n" + uiLocalized("settings.vomode.footer"))
                }

                // ⚠️ TEMPORANEO (D-107): the diagnostic-recording controls. Shown only
                // in the recording build; lets the player stop the trace and export it
                // (Finder file sharing is the primary path, this is an accessible backup).
                if DebugFlags.diagnostics {
                    Section {
                        Toggle(uiLocalized("settings.diagnostics.label"), isOn: $recording)
                            .accessibilityIdentifier("settings.diagnostics.switch")
                            .accessibilityLabel(Text(uiLocalized("settings.diagnostics.a11y")))
                            .onChange(of: recording) { _, on in
                                if on { Diagnostics.shared.enable(label: "recording") }
                                else { Diagnostics.shared.disable() }
                            }
                        if let url = Diagnostics.shared.currentFileURL {
                            ShareLink(item: url) {
                                Text(uiLocalized("settings.diagnostics.export"))
                            }
                            .accessibilityIdentifier("settings.diagnostics.export")
                            .accessibilityLabel(Text(uiLocalized("settings.diagnostics.export.a11y")))
                        }
                    } footer: {
                        Text(uiLocalized("settings.diagnostics.footer"))
                    }
                }

                // ⚠️ TEMPORANEO (D-147, D-150): the tutorials' trial controls, next to the other
                // trial flags. The switch lets the two answers to "what does the croupier do
                // if I swipe while he speaks" be heard on the same phone; the button brings
                // back the offer of the first time.
                if DebugFlags.tutorialTrials {
                    Section {
                        Toggle(uiLocalized("settings.tutorial.yields.label"), isOn: $croupierYields)
                            .accessibilityIdentifier("settings.tutorial.yields.switch")
                            .accessibilityLabel(Text(uiLocalized("settings.tutorial.yields.a11y")))
                            .onChange(of: croupierYields) { _, on in TutorialProgress.shared.yieldsToCursor = on }
                        Button(uiLocalized(offersForgotten ? "settings.tutorial.reoffer.done" : "settings.tutorial.reoffer")) {
                            TutorialProgress.shared.forgetOffers(at: Casinos.all.map(\.id))
                            offersForgotten = true
                        }
                        .accessibilityIdentifier("settings.tutorial.reoffer")
                    } header: {
                        Text(uiLocalized("settings.tutorial.header"))
                    } footer: {
                        Text(uiLocalized("settings.tutorial.footer"))
                    }
                }
            }
            .navigationTitle(Text(uiLocalized("settings.title")))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(uiLocalized("settings.done")) { dismiss() }
                        .accessibilityIdentifier("settings.done")
                }
            }
        }
    }
}
