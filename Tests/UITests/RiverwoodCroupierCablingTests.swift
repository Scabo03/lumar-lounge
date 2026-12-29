import XCTest
@testable import UI
import Audio
import GameWorld

/// The cabling of the Riverwood croupier's new voice (D-151): the phrases of the three
/// tutorials and the twenty table announcements. A file that was forgotten, or renamed
/// wrongly, must fail loudly here — in the app it would only fall back to synthesis, and
/// nobody would know why the croupier's voice had changed in the middle of a lesson.
///
/// What this proves is that the files are WHERE the code looks for them and are the ones
/// the recipes describe. It does not prove how they sound: that is the user's, playing
/// (D-145).
final class RiverwoodCroupierCablingTests: XCTestCase {

    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private static let audio = root.appendingPathComponent("Resources/Audio")
    private static let recipes = root.appendingPathComponent("docs/audio/riverwood-croupier")

    private func exists(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: Self.audio.appendingPathComponent("\(name).mp3").path)
    }

    private static let italian: [String: String] = {
        let url = root.appendingPathComponent("Resources/it.lproj/Localizable.strings")
        return (NSDictionary(contentsOf: url) as? [String: String]) ?? [:]
    }()

    private struct Outcome: Decodable {
        struct Sample: Decodable {
            let file: String
            let text: String
            let seed: Int?
            let delivered: Bool
        }
        let samples: [Sample]
    }
    private struct Requests: Decodable {
        struct Sample: Decodable { let file: String; let text: String; let seed: Int }
        let samples: [Sample]
    }

    private func decode<T: Decodable>(_ type: T.Type, _ name: String) throws -> T {
        try JSONDecoder().decode(type, from: Data(contentsOf: Self.recipes.appendingPathComponent(name)))
    }

    // MARK: - The tutorials' phrases

    /// Every clip a phrase of the three tutorials names is in the bundle's folder.
    func testEveryPhraseOfTheThreeTutorialsHasItsFile() {
        let clips = Set(Self.italian.filter { $0.key.hasPrefix("tutorial.") && $0.key.hasSuffix(".clip") }.values)
        XCTAssertGreaterThan(clips.count, 200, "the three scripts name more than two hundred distinct clips")
        let missing = clips.filter { !exists($0) }.sorted()
        XCTAssertTrue(missing.isEmpty, "\(missing.count) phrase(s) name a clip that is not in Resources/Audio: \(missing.prefix(8))")
    }

    /// …and no tutorial clip lies there that no phrase names: a text that changed leaves its
    /// old recording behind, and it would ship in the app for nothing.
    func testNoTutorialClipIsLeftWithoutAPhrase() throws {
        let named = Set(Self.italian.filter { $0.key.hasSuffix(".clip") }.values)
        let onDisk = try FileManager.default.contentsOfDirectory(atPath: Self.audio.path)
            .filter { $0.hasPrefix("tut_") && $0.hasSuffix(".mp3") }.map { String($0.dropLast(4)) }
        let orphans = onDisk.filter { !named.contains($0) }.sorted()
        XCTAssertTrue(orphans.isEmpty, "tutorial clips no phrase names: \(orphans.prefix(8))")
    }

    /// Each file has its written recipe, and the recipe is the one that was asked for: same
    /// text as the request, delivered, with the seed that makes it again.
    func testEveryFileHasTheRecipeThatMakesItAgain() throws {
        for lot in ["texas", "draw", "blackjack"] {
            let asked = try decode(Requests.self, "frasi-\(lot).json")
            let made = try decode(Outcome.self, "esito-\(lot).json")
            let outcome = Dictionary(uniqueKeysWithValues: made.samples.map { ($0.file, $0) })
            XCTAssertEqual(asked.samples.count, made.samples.count, "\(lot): requests and outcomes differ in number")
            for request in asked.samples {
                guard let result = outcome[request.file] else { XCTFail("\(request.file) has no outcome"); continue }
                XCTAssertEqual(result.text, request.text, "\(request.file) was made from another text: make it again")
                XCTAssertTrue(result.delivered, "\(request.file) was not delivered")
                XCTAssertNotNil(result.seed, "\(request.file) has no seed written")
                XCTAssertTrue(exists(request.file), "\(request.file) is not in Resources/Audio")
            }
        }
    }

    // MARK: - The table's announcements

    /// The twenty announcements of the table: all there, all made with the recipe.
    func testTheTwentyTableAnnouncementsAreThereAndHaveTheirRecipe() throws {
        let asked = try decode(Requests.self, "annunci-tavolo.json")
        let made = try decode(Outcome.self, "esito-annunci-tavolo.json")
        XCTAssertEqual(asked.samples.count, 20)
        let outcome = Dictionary(uniqueKeysWithValues: made.samples.map { ($0.file, $0) })
        for request in asked.samples {
            XCTAssertTrue(exists(request.file), "\(request.file) is not in Resources/Audio")
            XCTAssertEqual(outcome[request.file]?.text, request.text, "\(request.file) was made from another text")
            XCTAssertEqual(outcome[request.file]?.delivered, true, "\(request.file) was not delivered")
        }
    }

    /// The cues the three games' speech maps can ask the Riverwood's croupier for are exactly
    /// the twenty that were made: none is left on the old voice, none on synthesis.
    func testEveryCueTheRiverwoodsTablesAskForWasMade() throws {
        let made = Set(try decode(Requests.self, "annunci-tavolo.json").samples.map(\.file))
        let cues: [SoundID] = [
            SoundCatalog.voHandStart, SoundCatalog.voBlindSmall, SoundCatalog.voBlindBig, SoundCatalog.voRoleButton,
            SoundCatalog.voHighStakes, SoundCatalog.voFlop, SoundCatalog.voTurn, SoundCatalog.voRiver,
            SoundCatalog.voShowdown, SoundCatalog.voActionAllIn, SoundCatalog.voPotAwarded, SoundCatalog.voSplitPot,
            SoundCatalog.voYourTurn,
            SoundCatalog.voAnte, SoundCatalog.voDrawPhase, SoundCatalog.voPassAndOut, SoundCatalog.voCarriedPot,
            SoundCatalog.voOpenersDisqualified, SoundCatalog.voHighStakesDraw,
            SoundCatalog.voBjShuffle,
        ]
        XCTAssertEqual(Set(cues.map(\.rawValue)), made)
        for cue in cues {
            XCTAssertEqual(CasinoAudio.riverwood.croupier(cue).sound, cue, "the Riverwood plays \(cue.rawValue) as it is")
        }
    }

    /// What VoiceOver adds after the two clips that cannot say everything carries its number,
    /// in both languages (D-151).
    func testThePartsSaidAfterAClipCarryTheirNumber() {
        let english = (NSDictionary(contentsOf: Self.root.appendingPathComponent("Resources/en.lproj/Localizable.strings"))
                       as? [String: String]) ?? [:]
        for key in ["draw.announce.carried.amount", "draw.announce.disqualified.who"] {
            XCTAssertEqual(Self.italian[key]?.contains("%d"), true, "\(key) in Italian")
            XCTAssertEqual(english[key]?.contains("%d"), true, "\(key) in English")
        }
    }

    /// The other casinos' croupiers were not touched: the Skypool's shuffle line is still not
    /// recorded, so its blackjack table says nothing there (D-151).
    func testTheSkypoolsShuffleIsStillNotRecorded() {
        XCTAssertFalse(exists(SoundCatalog.voSkyBjShuffle.rawValue))
    }
}
