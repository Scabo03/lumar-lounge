// AudioDirector.swift
// =====================================================================
// The NON-spoken audio consumer (D-029): a parallel subscriber to the driver's
// public stream that plays the physical table sounds and effects (via the pure
// `AudioScore`) and drives the DYNAMIC AMBIENT (calm ↔ tense, the showdown hush). The
// bots' colour sounds — on their actions and at the end of a hand — are not here: they
// are on the spoken channel, ordered with what is said (`BotColour`, D-031, D-133).
//
// It plays no croupier voice and posts no VoiceOver — those SPEAKING systems are
// the `SpeechConductor`'s (CONVENTIONS §4). It paces itself with the same rhythm
// as the display so sound stays locked to picture; drift resets each hand.

import Foundation
import GameWorld
import GameEngine
import Audio

/// Shared human-pacing between the visual and audio consumers.
enum Pacing {
    static func seconds(for payload: EventPayload) -> Double {
        switch payload {
        case .sessionBegan: return 0.6
        case .handBegan: return 0.8
        case .blindPosted: return 0.45
        case .holeCardsDealt: return 0.2
        case .playerActed: return 0.65
        case .streetOpened: return 0.7
        case .handShown: return 1.0
        case .potAwarded: return 1.2
        case .handEnded: return 1.4
        case .playerBusted: return 1.0
        case .sessionEnded: return 0.0
        default: return 0.3
        }
    }
}

@MainActor
public final class AudioDirector {

    private let audio: AudioServicing
    private let heroSeatID: Int
    private let fastMode: Bool

    private var handNumber = 0
    private var startChips: [Int: Int] = [:]
    private var heroChips = 0
    private var allInInPlay = false
    private var showdownHushed = false
    /// The table's base big blind; a hand whose blind exceeds it is decisive (D-037).
    private let baseBigBlind: Int
    /// The hosting casino's ambient beds (D-067). The DEFAULTS
    /// reproduce today's Riverwood behaviour EXACTLY, so a Riverwood table is unchanged.
    private let ambient: AmbientBeds
    /// This session's chip set (D-104): the generic chip-movement cues are resolved
    /// through it at play time, so the whole session sounds like one physical set.
    private let chipSet: TableChipSet

    public init(audio: AudioServicing, heroSeatID: Int, fastMode: Bool = false, baseBigBlind: Int = 20,
                ambient: AmbientBeds = .riverwood,
                chipSet: TableChipSet = .identity) {
        self.audio = audio
        self.heroSeatID = heroSeatID
        self.fastMode = fastMode
        self.baseBigBlind = baseBigBlind
        self.ambient = ambient
        self.chipSet = chipSet
    }

    public func run(_ stream: AsyncStream<SessionEvent>) async {
        for await event in stream {
            if Task.isCancelled { break }
            handle(event.payload)
            await pause(Pacing.seconds(for: event.payload))
        }
    }

    /// Processes one event: physical/effect cues (pure `AudioScore`) plus dynamic
    /// ambient and hero chip-delta feedback. Returns the physical cues (for
    /// tests/logging). The bots' hand-end reactions are no longer here: they go on the
    /// spoken channel, after the pot conclusion (`BotColour`, D-133).
    @discardableResult
    public func handle(_ payload: EventPayload) -> [SoundCue] {
        switch payload {
        case let .sessionBegan(seats, _, _):
            audio.startAmbient(bed(ambient.calm1, ambient.calm1Fallback))
            audio.startAmbientLayer(bed(ambient.layer, ambient.layerFallback), volume: ambient.layerVolume)
            for s in seats { startChips[s.seatID] = s.chips }
            heroChips = startChips[heroSeatID] ?? 0

        case let .handBegan(number, _, _, _, _, _, bigBlind, seats):
            handNumber = number
            allInInPlay = false
            showdownHushed = false
            for s in seats { startChips[s.seatID] = s.chips }
            audio.setAmbientScale(1.0, duration: 0.3)
            // A decisive hand (doubled blinds) opens on the tense bed (D-037).
            let bed = bigBlind > baseBigBlind ? tenseBed : calmBed(for: number)
            audio.crossfadeAmbient(to: bed, duration: 0.8)

        case let .playerActed(_, action):
            if SpeechMap.isAllIn(action), !allInInPlay {
                allInInPlay = true
                audio.crossfadeAmbient(to: tenseBed, duration: 0.8)
            }

        case .handShown:
            hushForShowdown()

        case .potAwarded:
            restoreAmbientAfterShowdown()

        case let .handEnded(_, _, _, _, chips):
            heroChipDeltaFeedback(chips)
            allInInPlay = false


        case .sessionEnded:
            audio.play(heroChips > 0 ? SoundCatalog.fxVictoryFinal : SoundCatalog.fxDefeatFinal, category: .effect)
            audio.stopAll()
            return []

        default:
            break
        }

        let cues = AudioScore.cues(for: payload, heroSeatID: heroSeatID)
        for case let .play(id, category) in cues { audio.play(chipSet.resolve(id), category: category) }
        return cues
    }

    // MARK: - Ambient + feedback

    private func hushForShowdown() {
        guard !showdownHushed else { return }
        showdownHushed = true
        audio.setAmbientScale(0.35, duration: 0.5)
        audio.play(SoundCatalog.ambSilenceTension, category: .ambient)
    }

    private func restoreAmbientAfterShowdown() {
        guard showdownHushed || allInInPlay else { return }
        showdownHushed = false
        audio.setAmbientScale(1.0, duration: 0.5)
        if allInInPlay { audio.crossfadeAmbient(to: calmBed(for: handNumber), duration: 1.0) }
    }

    /// The preferred bed if bundled, else its fallback (D-030/D-067). For the Riverwood
    /// palette preferred == fallback == a bundled lounge bed, so this is a no-op there.
    private func bed(_ preferred: SoundID, _ fallback: SoundID) -> SoundID {
        audio.isAvailable(preferred) ? preferred : fallback
    }
    private var tenseBed: SoundID { bed(ambient.tense, ambient.tenseFallback) }

    /// The hand's win/lose sting is NOT played here any more (D-085). It is an
    /// OUTCOME-REVEALING cue: heard before the line that says who won, it spoils the
    /// result — a defect of INFORMATION, not of mixing. This director is a parallel
    /// consumer running on its own clock, so from here the order could never be
    /// guaranteed. The sting is now sequenced on the spoken channel, as the TRAILING
    /// cue of the pot announcement (see `TableViewModel.speakPot`). All this keeps is
    /// the hero's chip bookkeeping.
    private func heroChipDeltaFeedback(_ chips: [Int: Int]) {
        guard let final = chips[heroSeatID] else { return }
        heroChips = final
    }

    /// The sting that belongs to a hand result, chosen from the hero's chip delta.
    /// Exposed so the spoken layer can play it AFTER the result is announced.
    public static func handOutcomeSting(startChips: Int, finalChips: Int) -> SoundID {
        finalChips > startChips ? SoundCatalog.fxWinHand
        : (finalChips < startChips ? SoundCatalog.fxLoseHand : SoundCatalog.fxHandNeutral)
    }

    private func calmBed(for handNumber: Int) -> SoundID {
        handNumber % 2 == 0 ? bed(ambient.calm1, ambient.calm1Fallback) : bed(ambient.calm2, ambient.calm2Fallback)
    }

    private func pause(_ seconds: Double) async {
        let effective = fastMode ? 0.01 : seconds
        guard effective > 0 else { return }
        try? await Task.sleep(nanoseconds: UInt64(effective * 1_000_000_000))
    }
}
