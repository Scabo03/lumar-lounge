// TableLayout.swift
// =====================================================================
// How a table gives its space out when the text grows (D-129).
//
// A table is a column of zones — who plays against you, the felt, the buttons, your own
// cards — on a screen that does not scroll. They used to be bands of a FIXED height, in
// percent of the screen, with rows that could not wrap: at a larger text size what was in
// a band outgrew it and was drawn over its neighbours, and what was in a row left the
// screen on the right. Nothing vanished for VoiceOver; everything did for the eye.
//
// Three pieces, shared by every table:
//
//  • `ZoneColumn` — the zones, one under the other. A band's height is a WISH, not a
//    limit: it gets it while there is room, it never gets less than its content needs, and
//    what can shrink — the cards — shrinks before anything is covered.
//  • `WrappingRow` — badges or buttons side by side, in as many columns as their text
//    allows, and on a second line when it does not.
//  • `TableText.largest(in:)` — the ceiling: the largest text at which a table still stands.
//
// AT THE ORDINARY TEXT SIZE NOTHING OF THIS SHOWS: every wish is granted, every row is one
// row, and the table is where it has always been.
//
// ACCESSIBILITY. Both containers are `Layout`s, not views that come and go: whatever the
// arrangement, the elements inside are the same ones (D-046). VoiceOver's reading order is
// declared where the arrangement changes it, and walked by the bench.

import SwiftUI
import GameEngine

// MARK: - The ceiling

enum TableText {
    /// The largest text size at which a table still stands whole, in the space it has
    /// (D-129): the screen without its safe areas, chrome included.
    ///
    /// The measure is the player's own cards. They are what gives way when room runs out, and
    /// larger text around them is not worth a hand that is harder to read than before: so the
    /// ceiling is the largest size at which they are never smaller than at the ordinary one,
    /// with the felt as full as it gets.
    ///
    /// On an iPhone held upright that is the FIRST accessibility size; at the second, five
    /// cards at the Draw come out smaller than today's. The shorter iPhones stop one step
    /// earlier (the mini, the ones with 812 points) or two (the SE). On an iPad everything
    /// stands side by side and there is room for more. On an iPhone lying on its side there
    /// is not room even for the ordinary size, so there the text does not grow at all.
    static func largest(in space: CGSize) -> DynamicTypeSize {
        if BenchLaunch.textCeilingLifted { return .accessibility5 }
        if space.height < 560 { return .large }
        if space.width >= 700 { return space.height >= 900 ? .accessibility3 : .accessibility1 }
        if space.height < 700 { return .xxLarge }
        return space.height < 750 ? .xxxLarge : .accessibility1
    }

    // The narrowest an item of a `WrappingRow` may be at the ordinary text size, per kind.
    // They grow with the text; below them the row goes to a second line.
    static let narrowestBadge: CGFloat = 62
    static let narrowestButton: CGFloat = 78
}

extension View {
    /// Lets the text grow with the player's setting up to `largest` and no further (D-129):
    /// past it the text stays at that size instead of breaking the table. `nil` leaves the
    /// whole range open, for the screens that scroll.
    func textGrows(upTo largest: DynamicTypeSize?) -> some View {
        dynamicTypeSize(...(largest ?? .accessibility5))
    }
}

/// How much larger than ordinary the player's text is, as a factor: 1 at the ordinary size.
///
/// Not `@ScaledMetric var scale = 1`: a scaled metric is rounded to a whole pixel, and a
/// pixel of ONE is a half or a third. Cards multiplied by it grew in jumps — not at all, then
/// by a third, then by two thirds — and by different ones on different iPhones (D-129).
@propertyWrapper
struct TextScale: DynamicProperty {
    @ScaledMetric private var hundred: CGFloat
    init(relativeTo style: Font.TextStyle) { _hundred = ScaledMetric(wrappedValue: 100, relativeTo: style) }
    var wrappedValue: CGFloat { hundred / 100 }
}

/// The smallest print on a table — pills, tags, side notes: eleven points at the ordinary
/// text size, as `.caption2` was, but following the player's size all the way (D-129).
/// `.caption2` does not: from the smallest size to the ordinary one it never moves.
private struct FinePrint: ViewModifier {
    let weight: Font.Weight
    let digits: Bool
    @ScaledMetric(relativeTo: .caption) private var size: CGFloat = 11

    func body(content: Content) -> some View {
        let font = Font.system(size: size, weight: weight)
        content.font(digits ? font.monospacedDigit() : font)
    }
}

extension View {
    func finePrint(_ weight: Font.Weight = .regular, digits: Bool = false) -> some View {
        modifier(FinePrint(weight: weight, digits: digits))
    }
}

// MARK: - The zones of a table

/// What a zone of a `ZoneColumn` asks for.
struct TableZone: Equatable {
    enum Kind: Equatable {
        /// As tall as its content.
        case hugging
        /// As tall as its content, and as tall as `height` while there is room for it.
        case band(height: CGFloat)
        /// Takes whatever the others leave: the felt.
        case filling
    }
    var kind: Kind = .hugging
    /// Whether its content can be made smaller when the table runs out of room (cards can).
    var shrinks = false
}

private struct TableZoneKey: LayoutValueKey { static let defaultValue = TableZone() }

extension View {
    func tableZone(_ kind: TableZone.Kind, shrinks: Bool = false) -> some View {
        layoutValue(key: TableZoneKey.self, value: TableZone(kind: kind, shrinks: shrinks))
    }
}

/// A table's zones, one under the other, in exactly the height there is.
struct ZoneColumn: Layout {
    var spacing: CGFloat = 6

    /// One zone as the arithmetic sees it.
    struct Need: Equatable {
        var zone: TableZone
        /// What the content takes when it is free to choose, and when it is squeezed.
        var ideal: CGFloat
        var least: CGFloat
    }

    /// Gives `space` out among the zones. Pure, so it can be tested without a screen.
    ///
    /// Everyone gets what their content needs. If there is more, the bands get their wish —
    /// all of it, or the same share of it each — and the felt takes the rest. If there is
    /// not even enough for the content, the zones that can shrink give way, each in
    /// proportion to how much it can.
    static func heights(_ needs: [Need], in space: CGFloat) -> [CGFloat] {
        var heights = needs.map(\.ideal)
        let spare = space - heights.reduce(0, +)
        if spare >= 0 {
            let wishes = needs.map { need -> CGFloat in
                if case let .band(height) = need.zone.kind { return max(0, height - need.ideal) }
                return 0
            }
            let wished = wishes.reduce(0, +)
            let share = wished > spare ? spare / wished : 1
            for i in needs.indices { heights[i] += wishes[i] * share }
            let left = space - heights.reduce(0, +)
            let filling = needs.indices.filter { needs[$0].zone.kind == .filling }
            for i in filling { heights[i] += left / CGFloat(filling.count) }
        } else {
            let give = needs.map { $0.zone.shrinks ? max(0, $0.ideal - $0.least) : 0 }
            let available = give.reduce(0, +)
            guard available > 0 else { return heights }
            let share = min(1, -spare / available)
            for i in needs.indices { heights[i] -= give[i] * share }
        }
        return heights
    }

    private func needs(_ subviews: Subviews, width: CGFloat) -> [Need] {
        subviews.map { view in
            let zone = view[TableZoneKey.self]
            let ideal = view.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
            let least = zone.shrinks ? view.sizeThatFits(ProposedViewSize(width: width, height: 0)).height : ideal
            return Need(zone: zone, ideal: ideal, least: min(least, ideal))
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        if let height = proposal.height, height.isFinite { return CGSize(width: width, height: height) }
        let content = needs(subviews, width: width).map(\.ideal).reduce(0, +)
        return CGSize(width: width, height: content + spacing * CGFloat(max(0, subviews.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let gaps = spacing * CGFloat(max(0, subviews.count - 1))
        let heights = Self.heights(needs(subviews, width: bounds.width), in: bounds.height - gaps)
        var y = bounds.minY
        for (view, height) in zip(subviews, heights) {
            view.place(at: CGPoint(x: bounds.midX, y: y + height / 2), anchor: .center,
                       proposal: ProposedViewSize(width: bounds.width, height: height))
            y += height + spacing
        }
    }
}

// MARK: - A row that wraps

/// Equal columns side by side, as many as `minItemWidth` allows. Pass a width that follows
/// the text (`@ScaledMetric`), so the arrangement depends on the player's text size and on
/// the screen — never on what the items happen to say: buttons that changed place when a
/// bet gained a digit would be pressed by mistake.
struct WrappingRow: Layout {
    var minItemWidth: CGFloat
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8
    var alignment: VerticalAlignment = .center

    /// How many items go on each line. Four that do not fit on one line go two and two, not
    /// three and one.
    static func lines(count: Int, minItemWidth: CGFloat, spacing: CGFloat, width: CGFloat) -> [Int] {
        guard count > 0 else { return [] }
        var columns = Int(((width + spacing) / (minItemWidth + spacing)).rounded(.down))
        columns = min(max(columns, 1), count)
        if count == 4, columns == 3 { columns = 2 }
        var left = count
        var lines: [Int] = []
        while left > 0 { lines.append(min(columns, left)); left -= columns }
        return lines
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (frames: [CGRect], height: CGFloat) {
        var frames: [CGRect] = []
        var y: CGFloat = 0
        var first = 0
        for (n, count) in Self.lines(count: subviews.count, minItemWidth: minItemWidth, spacing: spacing, width: width).enumerated() {
            if n > 0 { y += lineSpacing }
            let item = (width - spacing * CGFloat(count - 1)) / CGFloat(count)
            let heights = (first..<(first + count)).map {
                subviews[$0].sizeThatFits(ProposedViewSize(width: item, height: nil)).height
            }
            let line = heights.max() ?? 0
            for (column, height) in heights.enumerated() {
                let drop = alignment == .top ? 0 : (line - height) / 2
                frames.append(CGRect(x: CGFloat(column) * (item + spacing), y: y + drop, width: item, height: height))
            }
            y += line
            first += count
        }
        return (frames, y)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? (minItemWidth + spacing) * CGFloat(subviews.count) - spacing
        guard width.isFinite else { return CGSize(width: width, height: arrange(subviews, width: 10_000).height) }
        return CGSize(width: width, height: arrange(subviews, width: width).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, arrange(subviews, width: bounds.width).frames) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), anchor: .topLeading,
                       proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }
}

// MARK: - Pieces every table shares

/// "Leave the table", at the top of every table (D-036), and the note that says the player
/// is getting up. One view for all of them: it was five copies of the same one.
struct LeaveTableBar: View {
    let pending: Bool
    var accent: Color = TablePalette.accent
    /// In a tutorial the hint says the fiches are not the player's (D-142).
    var inATutorial = false
    let leave: () -> Void

    var body: some View {
        HStack {
            Button(action: leave) {
                Label(uiLocalized("table.leave"), systemImage: "arrow.left.circle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TablePalette.primaryText)
                    .lineLimit(1)
                    .padding(.horizontal, 10).frame(minHeight: 36)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
                    .frame(minHeight: 44).contentShape(Rectangle())   // a 44 pt touch target around the 36 pt pill (accessibility audit, D-114)
            }
            .disabled(pending)
            .accessibilityIdentifier("table.leave")
            .accessibilityHint(Text(uiLocalized(inATutorial ? "tutorial.leave.hint" : "table.leave.hint")))
            Spacer()
            if pending {
                Text(verbatim: uiLocalized("table.leave.pending"))
                    .font(.caption).foregroundStyle(accent)
                    .accessibilityIdentifier("table.leave.pending")
            }
        }
    }
}

/// Who the player is and what they have in front of them, ABOVE their cards (D-129).
///
/// It stood beside them, and the cards took the width: at Five-Card Draw five of them left
/// twenty-three points for "1975 fiches", which wrapped digit by digit at the ordinary text
/// size already. Above, the fiches have the whole width — as at the Stud table since D-089.
///
/// VoiceOver finds in this zone what it always has, in the same order, which is declared now
/// that the eye's is another: the cards, then the fiches. "Tu" it never stopped on at Texas
/// and Omaha — "il tuo stack" says it — while at the Draw it read it before the cards. Both
/// were accidents of the old layout, found by walking it; and both are how players know
/// these tables, so they stay.
struct HeroHeader: View {
    let chips: Int
    let accent: Color
    /// Whether VoiceOver stops on "Tu", before the cards.
    var nameIsRead = false

    /// The place of the player's cards in that order.
    static let cardsPriority: Double = 2

    var body: some View {
        HStack(spacing: 8) {
            Text(verbatim: uiLocalized("hero.you"))
                .font(.headline).foregroundStyle(TablePalette.primaryText)
                .lineLimit(1)
                .accessibilitySortPriority(Self.cardsPriority + 1)
                .accessibilityHidden(!nameIsRead)
            Spacer(minLength: 8)
            Text(verbatim: uiLocalized("seat.chips", chips))
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(accent)
                .lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityLabel(Text(verbatim: uiLocalized("hero.stack.a11y", chips)))
                .accessibilityIdentifier("hero.stack")   // addressable by the bench (D-114)
                .voiceOverFocusLanding()   // land VoiceOver on the hero on table entry (D-057)
                .accessibilitySortPriority(1)
        }
    }
}

/// The player's own cards at a poker table, or the dash that stands in for them. Drawn at
/// the table's own card size, grown with the text while there is room, and made smaller —
/// across or down — when there is not: the one thing on a table that can give way and still
/// be read.
struct HandCardRow: View {
    let cards: [Card]?
    /// The card at the ordinary text size.
    let card: CGSize
    var spacing: CGFloat = 5
    @TextScale(relativeTo: .title3) private var scale

    var body: some View {
        if let cards {
            FittedCardRow(faces: cards.map { .up($0) }, spacing: spacing,
                          candidates: [1, 0.92, 0.85, 0.77, 0.69, 0.62, 0.54, 0.46].map { card.width * $0 },
                          aspect: card.height / card.width, axes: [.horizontal, .vertical])
        } else {
            // As tall as the cards it stands in for, so dealing moves nothing above it.
            Text(verbatim: uiLocalized("hero.nocards"))
                .font(.subheadline).foregroundStyle(TablePalette.secondaryText)
                .frame(minHeight: 28, idealHeight: card.height * scale, maxHeight: card.height * scale)
        }
    }
}

/// The little pills under an opponent's fiches — button, blind, folded. Up to three of them
/// share the width of a badge: they take the player's text size where they fit, and the
/// largest ordinary one where they do not. Not an element: the badge says it all.
struct PillRow<Pills: View>: View {
    @ViewBuilder let pills: Pills

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) { pills }
            HStack(spacing: 4) { pills }.textGrows(upTo: .xxxLarge)
        }
        .accessibilityHidden(true)
    }
}

/// The felt: an oval, as it has always been — and a rounded table when the text is large
/// (D-129). An oval is narrowest exactly where the first and the last line of what stands on
/// it are: at the larger sizes they were written across its edge.
struct TableFelt: View {
    let cloth: Color
    let edge: Color
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let shape = FeltShape(oval: textSize < .xxLarge)
        shape.fill(cloth).overlay(shape.strokeBorder(edge, lineWidth: 3))
    }
}

struct FeltShape: InsettableShape {
    let oval: Bool
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let table = rect.insetBy(dx: inset, dy: inset)
        guard !oval else { return Path(ellipseIn: table) }
        return Path(roundedRect: table, cornerRadius: min(table.width, table.height) * 0.2, style: .continuous)
    }
    func inset(by amount: CGFloat) -> FeltShape { FeltShape(oval: oval, inset: inset + amount) }
}
