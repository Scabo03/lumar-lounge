@testable import UI
import Audio

/// Stand-in colour sounds for the bots (D-130). Since the spoken lines were removed,
/// every casino's `BotVoices` is empty — the tables are silent where a line used to be.
/// The tests that prove the MECHANISM (deterministic, never twice in a row, never after
/// a bust, played as ambient audio before the attribution) fill the slots with these ids,
/// which name no file and belong to no casino.
extension BotVoices {
    static let fixture = BotVoices(
        noviceExcited: SoundID("vob_test_novice_excited"),
        noviceDisappointed: SoundID("vob_test_novice_disappointed"),
        noviceNervous: SoundID("vob_test_novice_nervous"),
        rockGrunt: SoundID("vob_test_rock_grunt"),
        aggressorConfident: SoundID("vob_test_aggressor_confident"),
        aggressorTaunt: SoundID("vob_test_aggressor_taunt"),
        aggressorBluffGiveaway: SoundID("vob_test_aggressor_bluff_giveaway"))
}
