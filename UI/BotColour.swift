// BotColour.swift
// =====================================================================
// The opponents' colour sounds at the poker tables (D-133): WHICH short human sound
// (a grunt, a "tsk", a held laugh, a sigh) a bot makes, and WHEN — and above all when
// it does not. One component for Texas, Omaha and Draw: it replaces the three chatters
// of D-031 and the hand-end reactions the audio directors used to fire on their own.
//
// The rules (D-133, from the catalog draft of D-131):
//  • at most ONE colour sound per hand at a table, and after one at least TWO hands of
//    silence — the target is one sound every four or five hands;
//  • two or three sounds per character, and never the same file twice in a row;
//  • no colour on the action that ANSWERS the player (the promised line, D-120), none on
//    an all-in (the croupier speaks there), none while fast-forwarding;
//  • the sounds stay RANDOM: they never say the truth about a bot's cards.
//
// Where the sound goes on the spoken channel is the caller's business (the table's view
// model): an action's colour starts with the bot's "thinking" pause, a hand-end reaction
// is queued after the pot conclusion and yields to anything waiting. Deterministic given
// the seed, like every random choice of the project (D-047).

import Foundation
import GameWorld
import GameEngine
import Audio

/// A moment of a hand a bot can colour with a sound. The palette decides which sounds a
/// character has for which moment (`BotVoices`); the odds decide how often (`BotColourOdds`).
public enum BotMoment: String, Sendable, Hashable, CaseIterable {
    /// Checks, or calls a bet that is not big.
    case quietAction
    /// Calls more than a quarter of its stack.
    case bigCall
    /// Opens or raises (not all-in).
    case betOrRaise
    /// The hand is over and the bot is up on it — after the pot conclusion.
    case wonHand
    /// The hand is over and the bot is down on it — after the pot conclusion.
    case lostHand
}

/// What a bot did, as far as its colour is concerned.
public enum BotActionKind: Equatable, Sendable {
    case fold, check
    case call(amount: Int)
    case betOrRaise(amount: Int)
    case allIn(amount: Int)

    var committed: Int {
        switch self {
        case .fold, .check: return 0
        case let .call(amount), let .betOrRaise(amount), let .allIn(amount): return amount
        }
    }
}

extension ActedAction {
    var colourKind: BotActionKind {
        switch self {
        case .folded: return .fold
        case .checked: return .check
        case let .called(amount, allIn): return allIn ? .allIn(amount: amount) : .call(amount: amount)
        case let .bet(_, amount, allIn), let .raised(_, amount, allIn):
            return allIn ? .allIn(amount: amount) : .betOrRaise(amount: amount)
        }
    }
}

extension OmahaActedAction {
    var colourKind: BotActionKind {
        switch self {
        case .folded: return .fold
        case .checked: return .check
        case let .called(amount, allIn): return allIn ? .allIn(amount: amount) : .call(amount: amount)
        case let .bet(_, amount, allIn), let .raised(_, amount, allIn):
            return allIn ? .allIn(amount: amount) : .betOrRaise(amount: amount)
        }
    }
}

extension DrawActedAction {
    var colourKind: BotActionKind {
        switch self {
        case .folded: return .fold
        case .checked: return .check
        case let .called(amount, allIn): return allIn ? .allIn(amount: amount) : .call(amount: amount)
        case let .bet(amount, allIn), let .raised(amount, allIn):
            return allIn ? .allIn(amount: amount) : .betOrRaise(amount: amount)
        }
    }
}

/// HOW OFTEN a character colours a moment, when its palette has a sound for it (D-133).
/// THIS IS WHERE THE FREQUENCY IS TUNED: the values are the catalog draft's starting
/// point (D-131), plus the Aggressivo's winning chuckle, which the draft did not have.
/// Measured on real sessions they give the rates written in the session report; change
/// them here, and only after playing.
public struct BotColourOdds: Equatable, Sendable {
    let chances: [BotCharacter: [BotMoment: Double]]
    /// The table-wide rhythm: at most one sound per hand, then this many silent hands.
    let silentHandsAfter: Int
    /// Whether a hand holds one sound at most. Lifted only on the bench, so the hand-end
    /// reactions get their turn too instead of yielding to the first action's sound.
    var oncePerHand = true

    public func chance(_ character: BotCharacter, _ moment: BotMoment) -> Double {
        chances[character]?[moment] ?? 0
    }

    public static let standard = BotColourOdds(chances: [
        .rock:      [.quietAction: 0.05],
        .novice:    [.bigCall: 0.12, .betOrRaise: 0.06, .lostHand: 0.15],
        .aggressor: [.betOrRaise: 0.08, .wonHand: 0.25],
    ], silentHandsAfter: 2)

    /// The bench's (`-benchColour always`): every moment that has a sound sounds, and the
    /// table-wide rhythm is lifted (no silent hands, no limit per hand), so a short session
    /// puts the colour on the spoken channel many times — on actions and at the end of a
    /// hand. Every OTHER rule holds — never on the answer, never on an all-in, never the
    /// same file twice in a row. Never in the shipping app.
    public static let always = BotColourOdds(chances: Dictionary(uniqueKeysWithValues:
        [BotCharacter.novice, .rock, .aggressor].map { c in
            (c, Dictionary(uniqueKeysWithValues: BotMoment.allCases.map { ($0, 1.0) }))
        }), silentHandsAfter: 0, oncePerHand: false)

    /// The odds this launch plays with.
    public static var current: BotColourOdds { BenchLaunch.colourAlways ? .always : .standard }
}

/// The table-wide rhythm of the colour (D-133), the same at every table: at most one
/// sound per hand, then `silentHandsAfter` hands of silence, and never the same file twice
/// in a row. It also owns the dice, so every choice is deterministic given the seed.
struct ColourRhythm {
    let silentHandsAfter: Int
    let oncePerHand: Bool
    private var rng: SeededGenerator
    private var handIndex = 0
    private var colouredThisHand = false
    private var lastColouredHand: Int?
    private var lastSound: SoundID?

    init(seed: UInt64, silentHandsAfter: Int, oncePerHand: Bool = true) {
        self.rng = SeededGenerator(seed: seed)
        self.silentHandsAfter = silentHandsAfter
        self.oncePerHand = oncePerHand
    }

    mutating func handBegan() {
        handIndex += 1
        colouredThisHand = false
    }

    /// One of `takes`, with probability `chance`, if the rhythm allows a sound now.
    mutating func pick(chance: Double, takes: [SoundID]) -> SoundID? {
        guard !(oncePerHand && colouredThisHand) else { return nil }
        if let last = lastColouredHand, last != handIndex, handIndex - last <= silentHandsAfter { return nil }
        guard roll() < chance else { return nil }
        let fresh = takes.filter { $0 != lastSound }
        guard !fresh.isEmpty else { return nil }
        let sound = fresh[Int(roll() * Double(fresh.count)) % fresh.count]
        colouredThisHand = true
        lastColouredHand = handIndex
        lastSound = sound
        return sound
    }

    private mutating func roll() -> Double {
        Double(rng.next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }
}

@MainActor
final class BotColour {

    private let heroSeatID: Int
    private let characters: [Int: BotCharacter]
    private let voices: BotVoices
    private let odds: BotColourOdds
    private var rhythm: ColourRhythm

    private var stacks: [Int: Int] = [:]
    private var startChips: [Int: Int] = [:]
    /// The seats playing the CURRENT hand: a busted bot is absent from later hands, so it
    /// is never voiced again (D-058).
    private var activeSeats: Set<Int> = []

    init(heroSeatID: Int, characters: [Int: BotCharacter], seed: UInt64,
         voices: BotVoices, odds: BotColourOdds = .current) {
        self.heroSeatID = heroSeatID
        self.characters = characters
        self.voices = voices
        self.odds = odds
        self.rhythm = ColourRhythm(seed: seed, silentHandsAfter: odds.silentHandsAfter, oncePerHand: odds.oncePerHand)
    }

    func handBegan(seats: [(seatID: Int, chips: Int)]) {
        rhythm.handBegan()
        activeSeats = Set(seats.map(\.seatID))
        for s in seats { stacks[s.seatID] = s.chips; startChips[s.seatID] = s.chips }
    }

    /// The colour sound for a bot's action, or nil. Called for EVERY opponent action (the
    /// stack it tracks for "a big call" needs them all); `audible` is false when the action
    /// will not be narrated (fast-forward, D-087).
    func action(seat: Int, kind: BotActionKind, answering: Bool, audible: Bool = true) -> SoundID? {
        let before = stacks[seat] ?? 0
        stacks[seat, default: 0] -= kind.committed
        guard audible, !answering, seat != heroSeatID, activeSeats.contains(seat),
              let character = characters[seat] else { return nil }
        let moments: [BotMoment]
        switch kind {
        case .fold, .allIn: return nil
        case .check: moments = [.quietAction]
        case let .call(amount):
            let big = before > 0 && Double(amount) > 0.25 * Double(before)
            moments = big ? [.bigCall, .quietAction] : [.quietAction]
        case .betOrRaise: moments = [.betOrRaise]
        }
        guard let moment = moments.first(where: { !voices.takes(character, $0).isEmpty }) else { return nil }
        return rhythm.pick(chance: odds.chance(character, moment), takes: voices.takes(character, moment))
    }

    /// The reaction of one bot to the hand just ended, or nil — at most one per hand, and
    /// only for a bot that played it. `chips` is every seat's stack at the end of the hand.
    func handEnded(chips: [Int: Int]) -> SoundID? {
        for seat in activeSeats.sorted() where seat != heroSeatID {
            guard let character = characters[seat], let start = startChips[seat], let end = chips[seat],
                  end != start else { continue }
            let moment: BotMoment = end > start ? .wonHand : .lostHand
            let takes = voices.takes(character, moment)
            guard !takes.isEmpty else { continue }
            if let sound = rhythm.pick(chance: odds.chance(character, moment), takes: takes) { return sound }
        }
        return nil
    }
}

// MARK: - Machiavelli (D-133)

/// A moment of a Machiavelli hand an opponent can colour.
public enum MachiavelliMoment: String, Sendable, Hashable, CaseIterable {
    /// Laid one or more new combinations.
    case placed
    /// Reworked the combinations already on the table — the professor's masterstroke.
    case rearranged
    /// Closed the hand.
    case wentOut
}

/// The ClockTower's colour sounds at the Machiavelli table, per character and moment.
public struct MachiavelliVoices: Equatable, Sendable {
    private let sounds: [MachiavelliCharacter: [MachiavelliMoment: [SoundID]]]

    public init(_ sounds: [MachiavelliCharacter: [MachiavelliMoment: [SoundID]]] = [:]) {
        self.sounds = sounds
    }

    public func takes(_ character: MachiavelliCharacter, _ moment: MachiavelliMoment) -> [SoundID] {
        sounds[character]?[moment] ?? []
    }

    public var all: [SoundID] { sounds.values.flatMap { $0.values.flatMap { $0 } } }

    /// lo Studente, il Bibliotecario, il Professore (D-134): for now only the Professor's
    /// amused "Ah." when he reworks the table.
    public static let clockTower = MachiavelliVoices([
        .professor: [.rearranged: [SoundCatalog.vobClockProfessorAmused1]],
    ])
}

/// How often a Machiavelli opponent colours a moment — the catalog draft's values (D-131).
/// Tuned HERE, after playing.
public struct MachiavelliColourOdds: Equatable, Sendable {
    let chances: [MachiavelliCharacter: [MachiavelliMoment: Double]]
    let silentHandsAfter: Int
    var oncePerHand = true

    public func chance(_ character: MachiavelliCharacter, _ moment: MachiavelliMoment) -> Double {
        chances[character]?[moment] ?? 0
    }

    public static let standard = MachiavelliColourOdds(chances: [
        .student:   [.placed: 0.08, .rearranged: 0.08, .wentOut: 0.25],
        .adult:     [.placed: 0.08, .rearranged: 0.08, .wentOut: 0.25],
        .professor: [.placed: 0.08, .rearranged: 0.12, .wentOut: 0.25],
    ], silentHandsAfter: 2)

    /// The bench's (`-benchColour always`), as for the poker tables.
    public static let always = MachiavelliColourOdds(chances: Dictionary(uniqueKeysWithValues:
        [MachiavelliCharacter.student, .adult, .professor].map { c in
            (c, Dictionary(uniqueKeysWithValues: MachiavelliMoment.allCases.map { ($0, 1.0) }))
        }), silentHandsAfter: 0, oncePerHand: false)

    public static var current: MachiavelliColourOdds { BenchLaunch.colourAlways ? .always : .standard }
}

/// The Machiavelli opponents' colour: a move's colour goes AFTER the line that says the
/// move (the promised line, D-120); the reaction of who closed, after the hand's scores.
@MainActor
final class MachiavelliColour {

    private let heroSeatID: Int
    private let characters: [Int: MachiavelliCharacter]
    private let voices: MachiavelliVoices
    private let odds: MachiavelliColourOdds
    private var rhythm: ColourRhythm
    private var closer: Int?

    init(heroSeatID: Int, characters: [Int: MachiavelliCharacter], seed: UInt64,
         voices: MachiavelliVoices, odds: MachiavelliColourOdds = .current) {
        self.heroSeatID = heroSeatID
        self.characters = characters
        self.voices = voices
        self.odds = odds
        self.rhythm = ColourRhythm(seed: seed, silentHandsAfter: odds.silentHandsAfter, oncePerHand: odds.oncePerHand)
    }

    func handBegan() {
        rhythm.handBegan()
        closer = nil
    }

    /// The colour of an opponent's move, or nil.
    func moved(seat: Int, placed: Bool, rearranged: Bool) -> SoundID? {
        guard seat != heroSeatID, let character = characters[seat], placed || rearranged else { return nil }
        let moment: MachiavelliMoment = rearranged ? .rearranged : .placed
        let takes = voices.takes(character, moment)
        guard !takes.isEmpty else { return nil }
        return rhythm.pick(chance: odds.chance(character, moment), takes: takes)
    }

    func wentOut(seat: Int) { closer = seat }

    /// The reaction of the opponent who closed the hand, or nil: said after the scores.
    func handEnded() -> SoundID? {
        guard let seat = closer, seat != heroSeatID, let character = characters[seat] else { return nil }
        let takes = voices.takes(character, .wentOut)
        guard !takes.isEmpty else { return nil }
        return rhythm.pick(chance: odds.chance(character, .wentOut), takes: takes)
    }
}
