// MachiavelliTableView.swift
// =====================================================================
// The playable Machiavelli table (D-072): a large, squared space of recombination, not
// a poker table. A thin TOP band holds two small opponent dots (no chips, no game data —
// just a name, a card count and a "thinking" mark). The CENTRE (≈2/3) is the shared
// TABLE of laid combinations; each card is an individually focusable element, and under
// each combination sits a table-edge KNOB — decoration for the sighted, but for a blind
// player a swipe-navigable element that announces the combination's title and offers
// CUSTOM ACTIONS to walk its cards. The BOTTOM third is the human's ordered hand.
//
// Two input modes over ONE engine predicate (D-072): the primary action "Piazza" opens
// the accessible composition box; the sighted player may instead DRAG a hand card onto a
// combination (or onto empty table space for a new one). Both mutate the same workspace;
// the turn's terminals (Pass / Draw) unlock on the SAME `MachiavelliRules` validity.

import SwiftUI
import GameEngine
import GameWorld
import Audio

struct MachiavelliTableScreen: View {
    @StateObject private var model: MachiavelliTableViewModel

    /// - Parameter tutorial: the tutorial to play at this table (D-160), or nil for a table
    ///   played for the buy-in.
    init(rules: MachiavelliTableRules, audio: AudioEngine, mode: AppVoiceOverMode,
         casinoAudio: CasinoAudio = .clockTower,
         returnLabel: String = uiLocalized("endgame.return"),
         progress: MachiavelliProgressStore = UserDefaultsMachiavelliProgress(),
         tutorial: TutorialLaunch? = nil,
         onLeave: @escaping (Int) -> Void) {
        let fastMode = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        _model = StateObject(wrappedValue: MachiavelliTableViewModel(
            seed: BenchLaunch.seed, fastMode: fastMode, audio: audio, mode: mode, rules: rules, casinoAudio: casinoAudio,
            progress: progress, returnLabel: returnLabel,
            tutorial: tutorial?.director(for: .machiavelli),
            onDeclineTutorial: tutorial?.onDeclined ?? {},
            onLeave: onLeave))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ZoneColumn {
                    LeaveTableBar(pending: model.pendingLeave, inATutorial: model.tutorial != nil) { model.requestLeave() }
                    MachiavelliOpponentBand(state: model.state, names: model.names)
                        .tableZone(.band(height: geo.size.height * 0.10))
                    // A tutorial's table has the subtitle band above the table of combinations,
                    // in its own zone: it takes its height from it, and nothing above or below
                    // moves (D-141). The model's tutorial never changes, so neither does this branch.
                    if let director = model.tutorial {
                        VStack(spacing: 6) {
                            TutorialBand(director: director)
                            MachiavelliTableCentre(model: model)
                                .frame(minHeight: 150, idealHeight: 150, maxHeight: .infinity)
                        }
                        .tableZone(.filling)
                    } else {
                        MachiavelliTableCentre(model: model)
                            .frame(minHeight: 150, idealHeight: 150, maxHeight: .infinity)
                            .tableZone(.filling)
                    }
                    MachiavelliActionBar(model: model)
                    MachiavelliHandZone(model: model, wished: geo.size.height * 0.28)
                        .tableZone(.hugging, shrinks: true)
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                .behindModal(model.box != nil || model.outcome != nil)

                if let box = model.box {
                    ZStack {
                        Color.black.opacity(0.6).ignoresSafeArea().accessibilityHidden(true)
                        MachiavelliBoxView(model: model, box: box)
                    }
                }
                if let outcome = model.outcome {
                    EndOverlay(outcome: outcome, onReturn: { model.returnToCasino() }, returnLabel: model.returnLabel)
                }

                if let director = model.tutorial { TutorialOverlay(director: director) }
            }
        }
        .task { await model.run() }
    }
}

// MARK: - Top band: two small opponent dots

struct MachiavelliOpponentBand: View {
    let state: MachiavelliTableState
    let names: [Int: String]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(state.opponents, id: \.id) { seat in dot(seat) }
            Spacer()
        }
    }

    private func dot(_ seat: MachiavelliSeatPresentation) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(seat.isThinking ? TablePalette.accent : Color.white.opacity(0.25))
                .frame(width: 12, height: 12)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: names[seat.id] ?? "").font(.caption.weight(.semibold))
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .foregroundStyle(TablePalette.primaryText)
                Text(verbatim: uiLocalized("machiavelli.dot.cards", seat.handCount))
                    .finePrint(digits: true).foregroundStyle(TablePalette.secondaryText)
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(Color.black.opacity(0.3)))
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("opponent.\(seat.id)")
        .accessibilityLabel(Text(verbatim: dotSummary(seat)))
    }

    private func dotSummary(_ seat: MachiavelliSeatPresentation) -> String {
        var parts = [uiLocalized("machiavelli.dot.a11y", names[seat.id] ?? "", seat.handCount, seat.score)]
        if seat.isThinking { parts.append(uiLocalized("machiavelli.dot.thinking")) }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Centre: the table of laid combinations, each with an edge knob

/// A table column model: its group index (present only during the human's turn, for
/// drag/drop) and its cards as (optional index, card) entries.
private struct MachiavelliColumnModel: Identifiable {
    let id: Int
    let groupIndex: Int?
    let entries: [(index: Int?, card: Card)]
    var cards: [Card] { entries.map { $0.card } }
}

/// The centre: laid combinations as VERTICAL COLUMNS (D-074). Cards are stacked
/// vertically (narrow), and each column's KNOB sits at the BOTTOM. All columns are
/// forced to equal height so the knobs land on ONE aligned line at the bottom, right
/// above the action bar — which puts them CONSECUTIVE in VoiceOver's reading order and
/// a short swipe from the action buttons. That is accessibility through LAYOUT, not
/// announcements (D-074): the blind player reaches the whole table overview at once.
struct MachiavelliTableCentre: View {
    @ObservedObject var model: MachiavelliTableViewModel
    @ScaledMetric(relativeTo: .caption) private var dropZoneWidth: CGFloat = 60
    /// The column a sighted player has tapped to expand for easy dragging (nil = none).
    @State private var expandedColumn: Int?

    private var columns: [MachiavelliColumnModel] {
        if let ws = model.workspace {
            return ws.tableEntries.enumerated().map { i, group in
                MachiavelliColumnModel(id: i, groupIndex: i, entries: group.map { (index: Optional($0.index), card: $0.card) })
            }
        }
        return model.state.melds.enumerated().map { i, meld in
            MachiavelliColumnModel(id: i, groupIndex: nil, entries: meld.map { (index: nil, card: $0) })
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(TablePalette.felt.opacity(0.5))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(TablePalette.feltEdge.opacity(0.5), lineWidth: 2))

            // "Tavolo vuoto" depends on the TABLE, not on whose turn it is (D-119). Tied to
            // the turn, it came and went at every hand-over — and it was what VoiceOver
            // fell on when the button under its cursor vanished.
            if columns.isEmpty {
                Text(verbatim: uiLocalized("machiavelli.table.empty"))
                    .font(.subheadline).foregroundStyle(TablePalette.secondaryText)
                    .accessibilityIdentifier("machiavelli.table.empty")
            }
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(columns) { column in
                        MachiavelliColumn(model: model, column: column,
                                          onExpand: { expandedColumn = column.id })
                            .frame(maxHeight: .infinity)   // equal height → knobs align at the bottom
                    }
                    if model.workspace != nil { newCombinationDropZone }
                }
                .padding(10)
                .frame(maxHeight: .infinity)
            }

            // Sighted-only spread overlay for dragging cards out of a narrow column.
            if let id = expandedColumn, let column = columns.first(where: { $0.id == id }) {
                expandOverlay(column)
            }
        }
        // No identifier on this container: it would be pushed down onto everything inside —
        // the empty-table text and the scrolling row are both here at once (D-019).
    }

    /// A drop target for building a NEW combination by dragging (sighted path).
    private var newCombinationDropZone: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6]))
            .foregroundStyle(TablePalette.accent.opacity(0.5))
            .frame(width: dropZoneWidth).frame(maxHeight: .infinity)
            .overlay(Text(verbatim: uiLocalized("machiavelli.table.newcombo"))
                .font(.caption2).foregroundStyle(TablePalette.secondaryText).padding(4))
            .dropDestination(for: String.self) { items, _ in
                guard let idx = items.first.flatMap({ Int($0) }) else { return false }
                model.drop(cardIndex: idx, onGroup: nil); return true
            }
            .accessibilityHidden(true)   // sighted-only; the blind path is the box + knobs
    }

    /// The sighted expand overlay: a column's cards spread horizontally at full size,
    /// each draggable, over a tap-to-dismiss scrim. Entirely `accessibilityHidden` so it
    /// never perturbs the blind player's tree (the blind uses knobs + the box, D-074).
    private func expandOverlay(_ column: MachiavelliColumnModel) -> some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea().onTapGesture { expandedColumn = nil }
            HStack(spacing: 8) {
                ForEach(Array(column.entries.enumerated()), id: \.offset) { _, entry in
                    draggableCard(CardView(face: .up(entry.card), size: .medium), index: entry.index)
                }
            }
            .padding(20)
            .background(RoundedRectangle(cornerRadius: 14).fill(TablePalette.cardBack)
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(TablePalette.accent, lineWidth: 2)))
        }
        .accessibilityHidden(true)
    }
}

/// One laid combination as a COLUMN: narrow cards fanned vertically (decoration + drag
/// for the sighted, `accessibilityHidden`) with the KNOB at the bottom — the single
/// accessible overview element for the blind (title + custom actions to walk the cards).
struct MachiavelliColumn: View {
    @ObservedObject var model: MachiavelliTableViewModel
    fileprivate let column: MachiavelliColumnModel
    let onExpand: () -> Void

    private let cardsAreaMax: CGFloat = 200
    /// The laid cards grow with the text (D-129): they are what the player works on.
    @TextScale(relativeTo: .caption) private var scale
    @ScaledMetric(relativeTo: .caption) private var glyph: CGFloat = 12
    private var slimW: CGFloat { 34 * scale }
    private var slimH: CGFloat { 46 * scale }
    /// How far apart the cards of this column are fanned.
    private var step: CGFloat {
        let n = column.entries.count
        return n > 1 ? min(slimH - 6, (cardsAreaMax - slimH) / CGFloat(n - 1)) : 0
    }

    private var cards: [Card] { column.cards }
    /// Broken? Asked of the ENGINE predicate (D-073); transient during the human's turn.
    private var isBroken: Bool { MachiavelliRules.classify(cards) == nil }

    var body: some View {
        VStack(spacing: 4) {
            fan
            Spacer(minLength: 4)
            knob
        }
        .padding(.horizontal, 4).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8)
            .fill((isBroken ? TablePalette.redSuit : Color.black).opacity(0.2)))
        .modifier(GroupDropModifier(model: model, groupIndex: column.groupIndex))
        .contentShape(Rectangle())
        .onTapGesture { if column.groupIndex != nil { onExpand() } }   // sighted expand
    }

    /// The narrow cards fanned vertically, accessibilityHidden (blind uses the knob).
    private var fan: some View {
        let n = column.entries.count
        return ZStack(alignment: .top) {
            ForEach(Array(column.entries.enumerated()), id: \.offset) { i, entry in
                draggableCard(slimCard(entry.card), index: entry.index)
                    .offset(y: CGFloat(i) * step)
            }
        }
        .frame(width: slimW, height: n > 0 ? slimH + CGFloat(max(0, n - 1)) * step : slimH, alignment: .top)
        .frame(maxHeight: cardsAreaMax, alignment: .top)
        .accessibilityHidden(true)
    }

    private func slimCard(_ card: Card) -> some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(TablePalette.cardFace)
            .frame(width: slimW, height: slimH)
            .overlay(alignment: .top) {
                Text(verbatim: CardText.symbol(card))
                    // In a long run only a strip of each card shows: the glyph grows as far
                    // as the strip is tall, so the next card never hides it.
                    .font(.system(size: column.entries.count > 1 ? min(glyph, step / 1.05) : glyph, weight: .bold))
                    .minimumScaleFactor(0.6).lineLimit(1)
                    .foregroundStyle(TablePalette.suitColor(card.suit)).padding(.top, 2)
            }
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.black.opacity(0.25), lineWidth: 0.5))
    }

    /// The knob — the accessible overview element (title + broken declaration + custom
    /// actions to walk the cards). Aligned at the column bottom (D-074). Colour/label
    /// toggle by property only — no subtree restructure (D-052).
    private var knob: some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(isBroken ? TablePalette.redSuit : TablePalette.accent.opacity(0.5))
            .frame(width: slimW + 6, height: isBroken ? 8 : 6)
            .accessibilityElement()
            .accessibilityIdentifier(column.groupIndex.map { "machiavelli.knob.\($0)" } ?? "machiavelli.knob.\(column.id)")
            .accessibilityLabel(Text(verbatim: MachiavelliSpeechMap.knobTitle(cards)))
            .accessibilityActions {
                ForEach(Array(cards.enumerated()), id: \.offset) { index, card in
                    Button(uiLocalized("machiavelli.knob.card", index + 1, CardText.spoken(card))) {
                        model.announce(CardText.spoken(card))
                    }
                }
            }
    }
}

/// Makes a card view draggable only when it carries an instance index (the human's turn).
@ViewBuilder
private func draggableCard<V: View>(_ view: V, index: Int?) -> some View {
    if let index { view.draggable(String(index)) } else { view }
}

/// Makes a meld block a drop target, which accepts a card only during the human's turn (a
/// group index is present). The modifier is ALWAYS applied and refuses out of turn,
/// instead of being added and removed: an `if` here gave every column a new identity at
/// each hand-over, and the knob under VoiceOver's cursor vanished with the old one (D-119).
private struct GroupDropModifier: ViewModifier {
    @ObservedObject var model: MachiavelliTableViewModel
    let groupIndex: Int?
    func body(content: Content) -> some View {
        content.dropDestination(for: String.self) { items, _ in
            guard let g = groupIndex, let idx = items.first.flatMap({ Int($0) }) else { return false }
            model.drop(cardIndex: idx, onGroup: g); return true
        }
    }
}

// MARK: - Bottom: the human's hand (ordered, focusable, draggable)

struct MachiavelliHandZone: View {
    @ObservedObject var model: MachiavelliTableViewModel
    /// The height of the zone at the ordinary text size, in points.
    let wished: CGFloat

    /// The grid follows the measure of its cards (D-129). It had columns of forty-four points
    /// whatever the text size, and cards that grew in them: each covered the suit of the one
    /// before it. A card is forty points wide, times this.
    @TextScale(relativeTo: .title3) private var scale
    /// Two rows of cards and the header, or what the zone has always had if that is more.
    private var height: CGFloat { max(wished, 2 * 56 * scale + 5 + 20 + 24 * scale) }

    private var handEntries: [(index: Int?, card: Card)] {
        if let ws = model.workspace { return ws.handCards.map { (index: $0.index, card: $0.card) } }
        return (model.state.heroHand ?? []).map { (index: nil, card: $0) }
    }

    /// The header, with a count only once there IS a hand to count (D-121, the rule of
    /// D-087). VoiceOver lands here as the table appears, before the deal, and used to say
    /// "la tua mano, 0 carte" with thirteen on their way.
    private func header(_ key: String) -> String {
        guard model.workspace != nil || model.state.heroHand != nil else { return uiLocalized(key + ".undealt") }
        return uiLocalized(key, handEntries.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: header("machiavelli.hand.header"))
                .font(.caption.weight(.semibold)).foregroundStyle(TablePalette.secondaryText)
                .lineLimit(1)
                .accessibilityIdentifier("machiavelli.hand.header")
                .accessibilityLabel(Text(verbatim: header("machiavelli.hand.header.a11y")))
                .voiceOverFocusLanding()
                // …and comes home here when the composition box closes (D-092): the
                // Confirm the player pressed no longer exists, and the table under it
                // was only accessibilityHidden, so nothing else would re-fire.
                .voiceOverFocusClaim(onChangeOf: model.focusReturnToken)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 40 * scale + 4), spacing: 5)], alignment: .leading, spacing: 5) {
                    ForEach(Array(handEntries.enumerated()), id: \.offset) { position, entry in
                        handCard(entry, at: position)
                    }
                }
            }
        }
        .padding(10)
        .frame(minHeight: 90, idealHeight: height, maxHeight: height, alignment: .top)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.35))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(TablePalette.accent.opacity(0.5), lineWidth: 1)))
    }

    /// One card of the hand: the same view whoever's turn it is (D-119). It used to be
    /// draggable — another view, to SwiftUI — only on the player's turn, so each hand-over
    /// replaced all thirteen, including the one a player studying their hand during the
    /// opponent's turn had the cursor on. Now only the payload changes: out of turn it
    /// carries no card, and every drop target refuses it.
    private func handCard(_ entry: (index: Int?, card: Card), at position: Int) -> some View {
        CardView(face: .up(entry.card), size: .normal)
            .draggable(entry.index.map(String.init) ?? "")   // sighted drag; the blind path is the box
            .accessibilityIdentifier("machiavelli.hand.card.\(position)")
    }
}

// MARK: - Action bar: Piazza · Passa · Pesca (always there; live on the player's turn)

struct MachiavelliActionBar: View {
    @ObservedObject var model: MachiavelliTableViewModel
    /// Three short words: side by side at every size a table reaches.
    @ScaledMetric(relativeTo: .headline) private var narrowest: CGFloat = 66

    /// THE SAME THREE BUTTONS, WHOEVER'S TURN IT IS (D-119, the rule of D-046). They used
    /// to exist only on the player's turn, with a waiting text in their place the rest of
    /// the time: the button just pressed vanished from under VoiceOver's cursor, VoiceOver
    /// landed somewhere else by itself, read that, and spoke over the opponent's move.
    ///
    /// None is ever `disabled` (D-073): a blocked button stays reachable, its hint carries
    /// the reason, and pressing it says the reason aloud. It looks dimmed, and that is the
    /// only thing a blocked button changes: no view comes or goes.
    var body: some View {
        WrappingRow(minItemWidth: narrowest, spacing: 10) {
            button("machiavelli.action.piazza", .piazza, primary: true, blocked: model.notYourTurnReason) { model.openBox() }
            button("machiavelli.action.pass", .pass, blocked: model.passBlockedReason) { model.passTurn() }
            button("machiavelli.action.draw", .draw, blocked: model.drawBlockedReason) { model.drawTurn() }
        }
        .padding(.vertical, 3)
    }

    private func button(_ key: String, _ control: TutorialControl, primary: Bool = false, blocked reason: String?,
                        action: @escaping () -> Void) -> some View {
        // In a tutorial the button is the one the keeper asks for, or it is dimmed and its
        // label says why (D-139); at a table played for the buy-in `face` is nil, and the
        // button is what it always was.
        let face = model.tutorialFace(control, name: uiLocalized(key))
        let enabled = face.map { !$0.isDimmed } ?? (reason == nil)
        return Button(action: action) {
            Text(verbatim: uiLocalized(key))
                .font(.headline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 46)
                .foregroundStyle(enabled ? (primary ? Color.black : TablePalette.primaryText) : TablePalette.foldedDim)
                .background(RoundedRectangle(cornerRadius: 10)
                    .fill(primary && enabled ? TablePalette.accent : Color.white.opacity(enabled ? 0.14 : 0.05)))
                .overlay(TutorialHighlight(on: face?.isHighlighted ?? false))
        }
        .accessibilityIdentifier(key)
        .accessibilityLabel(Text(verbatim: face?.label ?? uiLocalized(key)))
        .accessibilityHint(Text(verbatim: face.map(\.hint) ?? reason ?? uiLocalized(key + ".hint")))
    }
}

#if DEBUG
#Preview { AppRootView() }
#endif
