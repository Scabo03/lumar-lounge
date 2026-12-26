import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio
import AVFoundation

/// What the opponents' colour contains (D-134): the nine takes the user approved by ear,
/// each at its moment, and nothing else — no file left over from the spoken lines removed
/// in D-130, no synthesis standing in for a colour (a colour is ambient, D-066).
@MainActor
final class BotColourPaletteTests: XCTestCase {

    /// The approved takes, by name in the bundle.
    static let approved: Set<String> = [
        "vob_rock_hmm_01", "vob_rock_mh_01", "vob_novice_nervous_laugh_01", "vob_aggressor_chuckle_01",
        "vob_sky_rock_throat_01", "vob_sky_aggressor_tsk_01", "vob_sky_aggressor_hmpf_01", "vob_sky_novice_sigh_01",
        "vob_clock_professor_amused_01",
    ]

    private func audioDir() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Audio")
    }

    // MARK: - Files, catalog, palettes

    func testTheBundleHoldsExactlyTheApprovedTakes() throws {
        let files = try FileManager.default.contentsOfDirectory(atPath: audioDir().path)
        let colour = Set(files.filter { $0.hasPrefix("vob_") }.map { $0.replacingOccurrences(of: ".mp3", with: "") })
        XCTAssertEqual(colour, Self.approved)
        // What stays: croupier voices and the room's noises.
        XCTAssertTrue(files.contains { $0.hasPrefix("vo_it_") }, "the croupiers' voices stay")
        XCTAssertTrue(files.contains("fx_roulette_presence_murmur.mp3"), "the room's presence effects stay")
    }

    func testThePalettesUseExactlyTheApprovedTakesAndTheCatalogKnowsThemAsAmbient() {
        let used = Set((CasinoAudio.riverwood.botVoices.all + CasinoAudio.skypool.botVoices.all
                        + MachiavelliVoices.clockTower.all).map(\.rawValue))
        XCTAssertEqual(used, Self.approved)
        let catalogued = Dictionary(uniqueKeysWithValues: SoundCatalog.all.map { ($0.id.rawValue, $0.category) })
        for name in Self.approved {
            XCTAssertEqual(catalogued[name], .botVoice, "\(name) must be catalogued as an ambient voice")
        }
        XCTAssertEqual(Set(SoundCatalog.all.map(\.id.rawValue).filter { $0.hasPrefix("vob_") }), Self.approved,
                       "no colour slot without an approved file")
    }

    /// Each take at the moment the user's verdict and the catalog draft give it (D-134).
    func testEachTakeIsAtItsMoment() {
        let r = BotVoices.riverwood, s = BotVoices.skypool
        XCTAssertEqual(r.takes(.rock, .quietAction), [SoundCatalog.vobRockHmm1, SoundCatalog.vobRockMh1])
        XCTAssertEqual(r.takes(.novice, .bigCall), [SoundCatalog.vobNoviceNervousLaugh1])
        XCTAssertEqual(r.takes(.aggressor, .wonHand), [SoundCatalog.vobAggressorChuckle1],
                       "the long chuckle goes where it delays nothing (D-133)")
        XCTAssertTrue(r.takes(.aggressor, .betOrRaise).isEmpty)
        XCTAssertEqual(s.takes(.rock, .quietAction), [SoundCatalog.vobSkyRockThroat1])
        XCTAssertEqual(s.takes(.aggressor, .betOrRaise), [SoundCatalog.vobSkyAggressorTsk1, SoundCatalog.vobSkyAggressorHmpf1])
        XCTAssertEqual(s.takes(.novice, .lostHand), [SoundCatalog.vobSkyNoviceSigh1])
        XCTAssertEqual(MachiavelliVoices.clockTower.takes(.professor, .rearranged), [SoundCatalog.vobClockProfessorAmused1])
        XCTAssertTrue(MachiavelliVoices.clockTower.takes(.student, .placed).isEmpty, "the Student has no approved take")
        XCTAssertTrue(MachiavelliVoices.clockTower.takes(.adult, .placed).isEmpty, "the Librarian has no approved take")
    }

    /// The sounds on an action are short enough to sit inside the bot's thinking pause, or
    /// nearly: none longer than 0.8 s (D-133). The long ones are at the end of a hand.
    func testActionSoundsAreShort() {
        for (voices, moments) in [(BotVoices.riverwood, [BotMoment.quietAction, .bigCall, .betOrRaise]),
                                  (BotVoices.skypool, [BotMoment.quietAction, .bigCall, .betOrRaise])] {
            for c in [BotCharacter.novice, .rock, .aggressor] {
                for m in moments {
                    for id in voices.takes(c, m) {
                        let url = audioDir().appendingPathComponent("\(id.rawValue).mp3")
                        let seconds = (try? AVAudioPlayer(contentsOf: url))?.duration ?? 0
                        XCTAssertLessThanOrEqual(seconds, 0.8, "\(id.rawValue) is \(seconds) s long, on an action")
                    }
                }
            }
        }
    }

    // MARK: - A real session

    /// Built and played outside the main actor, so the driver has one owner (D-116).
    nonisolated static func session(_ personalities: [Personality], seed: UInt64, hands: Int) async throws -> [EventPayload] {
        var seats = [SeatAssignment(position: 0, playerID: 0, chips: 4000,
                                    provider: BotActionProvider(HeuristicBot(personality: .conservativeRock,
                                                                             seed: seed &+ 4, equitySamples: 30)))]
        for (i, p) in personalities.enumerated() {
            seats.append(SeatAssignment(position: i + 1, playerID: i + 1, chips: 4000,
                                        provider: BotActionProvider(HeuristicBot(personality: p, seed: seed &+ UInt64(i),
                                                                                 equitySamples: 30))))
        }
        let driver = SessionDriver(capacity: 4, seats: seats, buttonPosition: 0, smallBlind: 20, bigBlind: 40, seed: seed)
        let stream = await driver.events(as: .spectator)
        _ = try await driver.run(maxHands: hands)
        await driver.endSession()
        var events: [EventPayload] = []
        for await e in stream { events.append(e.payload) }
        return events
    }

    /// The whole Texas colour path of a session, as `TableViewModel` drives it: the colour
    /// of an action at the start of the thinking pause, the reaction after the pot. Only
    /// approved takes play, and the only syntheses are the actions' attributions.
    func testARealSessionPlaysOnlyApprovedTakesAndSynthesisesNothingInTheirPlace() async throws {
        let events = try await Self.session(WorldPersonalities.classic, seed: 42, hands: 8)
        let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
        for palette in [CasinoAudio.riverwood, .skypool] {
            let audio = RecordingAudioService()
            let colour = BotColour(heroSeatID: 0, characters: characters, seed: 5, voices: palette.botVoices, odds: .always)
            let queue = AnnouncementQueue()
            queue.voiceOverOverride = false
            queue.interAnnouncementGap = 0
            var synths: [String] = []
            queue.synthesisObserver = { synths.append($0) }
            let conductor = SpeechConductor(audio: audio, queue: queue)

            var attributions: [String] = []
            for e in events {
                // The table goes at the pace of the ear: one event, then a quiet channel.
                // Without this the whole session lands at once and the budget sheds the
                // lowest priority first — the colour (D-085).
                var waited = 0
                while !(conductor.isIdle && queue.isQuiet), waited < 100 {
                    try? await Task.sleep(nanoseconds: 2_000_000); waited += 1
                }
                if case let .handBegan(_, _, _, _, _, _, _, seats) = e {
                    colour.handBegan(seats: seats.map { ($0.seatID, $0.chips) })
                }
                if case let .playerActed(seatID, action) = e, seatID != 0 {
                    if let sound = colour.action(seat: seatID, kind: action.colourKind, answering: false) {
                        conductor.say(lead: sound, leadCategory: .botVoice, priority: .low, yield: .toPromised)
                    }
                    let line = "attribution \(attributions.count)"
                    attributions.append(line)
                    conductor.say(lead: nil, synthesis: line, priority: .medium, reason: "opp-action")
                }
                if case let .handEnded(_, _, _, _, chips) = e, let sound = colour.handEnded(chips: chips) {
                    conductor.say(lead: sound, leadCategory: .botVoice, priority: .low, yield: .toAnyLine)
                }
            }
            try? await Task.sleep(nanoseconds: 300_000_000)

            XCTAssertFalse(audio.botVoicePlays.isEmpty, "\(palette.id): the colour never played")
            XCTAssertTrue(Set(audio.botVoicePlays.map(\.rawValue)).isSubset(of: Self.approved))
            XCTAssertTrue(Set(synths).isSubset(of: Set(attributions)),
                          "\(palette.id): nothing but the attributions is synthesised — no colour stand-in")
        }
    }
}

/// How often the opponents colour the hand at the shipping odds (D-133): measured on real
/// Texas sessions, the rate the session report quotes. The table-wide rhythm caps it at one
/// sound every three hands; the target is one every four or five.
@MainActor
final class BotColourFrequencyTests: XCTestCase {

    private func rate(_ voices: BotVoices, _ personalities: [Personality]) async throws -> (hands: Int, sounds: Int, byMoment: [String: Int]) {
        var hands = 0, sounds = 0
        var byMoment: [String: Int] = [:]
        for run in 0..<6 {
            let events = try await BotColourPaletteTests.session(personalities, seed: UInt64(100 + run), hands: 40)
            let colour = BotColour(heroSeatID: 0, characters: [1: .novice, 2: .rock, 3: .aggressor],
                                   seed: UInt64(run), voices: voices, odds: .standard)
            var answered = false
            for e in events {
                switch e {
                case let .handBegan(_, _, _, _, _, _, _, s):
                    hands += 1; answered = false
                    colour.handBegan(seats: s.map { ($0.seatID, $0.chips) })
                case let .playerActed(seat, action):
                    if seat == 0 { answered = true; continue }
                    // The first opponent action after the player's own answers it (D-120).
                    let answers = answered
                    answered = false
                    if let s = colour.action(seat: seat, kind: action.colourKind, answering: answers) {
                        sounds += 1; byMoment["\(s.rawValue)", default: 0] += 1
                    }
                case let .handEnded(_, _, _, _, chips):
                    if let s = colour.handEnded(chips: chips) { sounds += 1; byMoment["\(s.rawValue)", default: 0] += 1 }
                default: break
                }
            }
        }
        return (hands, sounds, byMoment)
    }

    func testTheRateStaysUnderTheTableRhythm() async throws {
        try extendedTier("statistical: 480 full Texas hands played by the bots")
        for (name, voices, people) in [("riverwood", BotVoices.riverwood, WorldPersonalities.classic),
                                        ("skypool", BotVoices.skypool, WorldPersonalities.skypool)] {
            let r = try await rate(voices, people)
            let perHand = Double(r.sounds) / Double(max(1, r.hands))
            print(String(format: "COLOUR-RATE %@ hands=%d sounds=%d perHand=%.3f oneEvery=%.1f %@",
                         name, r.hands, r.sounds, perHand, perHand > 0 ? 1 / perHand : 0,
                         r.byMoment.sorted { $0.key < $1.key }.description))
            XCTAssertGreaterThan(r.sounds, 0, "\(name): the colour never sounds")
            XCTAssertLessThanOrEqual(perHand, 1.0 / 3.0 + 0.01, "\(name): more than the rhythm allows")
        }
    }
}
