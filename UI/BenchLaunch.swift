// BenchLaunch.swift
// =====================================================================
// Launch-argument seams for the END-TO-END BENCH (D-114). The bench drives the
// real app — real driver, real pacing, real spoken channel, VoiceOver on — from
// a UI test, on a simulator or on the phone. It needs three things the shipping
// app has no reason to expose, and it gets them here, in one place:
//
//   -benchLabel <text>          name this run in the diagnostic trace header, and
//                               record even if `DebugFlags.diagnostics` is off —
//                               so the bench outlives that temporary flag
//   -benchSeed <n>              deal from this seed. The bench picks a new one for
//                               every run and writes it down, so a failing run can
//                               be replayed with the same cards
//   -benchVoiceOverMode on|off  the app's own VoiceOver mode for THIS launch only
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

    /// The argument following `flag`, if both are present.
    static func value(after flag: String,
                      in arguments: [String] = ProcessInfo.processInfo.arguments) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }
}
