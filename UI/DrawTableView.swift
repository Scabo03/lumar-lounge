// DrawTableView.swift
// =====================================================================
// The playable Five-Card Draw table (D-044): a layered screen coherent with the
// Texas table but for draw poker. The human is the protagonist at the bottom with
// FIVE face-up cards; the bots are badges at the top; the centre shows the pot, the
// progressive carried pot, the button and the current phase. During the draw a
// dedicated modal box (`DrawBoxView`) opens for the human's card exchange.
//
// A pure listener + input forwarder: it renders `DrawTableViewModel.state` and
// sends taps to the model, which forwards them to the HumanDrawActionProvider.
// Accessibility is first-class (D-016/D-027).

import SwiftUI
import GameEngine
import GameWorld
import Audio

/// The playable draw table screen, opened from the Riverwood's "Sala Whiskey"
/// with a cash-out callback (D-036). Wrapped in GameChrome by the app root.
struct DrawTableScreen: View {
    @StateObject private var model: DrawTableViewModel

    /// - Parameter tutorial: the tutorial to play at this table (D-150), or nil for a table
    ///   played for chips.
    init(rules: DrawTableRules, audio: AudioEngine, mode: AppVoiceOverMode,
         returnLabel: String = uiLocalized("endgame.return"), tutorial: TutorialLaunch? = nil,
         onLeave: @escaping (Int) -> Void) {
        let fastMode = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        // No seed → fresh random cards every deal in production (D-047).
        _model = StateObject(wrappedValue: DrawTableViewModel(seed: BenchLaunch.seed, fastMode: fastMode, audio: audio, mode: mode,
                                                              rules: rules, returnLabel: returnLabel,
                                                              tutorial: tutorial?.director(for: .draw),
                                                              onDeclineTutorial: tutorial?.onDeclined ?? {},
                                                              onLeave: onLeave))
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ZoneColumn {
                    LeaveTableBar(pending: model.pendingLeave, inATutorial: model.tutorial != nil) { model.requestLeave() }
                        .padding(.horizontal, 2)
                    DrawOpponentBadgesView(state: model.state, names: model.names)
                        .tableZone(.band(height: geometry.size.height * 0.20))
                    // A tutorial's table has the subtitle band above the felt, in the felt's own
                    // zone (D-141). The model's tutorial never changes, so neither does this branch.
                    if let director = model.tutorial {
                        VStack(spacing: 6) {
                            TutorialBand(director: director)
                            DrawTableCenterView(state: model.state, names: model.names)
                        }
                        .tableZone(.filling)
                    } else {
                        DrawTableCenterView(state: model.state, names: model.names)
                            .tableZone(.filling)
                    }
                    DrawActionBarView(model: model)
                    DrawHeroZoneView(focusReturnToken: model.focusReturnToken, state: model.state)
                        .tableZone(.band(height: geometry.size.height * 0.30), shrinks: true)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .behindModal(model.drawBox != nil || model.outcome != nil)

                if let box = model.drawBox {
                    ZStack {
                        Color.black.opacity(0.55).ignoresSafeArea()
                            .accessibilityHidden(true)
                        DrawBoxView(model: model, box: box, room: geometry.size.width)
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

// MARK: - Centre: pot, progressive pot, button, phase

struct DrawTableCenterView: View {
    let state: DrawTableState
    let names: [Int: String]

    var body: some View {
        ZStack {
            TableFelt(cloth: TablePalette.felt, edge: TablePalette.feltEdge)
                .accessibilityElement()
                .accessibilityIdentifier("drawtable.container")
                .accessibilityLabel(Text(verbatim: uiLocalized("draw.table.a11y")))

            VStack(spacing: 10) {
                phaseIndicator
                buttonIndicator
                potView
                if state.decisive { decisiveBanner }
                if state.passedIn { passedBanner }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)      // the felt's edge stays clear of what stands on it
        }
    }

    private var phaseIndicator: some View {
        Text(verbatim: phaseText)
            .font(.footnote.weight(.semibold))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(TablePalette.secondaryText)
            .accessibilityIdentifier("drawtable.phase")
            .accessibilityLabel(Text(verbatim: phaseText))
    }

    private var buttonIndicator: some View {
        Text(verbatim: buttonText)
            .font(.footnote.weight(.semibold))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(TablePalette.accent)
            .accessibilityIdentifier("drawtable.button")
            .accessibilityLabel(Text(verbatim: buttonA11y))
    }

    private var potView: some View {
        VStack(spacing: 2) {
            Text(verbatim: uiLocalized("pot.label", state.pot))
                .font(.headline.monospacedDigit())
                .foregroundStyle(TablePalette.primaryText)
            if state.ante > 0 {
                Text(verbatim: uiLocalized("draw.ante.label", state.ante))
                    .finePrint(digits: true)
                    .foregroundStyle(TablePalette.secondaryText)
                    .accessibilityIdentifier("drawtable.ante")
            }
            if state.carriedPot > 0 {
                Text(verbatim: uiLocalized("draw.pot.carried", state.carriedPot))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(TablePalette.accent)
                    .accessibilityIdentifier("drawtable.carried")
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .padding(.horizontal, 14).padding(.vertical, 6)
        .background(Capsule().fill(Color.black.opacity(0.4)))
        .overlay(Capsule().strokeBorder(TablePalette.accent.opacity(0.7), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("drawtable.pot")
        .accessibilityLabel(Text(verbatim: potA11y))
    }

    private var decisiveBanner: some View {
        Text(verbatim: uiLocalized("draw.decisive.banner"))
            .font(.caption.weight(.heavy))
            .foregroundStyle(.black)
            .padding(.horizontal, 12).padding(.vertical, 4)
            .background(Capsule().fill(TablePalette.redSuit).overlay(Capsule().fill(Color.orange.opacity(0.9))))
            .accessibilityIdentifier("drawtable.decisive")
            .accessibilityLabel(Text(verbatim: uiLocalized("draw.decisive.a11y")))
    }

    private var passedBanner: some View {
        Text(verbatim: uiLocalized("draw.passedin.banner"))
            .font(.caption.weight(.bold))
            .foregroundStyle(TablePalette.accent)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(Capsule().fill(Color.black.opacity(0.5)))
            .accessibilityIdentifier("drawtable.passedin")
    }

    private var phaseText: String {
        switch state.phase {
        case .idle, .finished: return ""
        case .firstBet: return uiLocalized("draw.phase.firstbet")
        case .draw: return uiLocalized("draw.phase.draw")
        case .secondBet: return uiLocalized("draw.phase.secondbet")
        }
    }
    private var buttonText: String {
        guard let id = state.buttonSeatID, let name = names[id] else { return uiLocalized("button.none") }
        return uiLocalized("button.holder", name)
    }
    private var buttonA11y: String {
        guard let id = state.buttonSeatID, let name = names[id] else { return uiLocalized("button.none") }
        return uiLocalized("button.a11y", name)
    }
    private var potA11y: String {
        let base = state.carriedPot > 0
            ? uiLocalized("draw.pot.a11y.carried", state.pot, state.carriedPot)
            : uiLocalized("pot.a11y", state.pot)
        return state.ante > 0 ? base + ", " + uiLocalized("draw.ante.a11y", state.ante) : base
    }
}

// MARK: - Top band: opponents

struct DrawOpponentBadgesView: View {
    let state: DrawTableState
    let names: [Int: String]
    @ScaledMetric(relativeTo: .subheadline) private var narrowest = TableText.narrowestBadge

    var body: some View {
        WrappingRow(minItemWidth: narrowest, alignment: .top) {
            ForEach(state.opponents, id: \.id) { seat in badge(for: seat) }
        }
        .frame(maxWidth: .infinity)
    }

    private func badge(for seat: DrawSeatPresentation) -> some View {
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
                    .strokeBorder(isActive ? TablePalette.accent : Color.white.opacity(0.12),
                                  lineWidth: isActive ? 2.5 : 1)))
        .opacity(seat.isFolded && !seat.isBusted ? 0.5 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: summary(seat, isActive: isActive)))
        .accessibilityIdentifier("opponent.\(seat.id)")
    }

    private func statusLine(_ seat: DrawSeatPresentation) -> some View {
        PillRow {
            if seat.isButton { pill(uiLocalized("badge.button"), TablePalette.accent, .black) }
            if seat.isOpener { pill(uiLocalized("draw.badge.opener"), TablePalette.accent.opacity(0.9), .black) }
            if let d = seat.discardCount { pill(uiLocalized("draw.badge.drew", d), .white.opacity(0.85), .black) }
            if seat.isDisqualified { pill(uiLocalized("draw.badge.disqualified"), TablePalette.redSuit, .white) }
            else if seat.isBusted { pill(uiLocalized("badge.busted"), TablePalette.foldedDim, .black) }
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

    private func summary(_ seat: DrawSeatPresentation, isActive: Bool) -> String {
        var parts = [uiLocalized("seat.a11y.base", names[seat.id] ?? "", seat.chips)]
        // THE GAME-SPECIFIC READ FIRST (D-083, mild form of the Stud defect): at a
        // draw table what a player wants from an opponent badge is how many cards it
        // exchanged and whether it opened — so those come immediately after the name,
        // ahead of position and status. Not split into its own element as in Stud:
        // this is read about once per hand (and is announced live when it happens),
        // not many times per hand, so a separate swipe stop would be clutter.
        if seat.isOpener { parts.append(uiLocalized("draw.a11y.opener")) }
        if let d = seat.discardCount {
            parts.append(d == 0 ? uiLocalized("draw.a11y.standpat") : uiLocalized("draw.a11y.drew", d))
        }
        if isActive { parts.append(uiLocalized("seat.a11y.acting")) }
        if seat.isButton { parts.append(uiLocalized("seat.a11y.button")) }
        if seat.isDisqualified { parts.append(uiLocalized("draw.a11y.disqualified")) }
        else if seat.isBusted { parts.append(uiLocalized("seat.a11y.busted")) }
        else if seat.isAllIn { parts.append(uiLocalized("seat.a11y.allIn")) }
        else if seat.isFolded { parts.append(uiLocalized("seat.a11y.folded")) }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Bottom band: the human's five cards + stack

struct DrawHeroZoneView: View {
    /// Bumped by the view model when a modal box closes, so this zone can take
    /// VoiceOver focus back from the vanished button (D-092).
    var focusReturnToken: Int = 0
    let state: DrawTableState

    private var heroSeat: DrawSeatPresentation? {
        state.heroSeatID.flatMap { id in state.seats.first { $0.id == id } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HeroHeader(chips: heroSeat?.chips ?? 0, accent: TablePalette.accent, nameIsRead: true)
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
                    .strokeBorder(TablePalette.accent.opacity(0.6), lineWidth: 1.5)))
    }

    /// ONE element, dealt or not (D-121): the cards and the dash that stands in for them
    /// are drawn inside it, and only its label changes. They used to be two elements that
    /// replaced each other at every deal and every fold — and an element that appears
    /// while VoiceOver is landing next to it can take the cursor, while one that vanishes
    /// loses it. After a raise this is exactly where the cursor is.
    private var cards: some View {
        let hole = state.heroCards.flatMap { $0.count == 5 ? $0 : nil }
        return HStack(spacing: 0) { HandCardRow(cards: hole, card: CGSize(width: 52, height: 74)) }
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

#if DEBUG
#Preview {
    AppRootView()
}
#endif
