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

    // MARK: - The chatter offers no lead, at any table

    func testTexasChatterIsSilentInBothCasinos() {
        for voices in [BotVoices.riverwood, .skypool] {
            let chatter = BotChatter(heroSeatID: 0, characters: [1: .novice, 2: .rock, 3: .aggressor],
                                     seed: 7, voices: voices)
            chatter.handBegan(seats: (0...3).map { SeatSnapshot(seatID: $0, position: $0, chips: 1000) })
            for _ in 0..<40 {
                for seat in 1...3 {
                    XCTAssertNil(chatter.actionVoice(seat: seat, action: .raised(to: 60, amount: 40, isAllIn: false)))
                    XCTAssertNil(chatter.actionVoice(seat: seat, action: .called(amount: 600, isAllIn: false)))
                }
            }
        }
    }

    func testDrawChatterIsSilent() {
        let chatter = DrawBotChatter(heroSeatID: 0, characters: [1: .novice, 2: .rock, 3: .aggressor], seed: 7)
        chatter.handBegan(seats: (0...3).map { DrawSeatSnapshot(seatID: $0, position: $0, chips: 1000) })
        for _ in 0..<40 {
            for seat in 1...3 {
                XCTAssertNil(chatter.actionVoice(seat: seat, action: .raised(amount: 40, isAllIn: false)))
                XCTAssertNil(chatter.actionVoice(seat: seat, action: .called(amount: 600, isAllIn: false)))
            }
        }
    }

    func testOmahaChatterIsSilent() {
        let chatter = OmahaBotChatter(heroSeatID: 0, characters: [1: .novice, 2: .rock, 3: .aggressor], seed: 7)
        chatter.handBegan(seats: (0...3).map { OmahaSeatSnapshot(seatID: $0, position: $0, chips: 1000) })
        for _ in 0..<40 {
            for seat in 1...3 {
                XCTAssertNil(chatter.actionVoice(seat: seat, action: .raised(to: 60, amount: 40, isAllIn: false)))
                XCTAssertNil(chatter.actionVoice(seat: seat, action: .called(amount: 600, isAllIn: false)))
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
    /// director's hand-end reactions, and every opponent action through the chatter and
    /// the conductor. With the real palettes nothing `.botVoice` plays, and the only
    /// syntheses are the actions' attributions — the same text, one for one.
    func testRealSessionPlaysNoColourAndSynthesisesNothingInItsPlace() async throws {
        let events = try await runSession()
        let characters: [Int: BotCharacter] = [1: .novice, 2: .rock, 3: .aggressor]
        for palette in [CasinoAudio.riverwood, .skypool] {
            let audio = RecordingAudioService()
            let director = AudioDirector(audio: audio, heroSeatID: 0, characters: characters, seed: 5,
                                         fastMode: true, ambient: palette.ambient, voices: palette.botVoices)
            let chatter = BotChatter(heroSeatID: 0, characters: characters, seed: 5, voices: palette.botVoices)
            let queue = AnnouncementQueue()
            queue.voiceOverOverride = false
            var synths: [String] = []
            queue.synthesisObserver = { synths.append($0) }
            let conductor = SpeechConductor(audio: audio, queue: queue)

            var attributions: [String] = []
            for e in events {
                director.handle(e)
                if case let .handBegan(_, _, _, _, _, _, _, seats) = e { chatter.handBegan(seats: seats) }
                if case let .playerActed(seatID, action) = e, seatID != 0 {
                    let line = "attribution \(attributions.count)"
                    attributions.append(line)
                    conductor.say(lead: chatter.actionVoice(seat: seatID, action: action), leadCategory: .botVoice,
                                  synthesis: line, priority: .medium, reason: "opp-action")
                }
            }
            try? await Task.sleep(nanoseconds: 300_000_000)

            XCTAssertFalse(attributions.isEmpty, "the session must have opponent actions to check")
            XCTAssertEqual(audio.botVoicePlays, [], "\(palette.id): no bot colour may play (D-130)")
            XCTAssertTrue(Set(synths).isSubset(of: Set(attributions)),
                          "\(palette.id): nothing but the attributions is synthesised — no colour stand-in")
        }
    }
}
