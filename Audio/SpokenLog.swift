// SpokenLog.swift
// =====================================================================
// One DEBUG-gated switch for ALL audio-spoken logging (D-030/D-032): the engine's
// actual playbacks, the speech conductor's enqueues, and the announcement queue's
// posts/drops. Silent in release; the code stays in the repo for future debugging.
//
//   #if DEBUG
//   SpokenLog.enabled = true
//   #endif

import Foundation
#if DEBUG
import Synchronization
#endif

public enum SpokenLog {
    #if DEBUG
    /// Master switch. Set true to print every audio-spoken event with a timestamp.
    /// Backed by an atomic, so it is safe to flip and to read from anywhere (D-116).
    public static var enabled: Bool {
        get { flag.load(ordering: .relaxed) }
        set { flag.store(newValue, ordering: .relaxed) }
    }
    private static let flag = Atomic<Bool>(false)

    public static func log(_ message: @autoclosure () -> String) {
        guard enabled else { return }
        print("[Spoken] \(String(format: "%.3f", Date().timeIntervalSince1970)) \(message())")
    }
    #else
    @inline(__always) public static func log(_ message: @autoclosure () -> String) {}
    #endif
}
