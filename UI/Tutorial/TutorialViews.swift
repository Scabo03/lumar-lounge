// TutorialViews.swift
// =====================================================================
// What a tutorial adds to a table for the eye (D-141, D-150): the band of the subtitles,
// the card that shows why a dimmed button did not act, the border around the button the
// croupier is asking for. All three are ALWAYS in the tree of a tutorial's table and change
// only by opacity, height and text — never by coming and going (principle 5).
//
// A table played for chips has none of this: the tutorial's table is built with them from
// the start, and a real table without them, so nothing is ever inserted under the cursor.

import SwiftUI

/// The band where the croupier's words are written (D-141), between the opponents and the
/// felt. With subtitles off it is empty and has no height: the table is the real one, to the
/// point, and VoiceOver does not find it. With subtitles on it is one element that reads the
/// last phrase — for braille, or to hear it again; it never announces itself (D-055).
///
/// At the two choice steps it shows the choice written large, whatever the player has chosen
/// so far: it is how someone who cannot hear the croupier learns there is a choice at all.
struct TutorialBand: View {
    @ObservedObject var director: TutorialDirector

    var body: some View {
        let empty = director.band.isEmpty
        Text(verbatim: director.band)
            .font(.title3.weight(.semibold))
            .foregroundStyle(TablePalette.primaryText)
            .multilineTextAlignment(.center)
            .lineLimit(4)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, empty ? 0 : 8)
            .frame(maxWidth: .infinity)
            .frame(height: empty ? 0 : nil)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black.opacity(empty ? 0 : 0.6)))
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("tutorial.band")
            .accessibilityLabel(Text(verbatim: uiLocalized(TutorialNarrator.key("tutorial.band.a11y", casinoID: director.casinoID),
                                                           director.lastPhrase)))
            .accessibilityHidden(!director.bandIsReadable)
    }
}

/// Who tells a casino's tutorials, in the few strings that name them: "il croupier" at the
/// Riverwood, "la croupier" at the Skypool, "il custode" at the ClockTower (D-159).
enum TutorialNarrator {
    /// `key.<casino>` where the tables have it, `key` otherwise.
    static func key(_ key: String, casinoID: String) -> String {
        let own = "\(key).\(casinoID)"
        return uiLocalized(own) == own ? key : own
    }
}

/// The reason of the dimmed button the player has just touched, for whoever plays by sight
/// (D-141). For VoiceOver it is not an element: the reason is already the button's label.
struct TutorialCard: View {
    @ObservedObject var director: TutorialDirector

    var body: some View {
        Text(verbatim: director.card)
            .font(.callout.weight(.semibold))
            .foregroundStyle(Color.black)
            .multilineTextAlignment(.center)
            .lineLimit(4)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: 340)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(TablePalette.accent))
            .padding(.horizontal, 10)
            .opacity(director.card.isEmpty ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Where the tutorial stands, written where only a program looks: the bench plays a tutorial
/// by reading this, so it presses what the croupier asked for without knowing the script.
/// It exists only in a bench run, and is never anything a player can see or reach.
struct TutorialProbe: View {
    @ObservedObject var director: TutorialDirector

    var body: some View {
        Text(verbatim: director.probe)
            .font(.system(size: 1))
            .foregroundStyle(Color.clear)
            .frame(width: 1, height: 1)
            .clipped()
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("tutorial.probe")
            .accessibilityLabel(Text(verbatim: director.probe))
            .accessibilityHidden(true)
    }
}

/// What a tutorial lays over a table: the reason card, and — in a bench run — the probe.
struct TutorialOverlay: View {
    let director: TutorialDirector

    var body: some View {
        ZStack(alignment: .topLeading) {
            TutorialCard(director: director)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            if BenchLaunch.isBenchRun { TutorialProbe(director: director) }
        }
        .allowsHitTesting(false)
    }
}

/// The border around the control the croupier is asking for, for whoever reads along: thick,
/// light, pulsing slowly — and still with Reduce Motion. A border, not colour alone (D-141).
struct TutorialHighlight: View {
    let on: Bool
    var cornerRadius: CGFloat = 12
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dimPhase = false

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .strokeBorder(Color.white, lineWidth: 4)
            .opacity(on ? (dimPhase && !reduceMotion ? 0.4 : 1) : 0)
            .animation(on && !reduceMotion ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : .default,
                       value: dimPhase)
            .onChange(of: on) { _, lit in dimPhase = lit }
            .onAppear { dimPhase = on }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// How a table screen is told to play a tutorial (D-150): which casino's, whether the
/// croupier offers it first, and what to do if the player turns the offer down.
public struct TutorialLaunch {
    public let casinoID: String
    /// The croupier offers the lesson (the first time the player sits at the game); otherwise
    /// the tutorial was opened from the list of tables.
    public let offer: Bool
    /// The player said no at the offer: the buy-in is paid now, and the real session begins.
    public let onDeclined: () -> Void

    public init(casinoID: String, offer: Bool, onDeclined: @escaping () -> Void) {
        self.casinoID = casinoID
        self.offer = offer
        self.onDeclined = onDeclined
    }

    @MainActor func director(for game: TutorialGame) -> TutorialDirector {
        TutorialDirector(script: .of(game), casinoID: casinoID, offer: offer)
    }
}
