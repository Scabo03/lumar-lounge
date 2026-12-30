// RulesViews.swift
// =====================================================================
// The Rules section on screen (D-152): the tile on Home, the screen of eight tiles, and
// the page a tile opens. Everything they show is in `RulesCatalog`; every word and every
// VoiceOver label comes from `RulesText`.
//
// BUILT FOR THE EAR FIRST.
//  • A page is a title, section headings, and items. Title and headings carry the header
//    trait, so the rotor walks a page heading by heading.
//  • Every item is ONE element with one complete label. An example's cards are drawn for
//    the eye and SPOKEN inside that label: VoiceOver never meets five cards in a row, nor
//    a table to cross cell by cell.
//  • Each screen lands the cursor when it appears (D-057): the tiles on their title, a page
//    on its own. Coming back from a page the cursor lands on THAT PAGE'S TILE, not on the
//    title again — whoever is reading the pages one after the other is one swipe from the
//    next, instead of crossing the list from the top every time.
//  • Nothing appears or disappears while a screen is up: the pages are data and the
//    subtree is the same from the first frame to the last (D-046).
//
// AND FOR THE EYE: the app's dark base and felt panels, the serif of its titles, every text
// with its colour declared (D-123), and the whole Dynamic Type range — these screens
// scroll, so nothing has a fixed height, the tiles wrap, and a row of cards gives way
// before it leaves the screen (`FittedCardRow`). On an iPad the tiles stand side by side.

import SwiftUI
import GameEngine
import GameWorld

// MARK: - The look

private extension View {
    /// The frame of a tile and of an example: the same panel the casinos' cards use.
    func rulesPanel(_ theme: CasinoTheme) -> some View {
        background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(theme.panel.opacity(0.55))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(theme.panelEdge.opacity(0.7), lineWidth: 1))
        )
    }
}

// MARK: - On Home

/// The one card of Home's "Regole" section: it opens the tiles.
struct RulesHomeTile: View {
    let open: () -> Void
    private var theme: CasinoTheme { .home }

    var body: some View {
        let title = uiLocalized("rules.home.tile.title")
        let blurb = uiLocalized("rules.home.tile.blurb")
        Button(action: open) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                    .font(.system(.title2, design: theme.titleDesign).weight(.semibold))
                    .foregroundStyle(theme.primaryText)
                    .multilineTextAlignment(.leading)
                Text(verbatim: blurb)
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .rulesPanel(theme)
        }
        // A button is one element already: it is given its label, and keeps its trait, its
        // action and its identifier. (Wrapped in an element of its own, the label would sit
        // on the wrapper and the identifier on the button: the running app showed it.)
        .accessibilityLabel(Text(verbatim: uiLocalized("rules.home.tile.a11y", title, blurb)))
        .accessibilityHint(Text(verbatim: uiLocalized("rules.home.tile.hint")))
        .accessibilityIdentifier("home.rules")
    }
}

// MARK: - The tiles

/// The screen of tiles: the poker hands first, then one tile per game.
struct RulesIndexView: View {
    @ObservedObject var app: AppState
    /// The page the player has just closed: its tile takes the cursor. nil on arriving from
    /// Home, when the title takes it.
    let returningFrom: RulesPageID?
    /// The narrowest a tile may be at the ordinary text size. It follows the text, so how
    /// many stand side by side depends on the player's size and on the screen — one on an
    /// iPhone, two or three on an iPad, fewer as the text grows — never on the words.
    @ScaledMetric(relativeTo: .title3) private var narrowestTile: CGFloat = 300
    private var theme: CasinoTheme { .home }

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: uiLocalized("rules.index.title"))
                            .font(.system(.largeTitle, design: theme.titleDesign).weight(.bold))
                            .foregroundStyle(theme.primaryText)
                            .accessibilityIdentifier("rules.title")
                            .accessibilityAddTraits(.isHeader)
                            .voiceOverFocusLanding(when: returningFrom == nil)   // from Home (D-057)
                        Text(verbatim: uiLocalized("rules.index.tagline"))
                            .font(.callout)
                            .foregroundStyle(theme.secondaryText)
                            .accessibilityIdentifier("rules.tagline")
                    }
                    .padding(.top, 8)

                    WrappingRow(minItemWidth: narrowestTile, spacing: 12, lineSpacing: 12, alignment: .top) {
                        ForEach(RulesPageID.allCases, id: \.self) { page in
                            tile(page).id(page)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onAppear {
                // Back from a page far down the list: its tile is in sight again.
                guard let returningFrom else { return }
                DispatchQueue.main.async { scroll.scrollTo(returningFrom, anchor: .center) }
            }
        }
    }

    private func tile(_ page: RulesPageID) -> some View {
        Button { app.openRulesPage(page) } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: RulesText.title(of: page))
                        .font(.system(.title3, design: theme.titleDesign).weight(.semibold))
                        .foregroundStyle(theme.primaryText)
                        .multilineTextAlignment(.leading)
                    Text(verbatim: RulesText.blurb(of: page))
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(theme.accent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .rulesPanel(theme)
        }
        // The title and the blurb as the button's one label, in the spelling the voice needs.
        .accessibilityLabel(Text(verbatim: RulesText.tileLabel(of: page)))
        .accessibilityHint(Text(verbatim: uiLocalized("rules.tile.hint")))
        .accessibilityIdentifier("rules.tile.\(page.rawValue)")
        .voiceOverFocusLanding(when: returningFrom == page)   // back from its page
    }
}

// MARK: - A page

struct RulesPageView: View {
    let page: RulesPage
    let onBack: () -> Void
    private var theme: CasinoTheme { .home }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: RulesText.title(of: page.id))
                    .font(.system(.largeTitle, design: theme.titleDesign).weight(.bold))
                    .foregroundStyle(theme.primaryText)
                    .accessibilityIdentifier("rules.page.\(page.id.rawValue).title")
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityLabel(Text(verbatim: RulesText.spokenTitle(of: page.id)))
                    .voiceOverFocusLanding()   // land VoiceOver here on entry (D-057)
                    .padding(.top, 8)

                if let hosts = RulesText.hosts(of: page.id) {
                    Text(verbatim: hosts.visible)
                        .font(.callout).italic()
                        .foregroundStyle(theme.secondaryText)
                        .accessibilityIdentifier("rules.page.hosts")
                        .accessibilityLabel(Text(verbatim: hosts.spoken))
                }

                ForEach(page.sections, id: \.key) { section in
                    Text(verbatim: RulesText.visible(section.titleKey))
                        .font(.system(.title2, design: theme.titleDesign).weight(.bold))
                        .foregroundStyle(theme.accent)
                        .accessibilityIdentifier(section.titleKey)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityLabel(Text(verbatim: RulesText.spoken(section.titleKey)))
                        .padding(.top, 14)
                    ForEach(section.items, id: \.id) { item in
                        RulesItemView(item: item, theme: theme)
                    }
                }

                // Whoever has read to the end is at the end: the way back is here too.
                Button(action: onBack) {
                    Label(uiLocalized("rules.page.back"), systemImage: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.primaryText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                }
                .accessibilityIdentifier("rules.page.back")
                .padding(.top, 16)
            }
            // A line of text as wide as an iPad is hard to follow: the page keeps a measure.
            .frame(maxWidth: 720, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// One item of a page: a statement, or a framed example with its cards. One element.
private struct RulesItemView: View {
    let item: RulesItem
    let theme: CasinoTheme

    /// The widths a row of example cards tries, largest first (`FittedCardRow` scales them
    /// with the text and takes the first that fits). Under 60: from there a card carries
    /// the large glyph of the player's own cards.
    private static let cardWidths: [CGFloat] = [58, 52, 46, 40, 34, 28, 24, 22]

    var body: some View {
        let rendering = RulesText.rendering(of: item)
        if rendering.isFramed {
            VStack(alignment: .leading, spacing: 8) {
                if let title = rendering.title {
                    Text(verbatim: title)
                        .font(.system(.title3, design: theme.titleDesign).weight(.semibold))
                        .foregroundStyle(theme.primaryText)
                }
                Text(verbatim: rendering.body)
                    .font(.body)
                    .foregroundStyle(theme.primaryText)
                ForEach(Array(rendering.rows.enumerated()), id: \.offset) { _, row in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: row.label)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.accent)
                        // A little wider than a table's rows, where there is room: at 44 points
                        // a ten goes on two lines, «10» over its suit.
                        FittedCardRow(faces: row.cards.map { .up($0) }, spacing: 4, candidates: Self.cardWidths)
                    }
                }
                if let said = rendering.said {
                    Text(verbatim: said)
                        .font(.callout).italic()
                        .foregroundStyle(theme.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .rulesPanel(theme)
            // The frame is one element: the statement, the cards by name, the game's words.
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isStaticText)
            .accessibilityLabel(Text(verbatim: rendering.spoken))
            .accessibilityIdentifier(item.id)
        } else {
            Text(verbatim: rendering.body)
                .font(.body)
                .foregroundStyle(theme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(Text(verbatim: rendering.spoken))
                .accessibilityIdentifier(item.id)
        }
    }
}
