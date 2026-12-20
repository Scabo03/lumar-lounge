@testable import UI
import Audio

/// Stand-in colour sounds for the bots (D-130, D-133). The tests that prove the MECHANISM
/// (the rhythm, the moments, never twice in a row, never on the answer) fill every moment
/// with these ids, which name no file and belong to no casino, so they hold whatever the
/// real palettes contain.
extension BotVoices {
    static let fixture = BotVoices([
        .rock: [.quietAction: [SoundID("vob_test_rock_a"), SoundID("vob_test_rock_b")]],
        .novice: [.bigCall: [SoundID("vob_test_novice_nervous")],
                  .betOrRaise: [SoundID("vob_test_novice_excited")],
                  .wonHand: [SoundID("vob_test_novice_won")],
                  .lostHand: [SoundID("vob_test_novice_lost")]],
        .aggressor: [.betOrRaise: [SoundID("vob_test_aggressor_a"), SoundID("vob_test_aggressor_b")],
                     .wonHand: [SoundID("vob_test_aggressor_won")]],
    ])
}

extension MachiavelliVoices {
    static let fixture = MachiavelliVoices([
        .professor: [.rearranged: [SoundID("vob_test_professor_shift")], .wentOut: [SoundID("vob_test_professor_out")]],
        .student: [.placed: [SoundID("vob_test_student_placed")]],
    ])
}

/// Every moment sounds and the table-wide rhythm is the shipping one: to test the rhythm.
extension BotColourOdds {
    static let certain = BotColourOdds(chances: Dictionary(uniqueKeysWithValues:
        [BotCharacter.novice, .rock, .aggressor].map { c in
            (c, Dictionary(uniqueKeysWithValues: BotMoment.allCases.map { ($0, 1.0) }))
        }), silentHandsAfter: BotColourOdds.standard.silentHandsAfter)
}
