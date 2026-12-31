import XCTest
@testable import UI
import Audio
import GameWorld

/// The cabling of the croupiers' voices: the phrases of the tutorials, lot by lot — the
/// Riverwood's three (D-151), the Skypool's Omaha (D-158) — and the Riverwood's twenty table
/// announcements. A file that was forgotten, or renamed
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
    private static let audioDocs = root.appendingPathComponent("docs/audio")
    private static let recipes = audioDocs.appendingPathComponent("riverwood-croupier")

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

    /// The lots of tutorial phrases: each game's, in the folder of the voice that tells it.
    private static let lots: [(folder: String, game: String)] = [
        ("riverwood-croupier", "texas"), ("riverwood-croupier", "draw"), ("riverwood-croupier", "blackjack"),
        ("skypool-croupier", "omaha"), ("clocktower-custode", "stud"), ("clocktower-custode", "machiavelli"),
    ]
    /// The lots whose phrases are still said by VoiceOver: written, in the app, and not yet
    /// voiced (meccanismo, §7.6). Listed here so that a lot cannot be half made without anyone
    /// noticing: a lot on synthesis has NO file in the bundle, a voiced one has them ALL.
    private static let onSynthesis: Set<String> = []

    private func clips(of game: String) -> Set<String> {
        Set(Self.italian.filter { $0.key.hasPrefix("tutorial.\(game).") && $0.key.hasSuffix(".clip") }.values)
    }

    /// Every clip a phrase of a voiced tutorial names is in the bundle's folder.
    func testEveryPhraseOfAVoicedTutorialHasItsFile() {
        var voiced = 0
        for lot in Self.lots where !Self.onSynthesis.contains(lot.game) {
            let named = clips(of: lot.game)
            voiced += named.count
            let missing = named.filter { !exists($0) }.sorted()
            XCTAssertTrue(missing.isEmpty, "\(lot.game): \(missing.count) phrase(s) name a clip that is not in Resources/Audio: \(missing.prefix(8))")
        }
        XCTAssertGreaterThan(voiced, 200, "the scripts name more than two hundred clips")
    }

    /// A tutorial that has not been voiced yet has no clip at all: its croupier is VoiceOver
    /// from the first phrase to the last, never one voice and then another.
    func testATutorialStillOnSynthesisHasNoClipInTheBundle() {
        for lot in Self.lots where Self.onSynthesis.contains(lot.game) {
            let own = clips(of: lot.game).filter { $0.contains("_\(lot.game)_") }
            XCTAssertFalse(own.isEmpty, "\(lot.game) names its clips even before they are made")
            let made = own.filter(exists).sorted()
            XCTAssertTrue(made.isEmpty, "\(lot.game) is declared on synthesis and has \(made.count) clip(s): \(made.prefix(5))")
            let outcome = Self.audioDocs.appendingPathComponent("\(lot.folder)/esito-\(lot.game).json").path
            XCTAssertFalse(FileManager.default.fileExists(atPath: outcome), "\(lot.game): an outcome without its files")
        }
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
        for lot in Self.lots where !Self.onSynthesis.contains(lot.game) {
            let folder = Self.audioDocs.appendingPathComponent(lot.folder)
            let asked = try JSONDecoder().decode(Requests.self, from: Data(contentsOf: folder.appendingPathComponent("frasi-\(lot.game).json")))
            let made = try JSONDecoder().decode(Outcome.self, from: Data(contentsOf: folder.appendingPathComponent("esito-\(lot.game).json")))
            let outcome = Dictionary(uniqueKeysWithValues: made.samples.map { ($0.file, $0) })
            XCTAssertEqual(asked.samples.count, made.samples.count, "\(lot.game): requests and outcomes differ in number")
            for request in asked.samples {
                guard let result = outcome[request.file] else { XCTFail("\(request.file) has no outcome"); continue }
                XCTAssertEqual(result.text, request.text, "\(request.file) was made from another text: make it again")
                XCTAssertTrue(result.delivered, "\(request.file) was not delivered")
                XCTAssertNotNil(result.seed, "\(request.file) has no seed written")
                XCTAssertTrue(exists(request.file), "\(request.file) is not in Resources/Audio")
            }
        }
    }

    /// Every lot of requests names the recipe of its own voice, and that recipe is written.
    func testEveryLotNamesTheRecipeOfItsVoice() throws {
        struct Named: Decodable { let ricetta: String }
        for lot in Self.lots {
            let folder = Self.audioDocs.appendingPathComponent(lot.folder)
            let asked = try JSONDecoder().decode(Named.self, from: Data(contentsOf: folder.appendingPathComponent("frasi-\(lot.game).json")))
            XCTAssertEqual(asked.ricetta, "\(lot.folder)-v1", "\(lot.game)")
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

    // MARK: - The Skypool's and the ClockTower's tables (D-162)

    private struct TableRequests: Decodable {
        struct Sample: Decodable {
            let file: String
            let text: String
            let copia_di: String?
            let collegato: Bool?
        }
        let ricetta: String
        let samples: [Sample]
    }

    private func tableLot(_ folder: String) throws -> (asked: TableRequests, made: [String: Outcome.Sample]) {
        let base = Self.audioDocs.appendingPathComponent(folder)
        let asked = try JSONDecoder().decode(TableRequests.self, from: Data(contentsOf: base.appendingPathComponent("annunci-tavolo.json")))
        let made = try JSONDecoder().decode(Outcome.self, from: Data(contentsOf: base.appendingPathComponent("esito-annunci-tavolo.json")))
        return (asked, Dictionary(uniqueKeysWithValues: made.samples.map { ($0.file, $0) }))
    }

    /// The announcements of the two other casinos' tables: every file that is wired is there,
    /// made from the text of its request with the recipe of its casino's voice. A request that
    /// is a copy of another is that very file; one that was made and NOT wired is not there.
    func testTheOtherTablesAnnouncementsAreThereAndHaveTheirRecipe() throws {
        for (folder, files) in [("skypool-croupier", 14), ("clocktower-custode", 13)] {
            let (asked, made) = try tableLot(folder)
            XCTAssertEqual(asked.ricetta, "\(folder)-v1")
            XCTAssertEqual(asked.samples.count, files, folder)
            for request in asked.samples {
                if let source = request.copia_di {
                    XCTAssertNil(made[request.file], "\(request.file) is a copy: it was not asked for twice")
                    let copy = try Data(contentsOf: Self.audio.appendingPathComponent("\(request.file).mp3"))
                    let original = try Data(contentsOf: Self.audio.appendingPathComponent("\(source).mp3"))
                    XCTAssertEqual(copy, original, "\(request.file) is not the file of \(source)")
                    XCTAssertEqual(asked.samples.first { $0.file == source }?.text, request.text, "a copy says the same words")
                    continue
                }
                XCTAssertEqual(made[request.file]?.text, request.text, "\(request.file) was made from another text")
                XCTAssertEqual(made[request.file]?.delivered, true, "\(request.file) was not delivered")
                XCTAssertEqual(exists(request.file), request.collegato ?? true,
                               "\(request.file): in the bundle if wired, and only then")
            }
        }
    }

    /// Every cue the Skypool's tables can ask its croupier for was made again: none is left
    /// on the voice of before, so its clips may sound in its tutorial (D-140).
    func testEveryCueTheSkypoolsTablesAskForWasMade() throws {
        let made = Set(try tableLot("skypool-croupier").asked.samples.map(\.file))
        let defaults: [SoundID] = [
            SoundCatalog.voHandStart, SoundCatalog.voBlindSmall, SoundCatalog.voBlindBig, SoundCatalog.voRoleButton,
            SoundCatalog.voYourTurn, SoundCatalog.voFlop, SoundCatalog.voTurn, SoundCatalog.voRiver,
            SoundCatalog.voShowdown, SoundCatalog.voActionAllIn, SoundCatalog.voPotAwarded, SoundCatalog.voSplitPot,
            SoundCatalog.voHighStakes, SoundCatalog.voBjShuffle,
        ]
        let asked = Set(defaults.compactMap { CasinoAudio.skypool.croupier($0).sound?.rawValue })
        XCTAssertEqual(asked, made)
        XCTAssertTrue(asked.allSatisfy { $0.hasPrefix("vo_it_sky_") })
        // The reminder of the Pot Limit ceiling has a name and no code that plays it: not made.
        XCTAssertFalse(exists(SoundCatalog.voSkyPotLimit.rawValue))
    }

    /// The keeper's cues, at the Machiavelli and at the Stud. The clips his tables play are
    /// the ones that were made again; the three the Machiavelli names and nobody recorded
    /// (hand start, an opponent's draw, the end of a hand) and the player's own draw — made,
    /// and too long to be wired (D-126) — are still said by VoiceOver alone.
    func testEveryClipTheClockTowersTablesPlayWasMade() throws {
        let lot = try tableLot("clocktower-custode").asked.samples
        let wired = Set(lot.filter { $0.collegato ?? true }.map(\.file))
        let cues: [SoundID] = [
            SoundCatalog.voClockYourTurn, SoundCatalog.voClockMeld, SoundCatalog.voClockMatchEnd,
            SoundCatalog.voClockOpponentShift, SoundCatalog.voClockPlayerShift,
            SoundCatalog.voTowerNewHand, SoundCatalog.voTowerYourTurn, SoundCatalog.voTowerShowdown,
            SoundCatalog.voTowerPotAwarded, SoundCatalog.voTowerSplitPot, SoundCatalog.voTowerGameEnd,
            SoundCatalog.voTowerHousePrize,
        ]
        XCTAssertEqual(Set(cues.map(\.rawValue)), wired)
        for silent in [SoundCatalog.voClockHandStart, SoundCatalog.voClockDrew, SoundCatalog.voClockHandEnd,
                       SoundCatalog.voClockPlayerDrew, SoundCatalog.voClockPassed] {
            XCTAssertFalse(exists(silent.rawValue), "\(silent.rawValue) has no file: VoiceOver says the fact by itself")
        }
    }
}
