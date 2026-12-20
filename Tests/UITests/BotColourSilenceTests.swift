import XCTest
@testable import UI
import GameWorld
import GameEngine
import Audio

/// The opponents' spoken colour lines are gone (D-130): fourteen `vob_*` files and their
/// slots removed, the mechanism kept with every slot empty. These tests pin what the
/// player hears at the tables meanwhile: NOTHING where a line used to be — no clip, and
/// above all no synthesis standing in for it (a colour is ambient, D-066). The action's
/// attribution ("giocatore 2 rilancia") is information and still speaks, at once.
@MainActor
final class BotColourSilenceTests: XCTestCase {

    // MARK: - Files and catalog

    private func audioDir() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Audio")
    }

    func testNoOpponentVoiceFileIsBundled() throws {
        let files = try FileManager.default.contentsOfDirectory(atPath: audioDir().path)
        XCTAssertEqual(files.filter { $0.hasPrefix("vob_") }, [],
                       "the opponents' spoken lines were removed (D-130)")
        // What stays: croupier voices and the room's noises.
        XCTAssertTrue(files.contains { $0.hasPrefix("vo_it_") }, "the croupiers' voices stay")
        XCTAssertTrue(files.contains("fx_roulette_presence_murmur.mp3"), "the room's presence effects stay")
    }

    func testCatalogHasNoRiverwoodOrSkypoolColourSlot() {
        let colour = SoundCatalog.all.map(\.id.rawValue).filter { $0.hasPrefix("vob_") }
        XCTAssertTrue(colour.allSatisfy { $0.hasPrefix("vob_clock_") },
                      "only the ClockTower's never-produced slots remain: \(colour)")
    }

    func testEveryCasinoPaletteHasNoBotColour() {
        for (id, palette) in CasinoAudio.registry {
            XCTAssertTrue(palette.botVoices.isSilent, "\(id) still declares a bot colour sound")
        }
    }

    // MARK: - No table proposes a sound

    func testNoPokerPaletteProposesASound() {
        for voices in [CasinoAudio.riverwood.botVoices, CasinoAudio.skypool.botVoices] {
            let c = BotColour(heroSeatID: 0, characters: [1: .novice, 2: .rock, 3: .aggressor], seed: 7,
                              voices: voices, odds: .always)
            for _ in 0..<40 {
                c.handBegan(seats: (0...3).map { ($0, 1000) })
                for seat in 1...3 {
                    XCTAssertNil(c.action(seat: seat, kind: .betOrRaise(amount: 40), answering: false))
                    XCTAssertNil(c.action(seat: seat, kind: .call(amount: 600), answering: false))
                    XCTAssertNil(c.action(seat: seat, kind: .check, answering: false))
                }
                XCTAssertNil(c.handEnded(chips: [1: 1200, 2: 800, 3: 1000]))
            }
        }
    }

    // MARK: - A real session: no colour played, no synthesis in its place

    private func bot(_ p: Personality, _ s: UInt64) -> BotActionProvider {
        BotActionProvider(HeuristicBot(personality: p, seed: s, equitySamples: 30))
    }

    private func runSession() async throws -> [EventPayload] {
        let driver = SessionDriver(capacity: 4, seats: [
            SeatAssignment(position: 0, playerID: 0, chips: 300, provider: bot(.conservativeRock, 4)),
            SeatAssignment(position: 1, playerID: 1, chips: 300, provider: bot(.eagerNovice, 1)),
            SeatAssignment(position: 2, playerID: 2, chips: 300, provider: bot(.conservativeRock, 2)),
            SeatAssignment(position: 3, playerID: 3, chips: 300, provider: bot(.hotAggressor, 3)),
        ], buttonPosition: 0, smallBlind: 10, bigBlind: 20, seed: 42)
        let stream = await driver.events(as: .spectator)
        _ = try await driver.run(maxHands: 8)
        await driver.endSession()
        var events: [EventPayload] = []
        for await e in stream { events.append(e.payload) }
        return events
    }

    /// The whole Texas audio path of a session, as `TableViewModel` drives it: the
    /// director, and every opponent action through the colour and the conductor. With the
    /// real palettes nothing `.botVoice` plays, and the only syntheses are the actions'
    /// attributions — the same text, one for one.
    func testRealSessionPlaysNoColourAndSynthesisesNothingInItsPlace() async throws {
        let events = try await runSession()
        let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
        for palette in [CasinoAudio.riverwood, .skypool] {
            let audio = RecordingAudioService()
            let director = AudioDirector(audio: audio, heroSeatID: 0, fastMode: true, ambient: palette.ambient)
            let colour = BotColour(heroSeatID: 0, characters: characters, seed: 5, voices: palette.botVoices)
            let queue = AnnouncementQueue()
            queue.voiceOverOverride = false
            var synths: [String] = []
            queue.synthesisObserver = { synths.append($0) }
            let conductor = SpeechConductor(audio: audio, queue: queue)

            var attributions: [String] = []
            for e in events {
                director.handle(e)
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

            XCTAssertFalse(attributions.isEmpty, "the session must have opponent actions to check")
            XCTAssertEqual(audio.botVoicePlays, [], "\(palette.id): no bot colour may play")
            XCTAssertTrue(Set(synths).isSubset(of: Set(attributions)),
                          "\(palette.id): nothing but the attributions is synthesised — no colour stand-in")
        }
    }
}
