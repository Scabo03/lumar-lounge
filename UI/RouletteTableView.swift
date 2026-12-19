// RouletteTableView.swift
// =====================================================================
// The roulette table (D-103), in three zones on one `RouletteBetSlip`.
//
// ZONE 1 — the SELECTION TABLE: every offered bet as a cell. Its VoiceOver order
// follows FREQUENCY, not the felt's geometry (sort priorities from the model's
// frequency rank): red/black/even/odd → the halves → dozens & columns → the
// multi-number inside bets → the single numbers. Each cell is an ADJUSTABLE
// element — swipe up/down changes the fiches on it, double-tap places the
// minimum — and its value is read where the swipe happens, so the state is
// legible as the player crosses it.
//
// ZONE 2 — the REGISTER BAND (bottom-left): a compact, operable view of the
// sparse bet state — the total, plus a symbol per active bet whose VoiceOver
// label says what it is and how much is on it. Each symbol is ITSELF adjustable
// (swipe to zero removes), acting on the SAME slip through the SAME methods as
// the table (D-102): two interfaces, never two implementations.
//
// ZONE 3 — CONFIRM, bottom-right at the very edge so the thumb finds it, and it
// declares the total risked.
//
// SUBTREE STABILITY (D-052): the table's cells are a FIXED set (every bet always
// has a cell; only its value changes), so composing never restructures the grid
// and VoiceOver never re-lands. The band's symbols come and go with the bets, so
// removing the focused symbol hands focus to the band total (D-092). ONLY that does:
// placing a bet is not a change of context, and the cursor stays on the cell where the
// player put it, ready to add fiches or to go on exploring (D-127).

import SwiftUI
import GameEngine
import GameWorld
import Audio

struct RouletteTableScreen: View {
    @StateObject private var model: RouletteTableViewModel

    init(rules: RouletteTableRules, audio: AudioEngine, mode: AppVoiceOverMode,
         returnLabel: String = uiLocalized("endgame.return"),
         casinoAudio: CasinoAudio = .riverwood, onLeave: @escaping (Int) -> Void) {
        let fastMode = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        _model = StateObject(wrappedValue: RouletteTableViewModel(
            seed: BenchLaunch.seed, fastMode: fastMode, audio: audio, mode: mode, rules: rules,
            returnLabel: returnLabel, casinoAudio: casinoAudio, onLeave: onLeave))
    }

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                topBar
                RouletteFeltView(model: model)
                // The bets scroll in what space is left, and END where the pinned zone
                // begins (D-123). They used to run on beneath it. Through the band's dark
                // glass the cells were read TOGETHER with the bets — the symbol «R» over the
                // split «4·5» made «R4·5» — and a cell VoiceOver reached down there was out
                // of sight: a player who both listens and looks lost the cursor.
                RouletteBettingSurface(model: model)
                // The register band (left) and the confirm button (right), pinned to the
                // very bottom — confirm at the trailing edge for the thumb. As tall empty as
                // with bets in it, so placing the first one moves nothing above.
                HStack(alignment: .bottom, spacing: 8) {
                    RouletteRegisterBand(model: model)
                    Spacer(minLength: 6)
                    RouletteConfirmButton(model: model)
                }
                .frame(minHeight: 76, alignment: .bottom)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .behindModal(model.outcome != nil)

            if let outcome = model.outcome {
                EndOverlay(outcome: outcome, onReturn: { model.returnToCasino() },
                           returnLabel: model.returnLabel)
            }
        }
        .task { await model.run() }
    }

    private var topBar: some View {
        HStack {
            Button(action: { model.requestLeave() }) {
                Text(verbatim: uiLocalized("roulette.leave"))
                    .font(.subheadline).foregroundColor(TablePalette.secondaryText)
                    // A 44 pt touch target around a line of text (accessibility audit, D-114).
                    .frame(minHeight: 44).contentShape(Rectangle())
            }
            .accessibilityIdentifier("roulette.leave")
            .accessibilityHint(Text(verbatim: uiLocalized("roulette.leave.hint")))
            .accessibilitySortPriority(1)
            Spacer()
        }
    }
}

// MARK: - The felt: the wheel + the central status / result element (focus anchor)

private struct RouletteFeltView: View {
    @ObservedObject var model: RouletteTableViewModel
    /// The winning number is large by design, and grows with the text too (D-129).
    @ScaledMetric(relativeTo: .title) private var numeral: CGFloat = 44

    var body: some View {
        HStack(spacing: 12) {
            // The VISUAL wheel (D-105): the sighted player's reveal. Decorative for
            // VoiceOver — this container's stable label stays the spoken channel.
            RouletteWheelView(spinTarget: model.state.spinTarget,
                              spinDuration: model.spinDuration,
                              restingPocket: model.state.lastPocket,
                              diameter: 148)
            VStack(spacing: 4) {
                // The big number face: dash while betting/spinning, the result after.
                Text(verbatim: pocketText)
                    .font(.system(size: numeral, weight: .heavy, design: .rounded).monospacedDigit())
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .foregroundColor(pocketColor)
                Text(verbatim: captionText)
                    .font(.footnote).foregroundColor(TablePalette.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
        }
        .padding(.vertical, 8).padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.35)))
        // One STABLE leaf whose LABEL changes with the phase — the focus anchor after
        // confirm and after the outcome (D-092), and the interrogable total while betting.
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("roulette.felt")
        .accessibilityLabel(Text(verbatim: a11yLabel))
        .accessibilitySortPriority(1000)
        .voiceOverFocusLanding()
        .voiceOverFocusClaim(onChangeOf: model.focusToken)
    }

    private var pocketText: String {
        switch model.state.phase {
        case .resolved: return "\(model.state.lastPocket ?? 0)"
        default:        return "—"
        }
    }
    private var pocketColor: Color {
        guard model.state.phase == .resolved, let c = model.state.lastColor else { return TablePalette.secondaryText }
        switch c {
        case .red: return Color(red: 0.8, green: 0.16, blue: 0.16)
        case .black: return TablePalette.primaryText
        case .green: return TablePalette.accent
        }
    }
    private var captionText: String {
        switch model.state.phase {
        case .betting: return uiLocalized("roulette.status.title")
        case .spinning: return uiLocalized("roulette.status.spinning")
        case .resolved, .ended: return ""
        }
    }
    private var a11yLabel: String {
        switch model.state.phase {
        case .betting:
            return model.slip.totalStaked > 0
                ? uiLocalized("roulette.status.betting", model.slip.totalStaked)
                : uiLocalized("roulette.status.betting.none")
        case .spinning:
            return uiLocalized("roulette.status.spinning")
        case .resolved, .ended:
            guard let r = model.state.lastResolution else { return uiLocalized("roulette.status.title") }
            return RouletteSpeechMap.outcomeLine(for: r)
        }
    }
}

// MARK: - Zone 1: the betting surface (frequency-ordered cells)

private struct RouletteBettingSurface: View {
    @ObservedObject var model: RouletteTableViewModel

    /// How much larger than ordinary the player's text is.
    @TextScale(relativeTo: .footnote) private var textScale

    /// A global order index per bet, so sort priorities descend in frequency order.
    private static let order: [RouletteBet: Int] = {
        var map: [RouletteBet: Int] = [:]
        for (i, bet) in RouletteBoard.allBets.enumerated() { map[bet] = i }
        return map
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(RouletteBoard.groups, id: \.id) { group in
                    section(group)
                }
            }
            .padding(.bottom, 8)
        }
    }

    @ViewBuilder private func section(_ group: RouletteBoard.Group) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            header(uiLocalized("roulette.group.\(group.id)"))
            switch group.id {
            case "inside":
                // The inside multis as COMPACT GRIDS by kind (D-105) — the old one-per-row
                // list scrolled for thousands of points. Terse number tags for the eye;
                // the full bet name stays in each cell's VoiceOver label.
                ForEach(RouletteSurfaceLayout.insideSubgroups, id: \.id) { sub in
                    header(uiLocalized("roulette.subgroup.\(sub.id)"), sub: true)
                    grid(sub.bets, columns: 4, compact: true)
                }
            case "numbers":
                // The classic tappeto: zero spanning the top, then 1…36 in 12 rows of 3.
                grid(Array(group.bets.prefix(1)), columns: 1, compact: true)
                grid(Array(group.bets.dropFirst()), columns: 3, compact: true)
            case "simple":
                grid(group.bets, columns: 4, compact: false)
            case "dozcol":
                grid(group.bets, columns: 3, compact: false)
            default:
                grid(group.bets, columns: 2, compact: false)
            }
        }
    }

    @ViewBuilder private func header(_ text: String, sub: Bool = false) -> some View {
        Group {
            if sub { Text(verbatim: text).finePrint(.semibold) }
            else { Text(verbatim: text).font(.caption.weight(.semibold)) }
        }
            .foregroundColor(sub ? TablePalette.secondaryText : TablePalette.accent)
            .accessibilityAddTraits(.isHeader)
    }

    private func grid(_ bets: [RouletteBet], columns: Int, compact: Bool) -> some View {
        // Fewer to a row as the text grows, so it can grow (D-129). The numbers keep their
        // three: they are short, and that is how a roulette table is laid out.
        let perRow = columns == 3 && compact ? columns
            : RouletteSurfaceLayout.columns(columns, slack: compact ? 1.5 : 2, scale: textScale)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: perRow),
                  alignment: .leading, spacing: 4) {
            ForEach(bets, id: \.self) { bet in
                RouletteBetCell(model: model, bet: bet, compact: compact,
                                sortPriority: 900 - Double(Self.order[bet] ?? 0))
            }
        }
    }
}

/// The pure display layout of the betting surface (D-105): how the offered bets
/// compact into grids, and the terse sighted tag each compact cell shows. The
/// VoiceOver names and the frequency order are untouched — this only shapes what
/// the EYE scans; testable without SwiftUI (D-017).
public enum RouletteSurfaceLayout {

    public struct Subgroup: Sendable {
        public let id: String
        public let bets: [RouletteBet]
    }

    /// The inside-multi bets partitioned by kind for display, preserving the
    /// board's order within each kind (the a11y sort priorities still come from
    /// the global frequency order, unchanged).
    public static let insideSubgroups: [Subgroup] = [
        Subgroup(id: "split",   bets: RouletteBoard.insideMulti.filter { $0.kind == .split }),
        Subgroup(id: "street",  bets: RouletteBoard.insideMulti.filter { $0.kind == .street }),
        Subgroup(id: "corner",  bets: RouletteBoard.insideMulti.filter { $0.kind == .corner }),
        Subgroup(id: "sixline", bets: RouletteBoard.insideMulti.filter { $0.kind == .sixLine }),
    ]

    /// How many cells stand on a row: `preferred` at the ordinary text size, fewer as the text
    /// grows past what a cell can take (D-129). `slack` is how many times wider than its
    /// longest word a cell is at the ordinary size.
    public static func columns(_ preferred: Int, slack: CGFloat, scale: CGFloat) -> Int {
        guard scale > slack else { return preferred }
        return max(1, Int(CGFloat(preferred) * slack / scale))
    }

    /// The terse tag a compact cell shows — numbers, because under a kind header
    /// the numbers ARE the information. Never used as a VoiceOver label.
    public static func shortLabel(for bet: RouletteBet) -> String {
        let n = bet.covered
        switch bet.kind {
        case .straight: return "\(n.first ?? 0)"
        case .split:    return n.map(String.init).joined(separator: "·")
        case .corner:   return n.map(String.init).joined(separator: "·")
        case .street, .sixLine:
            return "\(n.first ?? 0)–\(n.last ?? 0)"
        default:
            return RouletteSpeechMap.betName(bet)
        }
    }
}

/// One bet cell — a STABLE adjustable leaf. Its subtree never changes shape; only its
/// label/value do, so VoiceOver never re-lands while the player composes (D-052).
private struct RouletteBetCell: View {
    @ObservedObject var model: RouletteTableViewModel
    let bet: RouletteBet
    var compact: Bool = false
    let sortPriority: Double
    /// The two sizes of a cell, following the player's text (see `finePrint`).
    @ScaledMetric(relativeTo: .caption) private var finePrint: CGFloat = 11
    @ScaledMetric(relativeTo: .footnote) private var footnote: CGFloat = 13

    private var amount: Int { model.slip.amount(on: bet) }

    var body: some View {
        let placed = amount > 0
        let display = compact ? RouletteSurfaceLayout.shortLabel(for: bet)
                              : RouletteSpeechMap.betName(bet)
        return Text(verbatim: display + (placed ? "\n\(amount)" : ""))
            .font(.system(size: compact ? finePrint : footnote, weight: placed ? .bold : .regular))
            // DECLARED (D-123). With no colour of its own the text took the system's: white
            // in dark appearance, BLACK in light — on cells that are dark in both. 1.3 to 1
            // on the outside bets, 1.04 to 1 on the black numbers: an empty felt.
            .foregroundColor(TablePalette.primaryText)
            .multilineTextAlignment(.center)
            // A name of two words goes on two lines rather than shrink; a tag of numbers has
            // nowhere to break, and shrinks (D-129).
            .lineLimit(compact ? 2 : 3).minimumScaleFactor(compact ? 0.5 : 0.8)
            .frame(maxWidth: .infinity, minHeight: compact ? 34 : 44)
            .padding(.vertical, compact ? 2 : 4).padding(.horizontal, 2)
            .background(RoundedRectangle(cornerRadius: 8).fill(cellColor(placed: placed)))
            .overlay(RoundedRectangle(cornerRadius: 8)
                .strokeBorder(TablePalette.accent, lineWidth: placed ? 2 : 0))
            .contentShape(Rectangle())
            .onTapGesture { model.tapCell(bet) }
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("roulette.cell.\(bet.kind.rawValue).\(bet.covered.map(String.init).joined(separator: "-"))")
            .accessibilityLabel(Text(verbatim: RouletteSpeechMap.betName(bet)))
            .accessibilityValue(Text(verbatim: valueText(placed: placed)))
            .accessibilityHint(Text(verbatim: uiLocalized("roulette.cell.hint")))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: model.increase(bet)
                case .decrement: model.decrease(bet)
                @unknown default: break
                }
            }
            .accessibilityAction { model.placeMinimum(bet) }
            .accessibilitySortPriority(sortPriority)
    }

    private func valueText(placed: Bool) -> String {
        placed ? uiLocalized("roulette.cell.a11y", RouletteSpeechMap.betName(bet), amount)
               : uiLocalized("roulette.cell.a11y.empty", RouletteSpeechMap.betName(bet))
    }

    private func cellColor(placed: Bool) -> Color {
        switch RouletteLayout.color(of: bet.covered.first ?? -1) {
        case .red where bet.kind == .straight:   return Color(red: 0.55, green: 0.12, blue: 0.12)
        case .black where bet.kind == .straight: return Color.black.opacity(0.55)
        case .green where bet.kind == .straight: return Color(red: 0.12, green: 0.35, blue: 0.2)
        default: return Color.white.opacity(placed ? 0.18 : 0.08)
        }
    }
}

// MARK: - Zone 2: the register band

private struct RouletteRegisterBand: View {
    @ObservedObject var model: RouletteTableViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // The total — ALWAYS interrogable before confirming (D-102). Also the focus
            // target when a symbol is removed under the cursor.
            Text(verbatim: "\(uiLocalized("roulette.register.title")): \(model.slip.totalStaked)")
                .font(.caption.weight(.bold)).foregroundColor(TablePalette.primaryText)
                .accessibilityElement(children: .ignore)
                .accessibilityIdentifier("roulette.register.total")
                .accessibilityLabel(Text(verbatim: uiLocalized("roulette.register.total.a11y", model.slip.totalStaked)))
                .accessibilitySortPriority(700)
                .voiceOverFocusClaim(onChangeOf: model.symbolRemovedToken)

            if model.slip.bets.isEmpty {
                Text(verbatim: uiLocalized("roulette.register.empty"))
                    .finePrint().foregroundColor(TablePalette.secondaryText)
                    .accessibilityElement(children: .ignore)
                    .accessibilityIdentifier("roulette.register.empty")
                    .accessibilityLabel(Text(verbatim: uiLocalized("roulette.register.empty.a11y")))
                    .accessibilitySortPriority(690)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(model.slip.orderedBets, id: \.bet) { entry in
                            RouletteSymbol(model: model, bet: entry.bet, amount: entry.amount)
                        }
                    }
                }
                .frame(maxWidth: 210)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.4)))
    }
}

/// A compact, operable symbol for one active bet — adjustable on the SAME slip (D-102).
private struct RouletteSymbol: View {
    @ObservedObject var model: RouletteTableViewModel
    let bet: RouletteBet
    let amount: Int

    var body: some View {
        VStack(spacing: 1) {
            Text(verbatim: shortName)
                .finePrint(.bold).lineLimit(1).minimumScaleFactor(0.6)
                .foregroundColor(TablePalette.primaryText)   // declared, like the cells (D-123)
            Text(verbatim: "\(amount)")
                .finePrint().foregroundColor(TablePalette.accent)
        }
        .frame(minWidth: 42, minHeight: 40)
        .padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.14)))
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(TablePalette.accent.opacity(0.6), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("roulette.symbol.\(bet.kind.rawValue).\(bet.covered.map(String.init).joined(separator: "-"))")
        .accessibilityLabel(Text(verbatim: RouletteSpeechMap.betName(bet)))
        .accessibilityValue(Text(verbatim: uiLocalized("roulette.cell.a11y", RouletteSpeechMap.betName(bet), amount)))
        .accessibilityHint(Text(verbatim: uiLocalized("roulette.symbol.hint")))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: model.increase(bet)
            case .decrement: model.decreaseFromTheBand(bet)   // to zero → removed; focus goes to the total
            @unknown default: break
            }
        }
        .accessibilitySortPriority(690)
    }

    private var shortName: String {
        // A terse tag for the sighted; the full name is in the VoiceOver label.
        switch bet.kind {
        case .red: return "R"; case .black: return "N"; case .even: return "P"; case .odd: return "D"
        case .low: return "M"; case .high: return "P2"
        case .straight: return "\(bet.covered.first ?? 0)"
        default: return RouletteSpeechMap.betName(bet).prefix(3).uppercased()
        }
    }
}

// MARK: - Zone 3: confirm

private struct RouletteConfirmButton: View {
    @ObservedObject var model: RouletteTableViewModel

    var body: some View {
        Button(action: { model.confirm() }) {
            Text(verbatim: uiLocalized("roulette.confirm"))
                .font(.headline.weight(.bold))
                .foregroundColor(model.canConfirm ? .black : TablePalette.foldedDim)
                .padding(.horizontal, 10)
                .frame(minWidth: 96, minHeight: 56)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(model.canConfirm ? TablePalette.accent : Color.white.opacity(0.1)))
        }
        .disabled(!model.canConfirm)
        .accessibilityIdentifier("roulette.confirm")
        .accessibilityLabel(Text(verbatim: model.canConfirm
            ? uiLocalized("roulette.confirm.a11y", model.slip.totalStaked)
            : uiLocalized("roulette.confirm.a11y.none")))
        .accessibilitySortPriority(500)
    }
}
