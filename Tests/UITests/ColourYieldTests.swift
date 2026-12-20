import XCTest
@testable import UI
import Audio

/// A colour sound gives up its turn rather than stand in front of what matters (D-133).
/// It is judged when its turn comes — after the line in progress has finished — on what
/// is waiting then.
@MainActor
final class ColourYieldTests: XCTestCase {

    private let colour = SoundID("vob_test_colour")

    private func rig() -> (RecordingAudioService, AnnouncementQueue, SpeechConductor, () -> [String], () -> [String]) {
        let audio = RecordingAudioService()
        let queue = AnnouncementQueue()
        queue.voiceOverOverride = false
        var synths: [String] = []
        queue.synthesisObserver = { synths.append($0) }
        let conductor = SpeechConductor(audio: audio, queue: queue)
        var yielded: [String] = []
        conductor.yieldObserver = { id, to in yielded.append("\(id)>\(to)") }
        return (audio, queue, conductor, { synths }, { yielded })
    }
    private func drain() async { try? await Task.sleep(nanoseconds: 250_000_000) }

    func testOnAFreeChannelTheColourPlays() async {
        let (audio, _, conductor, _, yielded) = rig()
        conductor.say(lead: colour, leadCategory: .botVoice, priority: .low, yield: .toAnyLine)
        await drain()
        XCTAssertEqual(audio.botVoicePlays, [colour])
        XCTAssertTrue(yielded().isEmpty)
    }

    /// The reaction after the pot conclusion: if, when its turn comes, the next hand has
    /// already something to say, it is dropped.
    func testAHandEndColourYieldsToAnyLineWaiting() async {
        let (audio, _, conductor, synths, yielded) = rig()
        conductor.say(lead: nil, synthesis: "ha vinto il Novizio", priority: .medium, reason: "pot")
        conductor.say(lead: colour, leadCategory: .botVoice, priority: .low, yield: .toAnyLine)
        conductor.say(lead: nil, synthesis: "nuova mano", priority: .medium, reason: "hand-start")
        await drain()
        XCTAssertEqual(audio.botVoicePlays, [], "the colour stood in front of a waiting line")
        XCTAssertEqual(synths(), ["ha vinto il Novizio", "nuova mano"])
        XCTAssertEqual(yielded(), ["vob_test_colour>line"])
    }

    /// An action's colour yields only to a PROMISED line; an ordinary attribution behind it
    /// is what it colours.
    func testAnActionColourYieldsOnlyToAPromisedLine() async {
        let (audio, _, conductor, _, _) = rig()
        conductor.say(lead: colour, leadCategory: .botVoice, priority: .low, yield: .toPromised)
        conductor.say(lead: nil, synthesis: "giocatore 2 rilancia a 60", priority: .low, reason: "opp-action")
        await drain()
        XCTAssertEqual(audio.botVoicePlays, [colour], "an ordinary attribution behind it does not stop it")

        let (audio2, _, conductor2, synths2, yielded2) = rig()
        conductor2.say(lead: nil, synthesis: "giocatore 1 passa", priority: .low, reason: "opp-action")
        conductor2.say(lead: colour, leadCategory: .botVoice, priority: .low, yield: .toPromised)
        conductor2.say(lead: nil, synthesis: "le tue carte: asso e re", priority: .high, reason: "hero-cards")
        await drain()
        XCTAssertEqual(audio2.botVoicePlays, [], "the colour stood in front of the player's own cards")
        XCTAssertEqual(synths2(), ["giocatore 1 passa", "le tue carte: asso e re"])
        XCTAssertEqual(yielded2(), ["vob_test_colour>promised"])
    }

    /// An ordinary croupier clip never yields: only the colour does.
    func testACroupierClipNeverYields() async {
        let (audio, _, conductor, _, _) = rig()
        conductor.say(lead: nil, synthesis: "prima", priority: .medium)
        conductor.say(lead: SoundCatalog.voFlop, priority: .medium)
        conductor.say(lead: nil, synthesis: "dopo", priority: .high)
        await drain()
        XCTAssertEqual(audio.croupierPlays, [SoundCatalog.voFlop])
    }
}
