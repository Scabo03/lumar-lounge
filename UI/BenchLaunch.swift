// BenchLaunch.swift
// =====================================================================
// Launch-argument seams for the END-TO-END BENCH (D-114). The bench drives the
// real app — real driver, real pacing, real spoken channel, VoiceOver on — from
// a UI test, on a simulator or on the phone. It needs seven things the shipping
// app has no reason to expose, and it gets them here, in one place:
//
//   -benchLabel <text>          name this run in the diagnostic trace header, and
//                               record even if `DebugFlags.diagnostics` is off —
//                               so the bench outlives that temporary flag
//   -benchSeed <n>              deal from this seed. The bench picks a new one for
//                               every run and writes it down, so a failing run can
//                               be replayed with the same cards
//   -benchVoiceOverMode on|off  the app's own VoiceOver mode for THIS launch only
//   -benchConfirmWagerAfter <s> press Confirm on every blackjack wager box this many
//                               seconds after it opens: a finger FASTER than a UI test
//                               can be. With VoiceOver on, XCUITest waits for the app
//                               before every gesture — five seconds and more — and the
//                               race of D-122 lives in the first half second
//   -benchRaiseBurst <n>        when the raise box opens at the Texas table, press "+" n times,
//                               0.6 s apart, and confirm: the pace of the player's own fingers
//                               in the phone's trace, which a UI test cannot keep. iOS then
//                               still owes the last amount's finish when the next line is
//                               posted, and that is where one line was heard three times
//                               over (D-137)
//   -benchColour always         every opponent moment that has a colour sound plays it, and
//                               the table-wide rhythm (one per hand, two silent hands) is
//                               lifted (D-133): a short session then puts the colour on the
//                               spoken channel many times, so the judge can see that it never
//                               lands over a promised line. Every other rule of the colour holds
//   -benchTutorial offer|none   which tutorials the croupier still has to offer (D-150). A bench
//                               run starts from a throwaway store in which every tutorial has
//                               ALREADY been offered — otherwise the first session of every game
//                               would open on the offer instead of on a hand; `offer` makes them
//                               all due again, to play the offer itself. Never the player's own
//                               preferences
//   -benchTutorialYields on|off whether a phrase gives way to the cursor, for this launch (D-147)
//   -benchTextCeiling off       let the text of a table grow past the ceiling of D-129. The
//                               table does not stand up then: it is for the accessibility
//                               audit, which can only judge whether a text follows the
//                               player's size when nothing stops it from following
//
// WHAT THESE ARE NOT. They do not shorten a pause, skip a wait or soften a
// threshold: the bench exists to observe the rhythm the player gets, so nothing
// here may touch it. (`-uiTesting`, which the older structural tests pass, does
// collapse the pauses — the bench deliberately does not use it.)
//
// With no argument every value is nil and the app behaves exactly as shipped.

import Foundation

public enum BenchLaunch {

    /// The run's name in the trace header; non-nil also forces recording on.
    public static let label: String? = value(after: "-benchLabel")

    /// A fixed seed for the table's driver. nil → genuinely random (D-047).
    public static let seed: UInt64? = value(after: "-benchSeed").flatMap { UInt64($0) }

    /// Where the app's VoiceOver mode is read from and written to. Normally the
    /// standard defaults. Under `-benchVoiceOverMode` it is a throwaway domain
    /// primed with the requested value, so a bench run on the player's own phone
    /// can never overwrite the preference they actually chose.
    @MainActor public static let voiceOverModeStore: UserDefaults = {
        guard let requested = value(after: "-benchVoiceOverMode") else { return .standard }
        let domain = "lumar.bench.ephemeral"
        guard let store = UserDefaults(suiteName: domain) else { return .standard }
        store.removePersistentDomain(forName: domain)
        store.set(requested == "on", forKey: "lumar.app.voiceOverMode")
        return store
    }()

    /// How long after a wager box opens it is confirmed by itself. nil → never: only the
    /// player confirms. The press takes the same road as theirs, belt included (D-106).
    public static let confirmWagerAfter: TimeInterval? = value(after: "-benchConfirmWagerAfter").flatMap(TimeInterval.init)

    /// How many times "+" is pressed by itself when the raise box opens, before confirming.
    /// nil → never: only the player presses. The presses take the same road as theirs.
    public static let raiseBurst: Int? = value(after: "-benchRaiseBurst").flatMap(Int.init)

    /// Whether every colour moment sounds (D-133). false → the shipping odds.
    static let colourAlways = value(after: "-benchColour") == "always"

    /// Whether the tables' text ceiling is lifted (D-129). false → the app as shipped.
    static let textCeilingLifted = value(after: "-benchTextCeiling") == "off"

    /// Where the tutorials' progress is read from and written to (D-150). The player's own
    /// preferences, except in a run driven by a program — the bench, or the older structural
    /// tests (`-uiTesting`): those play against a throwaway domain in which every tutorial has
    /// been offered already, unless the run asks for the offer (`-benchTutorial offer`).
    @MainActor public static let tutorialStore: UserDefaults = {
        let arguments = ProcessInfo.processInfo.arguments
        let asked = value(after: "-benchTutorial")
        guard label != nil || asked != nil || arguments.contains("-uiTesting") else { return .standard }
        let domain = "lumar.bench.tutorial"
        guard let store = UserDefaults(suiteName: domain) else { return .standard }
        store.removePersistentDomain(forName: domain)
        if asked != "offer" {
            for game in TutorialGame.allCases {
                for casino in ["riverwood", "skypool", "clocktower"] {
                    store.set(true, forKey: "lumar.tutorial.\(casino).\(game.rawValue).offered")
                }
            }
        }
        if let yields = value(after: "-benchTutorialYields") {
            store.set(yields == "on", forKey: "lumar.tutorial.trial.yields")
        }
        return store
    }()

    /// Whether this is a run of the bench: the tutorial then shows where it stands to the
    /// program that plays it (`TutorialProbe`). Nothing of it exists for a player.
    static var isBenchRun: Bool { label != nil || value(after: "-benchTutorial") != nil }

    /// The argument following `flag`, if both are present.
    static func value(after flag: String,
                      in arguments: [String] = ProcessInfo.processInfo.arguments) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }
}
