// OmahaTableView.swift
// =====================================================================
// The playable Skypool Omaha Pot Limit table (D-066): a layered screen, sibling of the
// Texas and Draw tables, but for Omaha. The human is the protagonist at the bottom
// with FOUR face-up hole cards; the bots are badges at the top; the centre shows the
// five community cards, the pot, the button, the "Pot Limit" tag and a stakes-up
// banner. The human's raise uses a Pot-Limit-aware box (see OmahaActionBarView).
//
// A pure listener + input forwarder: it renders `OmahaTableViewModel.state` and sends
// taps to the model, which forwards them to the HumanOmahaActionProvider. Accessibility
// is first-class (D-016/D-027/D-057). The centre uses the Skypool's cool marble palette
// — the speciality table's signature look.

import SwiftUI
import GameEngine
import GameWorld
import Audio

/// The Skypool's cool "Marble" look for the Omaha table centre (D-066).
enum MarblePalette {
    static let felt = Color(red: 0.12, green: 0.20, blue: 0.27)      // cool marble slate
    static let feltEdge = Color(red: 0.62, green: 0.80, blue: 0.90)  // pale water edge
    static let accent = Color(red: 0.55, green: 0.82, blue: 0.95)    // cyan/water accent
}

/// The playable Omaha table screen, opened from the Skypool's "Marble" table with a
/// cash-out callback (D-036). Wrapped in GameChrome by the app root.
struct OmahaTableScreen: View {
    @StateObject private var model: OmahaTableViewModel

    /// - Parameter tutorial: the tutorial to play at this table (D-158), or nil for a table
    ///   played for chips.
    init(rules: OmahaTableRules, audio: AudioEngine, mode: AppVoiceOverMode,
         returnLabel: String = uiLocalized("endgame.return.skypool"),
         casinoAudio: CasinoAudio = .skypool, tutorial: TutorialLaunch? = nil,
         onLeave: @escaping (Int) -> Void) {
        let fastMode = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        // No seed → fresh random cards every hand in production (D-047).
        _model = StateObject(wrappedValue: OmahaTableViewModel(seed: BenchLaunch.seed, fastMode: fastMode, audio: audio, mode: mode,
                                                               rules: rules, returnLabel: returnLabel,
                                                               casinoAudio: casinoAudio,
                                                               tutorial: tutorial?.director(for: .omaha),
                                                               onDeclineTutorial: tutorial?.onDeclined ?? {},
                                                               onLeave: onLeave))
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ZoneColumn {
                    LeaveTableBar(pending: model.pendingLeave, accent: MarblePalette.accent,
                                  inATutorial: model.tutorial != nil) { model.requestLeave() }
                        .padding(.horizontal, 2)
                    OmahaOpponentBadgesView(state: model.state, names: model.names)
                        .tableZone(.band(height: geometry.size.height * 0.20))
                    // A tutorial's table has the subtitle band above the felt, in the felt's own
                    // zone: it takes its height from the felt, and nothing above or below moves
                    // (D-141). The model's tutorial never changes, so neither does this branch.
                    if let director = model.tutorial {
                        VStack(spacing: 6) {
                            TutorialBand(director: director)
                            OmahaTableCenterView(state: model.state, names: model.names)
                        }
                        .tableZone(.filling, shrinks: true)
                    } else {
                        OmahaTableCenterView(state: model.state, names: model.names)
                            .tableZone(.filling, shrinks: true)     // the board's cards, with the player's own
                    }
                    OmahaActionBarView(model: model)
                    OmahaHeroZoneView(focusReturnToken: model.focusReturnToken, state: model.state)
                        .tableZone(.band(height: geometry.size.height * 0.30), shrinks: true)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .behindModal(model.raiseBox != nil || model.outcome != nil)

                if let box = model.raiseBox {
                    ZStack {
                        Color.black.opacity(0.5).ignoresSafeArea()
                            .onTapGesture { model.cancelRaise() }
                            .accessibilityHidden(true)
                        OmahaRaiseBoxView(model: model, box: box)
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

// MARK: - Centre: community cards, pot, button, Pot-Limit tag

struct OmahaTableCenterView: View {
    let state: OmahaTableState
    let names: [Int: String]

    var body: some View {
        ZStack {
            TableFelt(cloth: MarblePalette.felt, edge: MarblePalette.feltEdge)
                .accessibilityElement()
                .accessibilityIdentifier("omahatable.container")
                .accessibilityLabel(Text(verbatim: uiLocalized("omaha.table.a11y")))

            VStack(spacing: 8) {
                potLimitTag
                buttonIndicator
                board
                pot
                if state.escalated { stakesBanner }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)      // the felt's edge stays clear of what stands on it
        }
    }

    private var potLimitTag: some View {
        Text(verbatim: uiLocalized("omaha.potlimit.tag"))
            .finePrint(.heavy)
            .padding(.horizontal, 8).padding(.vertical, 2)
            .background(Capsule().fill(MarblePalette.accent.opacity(0.25)))
            .foregroundStyle(MarblePalette.accent)
            .accessibilityHidden(true)   // the table label already says "Pot Limit"
    }

    private var buttonIndicator: some View {
        Text(verbatim: buttonText)
            .font(.footnote.weight(.semibold))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(MarblePalette.accent)
            .accessibilityIdentifier("omahatable.button")
            .accessibilityLabel(Text(verbatim: buttonA11y))
    }

    private var board: some View {
        HStack(spacing: 6) {
            if state.board.isEmpty {
                Text(verbatim: uiLocalized("board.empty"))
                    .font(.subheadline).foregroundStyle(TablePalette.secondaryText)
            } else {
                FittedCardRow(faces: state.board.map { .up($0) }, spacing: 6, candidates: [40, 37, 34, 31, 28],
                              axes: [.horizontal, .vertical])
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.25)))
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("omahatable.board")
        .accessibilityLabel(Text(verbatim: boardA11y))
    }

    private var pot: some View {
        Text(verbatim: uiLocalized("pot.label", state.pot))
            .font(.headline.monospacedDigit())
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(TablePalette.primaryText)
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(Capsule().fill(Color.black.opacity(0.4)))
            .overlay(Capsule().strokeBorder(MarblePalette.accent.opacity(0.7), lineWidth: 1))
            .accessibilityIdentifier("omahatable.pot")
            .accessibilityLabel(Text(verbatim: uiLocalized("pot.a11y", state.pot)))
    }

    private var stakesBanner: some View {
        Text(verbatim: uiLocalized("omaha.stakes.banner"))
            .font(.caption.weight(.heavy)).foregroundStyle(.black)
            .padding(.horizontal, 12).padding(.vertical, 4)
            .background(Capsule().fill(MarblePalette.accent))
            .accessibilityIdentifier("omahatable.stakes")
            .accessibilityLabel(Text(verbatim: uiLocalized("omaha.stakes.a11y", state.smallBlind, state.bigBlind)))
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

// MARK: - Top band: opponents

struct OmahaOpponentBadgesView: View {
    let state: OmahaTableState
    let names: [Int: String]
    @ScaledMetric(relativeTo: .subheadline) private var narrowest = TableText.narrowestBadge

    var body: some View {
        WrappingRow(minItemWidth: narrowest, alignment: .top) {
            ForEach(state.opponents, id: \.id) { seat in badge(for: seat) }
        }
        .frame(maxWidth: .infinity)
    }

    private func badge(for seat: OmahaSeatPresentation) -> some View {
        let isActive = state.activeSeatID == seat.id
        return VStack(spacing: 3) {
            Text(verbatim: names[seat.id] ?? "")
                .font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.45)
                .foregroundStyle(seat.isBusted ? TablePalette.foldedDim : TablePalette.primaryText)
            Text(verbatim: uiLocalized("seat.chips", seat.chips))
                .font(.caption.monospacedDigit()).foregroundStyle(TablePalette.secondaryText)
                .lineLimit(1).minimumScaleFactor(0.6)
            statusLine(seat)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8).padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(isActive ? 0.5 : 0.28))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isActive ? MarblePalette.accent : Color.white.opacity(0.12),
                                  lineWidth: isActive ? 2.5 : 1)))
        .opacity(seat.isFolded && !seat.isBusted ? 0.5 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: summary(seat, isActive: isActive)))
        .accessibilityIdentifier("opponent.\(seat.id)")
    }

    private func statusLine(_ seat: OmahaSeatPresentation) -> some View {
        PillRow {
            if seat.isButton { pill(uiLocalized("badge.button"), MarblePalette.accent, .black) }
            if seat.isBusted { pill(uiLocalized("badge.busted"), TablePalette.foldedDim, .black) }
            else if seat.isAllIn { pill(uiLocalized("badge.allIn"), TablePalette.redSuit, .white) }
            else if seat.isFolded { pill(uiLocalized("badge.folded"), Color.white.opacity(0.25), .white) }
        }
    }

    private func pill(_ text: String, _ background: Color, _ foreground: Color) -> some View {
        Text(verbatim: text).finePrint(.bold)
            .lineLimit(1).minimumScaleFactor(0.6)
            .padding(.horizontal, 5).padding(.vertical, 2)
            .background(Capsule().fill(background)).foregroundStyle(foreground)
    }

    private func summary(_ seat: OmahaSeatPresentation, isActive: Bool) -> String {
        var parts = [uiLocalized("seat.a11y.base", names[seat.id] ?? "", seat.chips)]
        if isActive { parts.append(uiLocalized("seat.a11y.acting")) }
        if seat.isButton { parts.append(uiLocalized("seat.a11y.button")) }
        if seat.isBusted { parts.append(uiLocalized("seat.a11y.busted")) }
        else if seat.isAllIn { parts.append(uiLocalized("seat.a11y.allIn")) }
        else if seat.isFolded { parts.append(uiLocalized("seat.a11y.folded")) }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Bottom band: the human's four hole cards + stack

struct OmahaHeroZoneView: View {
    /// Bumped by the view model when a modal box closes, so this zone can take
    /// VoiceOver focus back from the vanished button (D-092).
    var focusReturnToken: Int = 0
    let state: OmahaTableState

    private var heroSeat: OmahaSeatPresentation? {
        state.heroSeatID.flatMap { id in state.seats.first { $0.id == id } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HeroHeader(chips: heroSeat?.chips ?? 0, accent: MarblePalette.accent)
                .layoutPriority(1)      // the texts take what they need, the cards the rest (D-129)
            cards
        }
        // A container of its own, so the order declared inside it stays inside it (D-129).
        // It is not an element, and has no name.
        .accessibilityElement(children: .contain)
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.black.opacity(0.4))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(MarblePalette.accent.opacity(0.6), lineWidth: 1.5)))
    }

    /// ONE element, dealt or not (D-121): the cards and the dash that stands in for them
    /// are drawn inside it, and only its label changes. They used to be two elements that
    /// replaced each other at every deal and every fold — and an element that appears
    /// while VoiceOver is landing next to it can take the cursor, while one that vanishes
    /// loses it. After a raise this is exactly where the cursor is.
    private var cards: some View {
        let hole = state.heroCards.flatMap { $0.count == 4 ? $0 : nil }
        return HStack(spacing: 0) { HandCardRow(cards: hole, card: CGSize(width: 52, height: 74)) }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("hero.cards")
        .accessibilitySortPriority(HeroHeader.cardsPriority)
        // Focus comes home here when a modal box closes (D-092): the button the player
        // pressed no longer exists, and this zone was never removed from the tree, so
        // nothing else would re-fire. It says where it is, not the whole hand (D-122).
        .voiceOverHomecoming(onChangeOf: focusReturnToken, saying: uiLocalized("hero.cards.home.a11y"),
                             label: // Grouped BY SUIT so the player hears suitedness without drowning (D-066).
                             hole.map { uiLocalized("omaha.hero.cards.a11y", OmahaSpeechMap.omahaHoleSpoken($0)) }
                                ?? uiLocalized("omaha.nocards.a11y"))
    }
}

#if DEBUG
#Preview {
    AppRootView()
}
#endif
