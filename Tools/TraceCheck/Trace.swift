// Trace.swift
// =====================================================================
// Reads a diagnostic trace (D-107) — the JSON Lines file the app's recorder
// writes — into values the rules can reason about. Host-side and pure: no UIKit,
// no simulator, no device. The same reader serves a trace pulled off a
// simulator's disk and one pulled off the phone over the cable.

import Foundation

/// One scalar field of a trace record. The recorder only ever writes these three.
public enum TraceValue: Sendable, Equatable {
    case string(String)
    case number(Double)
    case bool(Bool)
}

/// One line of the trace.
public struct TraceRecord: Sendable, Equatable {
    public let seq: Int
    /// Monotonic seconds since the recorder started.
    public let t: Double
    public let kind: String
    public let fields: [String: TraceValue]

    public init(seq: Int, t: Double, kind: String, fields: [String: TraceValue] = [:]) {
        self.seq = seq; self.t = t; self.kind = kind; self.fields = fields
    }

    public func string(_ key: String) -> String? {
        if case let .string(value)? = fields[key] { return value }
        return nil
    }
    public func number(_ key: String) -> Double? {
        if case let .number(value)? = fields[key] { return value }
        return nil
    }
    public func bool(_ key: String) -> Bool? {
        if case let .bool(value)? = fields[key] { return value }
        return nil
    }
}

/// A whole trace: one launch of the app.
public struct Trace: Sendable {
    /// The session label from the header (`-benchLabel`, or "session").
    public let label: String
    /// The OS version the app ran on, from the header.
    public let system: String
    public let records: [TraceRecord]

    public init(label: String, system: String = "", records: [TraceRecord]) {
        self.label = label; self.system = system; self.records = records
    }

    /// Seconds covered by the trace.
    public var duration: Double { (records.last?.t ?? 0) - (records.first?.t ?? 0) }

    /// Parses JSON Lines. Lines that are not valid JSON objects are counted, not
    /// fatal: a force-quit can leave a torn last line, and that must not hide the
    /// thousands of good records before it.
    public static func parse(_ text: String) -> (trace: Trace, malformedLines: Int) {
        var records: [TraceRecord] = []
        var malformed = 0
        var label = "session"
        var system = ""
        for line in text.split(separator: "\n", omittingEmptySubsequences: true) {
            guard let data = line.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let kind = object["k"] as? String,
                  let seq = (object["seq"] as? NSNumber)?.intValue,
                  let t = (object["t"] as? NSNumber)?.doubleValue else {
                malformed += 1
                continue
            }
            var fields: [String: TraceValue] = [:]
            for (key, value) in object where !["k", "seq", "t"].contains(key) {
                switch value {
                case let string as String:
                    fields[key] = .string(string)
                case let number as NSNumber:
                    // JSONSerialization bridges true/false to NSNumber too; tell them
                    // apart by their Objective-C type, not by their value.
                    if CFGetTypeID(number) == CFBooleanGetTypeID() { fields[key] = .bool(number.boolValue) }
                    else { fields[key] = .number(number.doubleValue) }
                default:
                    fields[key] = .string(String(describing: value))
                }
            }
            let record = TraceRecord(seq: seq, t: t, kind: kind, fields: fields)
            if kind == "session.begin" {
                label = record.string("label") ?? label
                system = record.string("system") ?? system
            }
            records.append(record)
        }
        return (Trace(label: label, system: system, records: records), malformed)
    }
}

/// What a bench run declares about itself in its label, so the rules know what
/// to expect of it. Format, pipe-separated:
///
///     <run id>|<game>|<scenario>|vo=<0|1>|mode=<0|1>
///
/// A trace whose label has another shape (a real play session recorded on the
/// phone is just "session") still parses: it gets the defaults and every
/// invariant that does not depend on a scenario is still checked.
public struct BenchLabel: Sendable, Equatable {
    public let runID: String
    public let game: String
    public let scenario: String
    /// iOS VoiceOver was on for the run.
    public let voiceOver: Bool
    /// The app's own VoiceOver mode was on.
    public let appMode: Bool

    public init(runID: String, game: String, scenario: String, voiceOver: Bool, appMode: Bool) {
        self.runID = runID; self.game = game; self.scenario = scenario
        self.voiceOver = voiceOver; self.appMode = appMode
    }

    public init?(_ label: String) {
        let parts = label.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard parts.count >= 3 else { return nil }
        runID = parts[0]; game = parts[1]; scenario = parts[2]
        voiceOver = parts.contains("vo=1")
        appMode = parts.contains("mode=1")
    }

    public var text: String {
        "\(runID)|\(game)|\(scenario)|vo=\(voiceOver ? 1 : 0)|mode=\(appMode ? 1 : 0)"
    }
}
