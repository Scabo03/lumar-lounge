// AppRootView.swift
// =====================================================================
// The application root (D-035, generalised D-065): owns the app-level state
// (navigation + wallet) and the app-wide VoiceOver mode, wraps each screen in the
// persistent GameChrome, and drives the per-screen ambient. Navigation is now
// casino-agnostic — Home, a `Casino` lobby, or a `CasinoTable` — and the table screen
// is built from the table's game (Texas / Draw / Omaha).
//
// One shared AudioEngine spans all screens (single audio session, ambient
// continuity). Home/casino ambients fall back to a lounge bed until the dedicated
// files are produced. Navigation plays a (silent-for-now) transition blip.

import SwiftUI
import GameWorld
import Audio

public struct AppRootView: View {
    @StateObject private var app: AppState
    // The standard defaults, except under the bench's `-benchVoiceOverMode` (D-114).
    @StateObject private var voMode = AppVoiceOverMode(store: BenchLaunch.voiceOverModeStore)
    private let audio: AudioEngine

    public init() {
        self.audio = AudioEngine()
        // UI tests launch with -resetWallet for a deterministic fresh balance.
        let store: ChipsStore = ProcessInfo.processInfo.arguments.contains("-resetWallet")
            ? InMemoryChipsStore() : UserDefaultsChipsStore()
        _app = StateObject(wrappedValue: AppState(account: PlayerAccount(store: store)))
    }

    public var body: some View {
        content
            .animation(.easeInOut(duration: 0.25), value: app.screen)
            .onAppear {
                // ⚠️ TEMPORANEO (D-107): start the diagnostic trace once, at launch.
                // The recorder is inert for gameplay (it only writes to a file).
                // A bench run names its trace and records regardless of the flag (D-114).
                if (DebugFlags.diagnostics || BenchLaunch.label != nil) && !Diagnostics.shared.isEnabled {
                    Diagnostics.shared.enable(label: BenchLaunch.label ?? "session")
                }
                Diagnostics.shared.record("nav.screen", ["screen": Self.screenLabel(app.screen)])
                applyAmbient()
            }
            .onChange(of: app.screen) { _, screen in
                // Segments the trace per game: the player stands up (→ casino) then
                // enters the next game (→ table:<id>), which is exactly this transition.
                Diagnostics.shared.record("nav.screen", ["screen": Self.screenLabel(screen)])
                audio.play(SoundCatalog.uiNavigation, category: .ui)   // silent until produced
                applyAmbient()
            }
    }

    /// A stable label for the current screen, so the trace can be split per game.
    private static func screenLabel(_ screen: AppState.Screen) -> String {
        switch screen {
        case .home:                 return "home"
        case let .casino(casino):   return "casino:\(casino.id)"
        case let .table(table):     return "table:\(table.id)"
        case .rules:                return "rules"
        case let .rulesPage(page):  return "rules:\(page.rawValue)"
        }
    }

    @ViewBuilder private var content: some View {
        switch app.screen {
        case .home:
            GameChrome(voMode: voMode, chips: app.chips) {
                HomeView(app: app)
            }
        case let .casino(casino):
            let theme = CasinoTheme.theme(for: casino)
            GameChrome(voMode: voMode, chips: app.chips, leading: backToHome, background: theme.background) {
                CasinoLobbyView(casino: casino, app: app)
            }
        case let .table(table):
            let theme = CasinoTheme.theme(forTable: table.id)
            // A table does not scroll: its text grows up to the largest size that fits the
            // space there is (D-129). The other screens scroll, and take the whole range.
            GeometryReader { space in
                GameChrome(voMode: voMode, background: theme.background,
                           largestText: TableText.largest(in: space.size)) {
                    tableScreen(table)
                        // A fresh session per sit-down — and a fresh one when the player turns
                        // the tutorial down at the offer and the same table starts for chips.
                        .id("\(table.id)|\(app.tableEntry)")
                }
            }
        case let .rules(returningFrom):
            // The Rules section (D-152): outside every casino, so it wears Home's look.
            GameChrome(voMode: voMode, leading: backToHome) {
                RulesIndexView(app: app, returningFrom: returningFrom)
            }
        case let .rulesPage(page):
            GameChrome(voMode: voMode, leading: backToRules) {
                RulesPageView(page: RulesCatalog.page(page), onBack: app.closeRulesPage)
            }
        }
    }

    /// Builds the right game screen for a table, with its casino's return label.
    @ViewBuilder private func tableScreen(_ table: CasinoTable) -> some View {
        let returnLabel = uiLocalized(Casinos.casino(hosting: table.id)?.returnLabelKey ?? "endgame.return")
        // The hosting casino's audio palette — its croupier, register and ambient are an
        // attribute of the CASINO, not the game, so all its tables share one voice (D-067).
        let palette = CasinoAudio.hosting(table: table.id)
        let onLeave: (Int) -> Void = { remaining in app.leaveTable(cashingOut: remaining) }
        // A tutorial at this table (D-150): the croupier's, with the table's own fiches.
        let tutorial: TutorialLaunch? = {
            guard case let .tutorial(offer) = app.tableEntry else { return nil }
            return TutorialLaunch(casinoID: Casinos.casino(hosting: table.id)?.id ?? "riverwood", offer: offer,
                                  onDeclined: { app.declineTutorial(at: table) })
        }()
        switch table.game {
        case let .texas(rules):
            // A tutorial is played at the plain stakes its script names, whichever Texas table
            // the player sat at when the croupier offered it.
            TableScreen(rules: tutorial == nil ? rules : .classic, audio: audio, mode: voMode, returnLabel: returnLabel,
                        casinoAudio: palette, tutorial: tutorial, onLeave: onLeave)
        case let .draw(rules):
            DrawTableScreen(rules: rules, audio: audio, mode: voMode, returnLabel: returnLabel,
                            tutorial: tutorial, onLeave: onLeave)
        case let .omaha(rules):
            OmahaTableScreen(rules: rules, audio: audio, mode: voMode, returnLabel: returnLabel,
                             casinoAudio: palette, tutorial: tutorial, onLeave: onLeave)
        case let .machiavelli(rules):
            MachiavelliTableScreen(rules: rules, audio: audio, mode: voMode, casinoAudio: palette,
                                   returnLabel: returnLabel, tutorial: tutorial, onLeave: onLeave)
        case let .stud(rules):
            StudTableScreen(rules: rules, audio: audio, mode: voMode, returnLabel: returnLabel,
                            casinoAudio: palette, tutorial: tutorial, onLeave: onLeave)
        case let .blackjack(rules):
            BlackjackTableScreen(rules: rules, audio: audio, mode: voMode, returnLabel: returnLabel,
                                 casinoAudio: palette, tutorial: tutorial, onLeave: onLeave)
        case let .roulette(rules):
            RouletteTableScreen(rules: rules, audio: audio, mode: voMode, returnLabel: returnLabel,
                                casinoAudio: palette, onLeave: onLeave)
        }
    }

    private var backToHome: ChromeAction {
        ChromeAction(label: uiLocalized("chrome.back"), systemImage: "chevron.left",
                     identifier: "chrome.back") { app.goHome() }
    }

    private var backToRules: ChromeAction {
        ChromeAction(label: uiLocalized("chrome.back"), systemImage: "chevron.left",
                     identifier: "chrome.back") { app.closeRulesPage() }
    }

    // MARK: - Ambient per screen (D-035/D-066)

    private func applyAmbient() {
        switch app.screen {
        case .home, .rules, .rulesPage:
            // The Rules section is read outside the casinos: Home's bed goes on under it.
            audio.crossfadeAmbient(to: bed(SoundCatalog.ambHomeNeutral, SoundCatalog.ambLoungeCalm1), duration: 1.0)
            audio.setAmbientScale(0.6, duration: 1.0)   // discreet, we're outside the casinos
        case let .casino(casino):
            audio.crossfadeAmbient(to: casinoBed(casino), duration: 1.0)
            audio.setAmbientScale(1.0, duration: 1.0)
        case .table:
            // The table's audio director takes over the ambient on sessionBegan.
            break
        }
    }

    /// A casino lobby's calm bed, falling back to a lounge bed until the dedicated file
    /// is produced (D-035/D-066). The Skypool gets its cool urban bed.
    private func casinoBed(_ casino: Casino) -> SoundID {
        switch casino.id {
        case "skypool":    return bed(SoundCatalog.ambSkypoolCalm1, SoundCatalog.ambLoungeCalm2)
        case "clocktower": return bed(SoundCatalog.ambClocktowerCalm1, SoundCatalog.ambLoungeCalm2)
        default:           return bed(SoundCatalog.ambRiverwoodCalm1, SoundCatalog.ambLoungeCalm2)
        }
    }

    /// The preferred bed if its file exists, else a lounge fallback (D-035).
    private func bed(_ preferred: SoundID, _ fallback: SoundID) -> SoundID {
        audio.isAvailable(preferred) ? preferred : fallback
    }
}
