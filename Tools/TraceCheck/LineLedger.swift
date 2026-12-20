// LineLedger.swift
// =====================================================================
// Reconstructs what became of every announcement from the queue's own records
// (D-114): enqueued → spoken, or dropped on purpose under the budget, or
// reported finished by VoiceOver without having been spoken.
//
// The trace records events; the question the player's ear asks is about LINES —
// "did I hear my card?". This is the step from one to the other.

import Foundation

/// The life of one announcement handed to the queue.
public struct Line: Sendable, Equatable {
    public enum Fate: Sendable, Equatable {
        /// Still waiting or still being spoken when the recording stopped.
        case open
        /// Finished, and VoiceOver confirmed it rendered (or nobody was listening).
        case spoken
        /// Finished with `spokenOK == false`: VoiceOver dropped it and it was not
        /// re-posted (not HIGH), or its re-posts ran out (HIGH).
        case diedUnspoken
        /// Removed before being spoken: the backlog/budget pass, or a flush.
        case dropped(reason: String)
        /// The player left the table while the line was still waiting. Their choice:
        /// the table's queue goes with the table.
        case abandoned(at: Double)
    }

    public let text: String
    public let priority: String
    public let enqueuedAt: Double
    /// When the attempt that finally resolved the line began.
    public var startedAt: Double?
    public var endedAt: Double?
    /// How many times VoiceOver dropped it and the queue posted it again.
    public var retries = 0
    /// When it was last scheduled for a re-post.
    public var lastRetryAt: Double?
    public var fate: Fate = .open
    /// Real seconds VoiceOver took, when it was spoken.
    public var actualDuration: Double?
    public var estimatedDuration: Double?
    /// iOS VoiceOver was running when this line was posted.
    public var voiceOverRunning = false

    /// Seconds of real airtime the line had before it died, if it died.
    public var diedAfter: Double? {
        guard case .diedUnspoken = fate else { return nil }
        return actualDuration
    }

    /// The line died AFTER VoiceOver had begun it: something spoke over it (a focus
    /// re-landing, a screen change) and the player heard its first words only. The
    /// other way to die is at zero seconds — iOS discards the post outright because
    /// VoiceOver is busy (D-108). Two different defects with two different causes,
    /// so the judge tells them apart. The boundary is the queue's own: a line of
    /// several words cannot have been said in a few hundredths of a second.
    public var wasCutShort: Bool {
        guard let airtime = diedAfter else { return false }
        return airtime >= min(0.4, 0.5 * (estimatedDuration ?? 0.8))
    }
}

public struct SpokenSpan: Sendable, Equatable {
    public let text: String
    public let priority: String
    public let start: Double
    public let end: Double
}

public struct LineLedger: Sendable {
    public private(set) var lines: [Line] = []

    public init(_ records: [TraceRecord]) {
        // Lines are matched to later records by text, oldest first: the queue is
        // serial, so two identical lines are resolved in the order they arrived.
        var openByText: [String: [Int]] = [:]

        func oldestOpen(_ text: String) -> Int? { openByText[text]?.first }
        func close(_ text: String, _ index: Int) {
            openByText[text]?.removeAll { $0 == index }
        }

        for record in records {
            // Each table owns its queue. When the player walks away, whatever that
            // queue still held is abandoned with it — not lost by the app.
            if record.kind == "nav.screen" {
                for (text, indices) in openByText {
                    for index in indices { lines[index].fate = .abandoned(at: record.t); lines[index].endedAt = record.t }
                    openByText[text] = []
                }
                continue
            }
            guard let text = record.string("text") else { continue }
            switch record.kind {
            case "q.enqueue":
                var line = Line(text: text, priority: record.string("prio") ?? "medium", enqueuedAt: record.t)
                line.voiceOverRunning = record.bool("voRunning") ?? false
                lines.append(line)
                openByText[text, default: []].append(lines.count - 1)

            case "q.speak.start":
                guard let index = oldestOpen(text) else { continue }
                lines[index].startedAt = record.t
                lines[index].voiceOverRunning = record.bool("voRunning") ?? lines[index].voiceOverRunning

            case "q.retry":
                guard let index = oldestOpen(text) else { continue }
                lines[index].retries += 1
                lines[index].lastRetryAt = record.t

            case "q.speak.end":
                guard let index = oldestOpen(text) else { continue }
                lines[index].endedAt = record.t
                lines[index].actualDuration = record.number("actualDur")
                lines[index].estimatedDuration = record.number("estDur")
                lines[index].fate = Self.wasSpoken(record, line: lines[index]) ? .spoken : .diedUnspoken
                close(text, index)

            case "q.drop":
                guard let index = oldestOpen(text) else { continue }
                lines[index].fate = .dropped(reason: record.string("reason") ?? "drop")
                lines[index].endedAt = record.t
                close(text, index)

            case "q.flush":
                guard record.bool("kept") == false, let index = oldestOpen(text) else { continue }
                lines[index].fate = .dropped(reason: "flush")
                lines[index].endedAt = record.t
                close(text, index)

            default:
                continue
            }
        }
    }

    /// Whether a finished line was really spoken.
    ///
    /// The queue says so itself (`spokenOK`) since D-108. A trace recorded before
    /// that — or by a build in which that judgement had regressed — carries no such
    /// field, so the ledger applies the same physical test the queue does: with
    /// VoiceOver running, a line of several words cannot have been said in a few
    /// hundredths of a second. This keeps the judge independent of the code it
    /// judges: it does not simply repeat what the queue believed.
    static func wasSpoken(_ end: TraceRecord, line: Line) -> Bool {
        if end.bool("spokenOK") == false { return false }
        guard line.voiceOverRunning,
              let actual = end.number("actualDur"), let estimate = end.number("estDur") else {
            return end.bool("spokenOK") ?? true
        }
        return actual >= min(0.4, 0.5 * estimate)
    }

    /// The time ranges during which a line was actually being spoken.
    public var spokenSpans: [SpokenSpan] {
        lines.compactMap { line in
            guard line.fate == .spoken, let start = line.startedAt, let end = line.endedAt, end > start else { return nil }
            return SpokenSpan(text: line.text, priority: line.priority, start: start, end: end)
        }
    }
}

/// Numbers describing a run. Reported, never asserted: they are the evidence a
/// reader weighs, and what a later tuning decision should be based on.
public struct Metrics: Sendable, Equatable {
    public var duration: Double = 0
    public var eventsPresented = 0
    public var actionsAccepted = 0
    public var actionsRefused = 0

    public var linesEnqueued: [String: Int] = [:]
    public var linesSpoken: [String: Int] = [:]
    public var linesDiedUnspoken: [String: Int] = [:]
    /// Of those, the ones VoiceOver had begun and something cut (see `Line.wasCutShort`).
    public var linesCutShort: [String: Int] = [:]
    public var linesDroppedOnPurpose: [String: Int] = [:]
    /// Items the conductor dropped before they reached the queue.
    public var conductorDrops: [String: Int] = [:]

    public var retries = 0
    /// Lines VoiceOver dropped at least once and that were spoken in the end.
    public var linesRecoveredByRetry = 0

    /// Enqueue → first word, HIGH lines only.
    public var highLatencyMean: Double = 0
    public var highLatencyMax: Double = 0
    /// Real speaking time over the queue's estimate, for lines VoiceOver spoke.
    public var actualOverEstimatedMean: Double = 0
    public var spokenSecondsWithVoiceOver: Double = 0

    public var croupierClips = 0
    /// The opponents' colour sounds that played, their seconds on the channel, and the ones
    /// that gave up their turn (D-133).
    public var colourClips = 0
    public var colourSeconds: Double = 0
    public var colourYields = 0
    public var maxChannelOwes: Double = 0
    public var focusScreenChanged = 0
    public var focusLayoutChanged = 0

    public init() {}

    public init(trace: Trace, lines ledger: LineLedger) {
        duration = trace.duration
        for record in trace.records {
            switch record.kind {
            case "ui.present": eventsPresented += 1
            case "ui.action":
                if record.bool("accepted") == true { actionsAccepted += 1 } else { actionsRefused += 1 }
            case "c.drop": conductorDrops[record.string("prio") ?? "?", default: 0] += 1
            case "q.retry": retries += 1
            case "c.lead.start":
                if record.string("cat") == "botVoice" { colourClips += 1 } else { croupierClips += 1 }
            case "c.lead.end":
                if record.string("id")?.hasPrefix("vob_") == true { colourSeconds += record.number("elapsed") ?? 0 }
            case "c.yield": colourYields += 1
            case "focus.screenChanged": focusScreenChanged += 1
            case "focus.layoutChanged": focusLayoutChanged += 1
            default: break
            }
            if let owes = record.number("channelOwes") { maxChannelOwes = max(maxChannelOwes, owes) }
        }

        var latencies: [Double] = []
        var ratios: [Double] = []
        for line in ledger.lines {
            linesEnqueued[line.priority, default: 0] += 1
            switch line.fate {
            case .spoken:
                linesSpoken[line.priority, default: 0] += 1
                if line.retries > 0 { linesRecoveredByRetry += 1 }
                if line.voiceOverRunning, let actual = line.actualDuration {
                    spokenSecondsWithVoiceOver += actual
                    if let estimate = line.estimatedDuration, estimate > 0 { ratios.append(actual / estimate) }
                }
            case .diedUnspoken:
                linesDiedUnspoken[line.priority, default: 0] += 1
                if line.wasCutShort { linesCutShort[line.priority, default: 0] += 1 }
            case .dropped:
                linesDroppedOnPurpose[line.priority, default: 0] += 1
            case .open, .abandoned:
                break
            }
            if line.priority == "high", let start = line.startedAt, line.fate == .spoken {
                // For a retried line `startedAt` is its last attempt: the latency
                // then includes every drop it survived, which is what the player felt.
                latencies.append(start - line.enqueuedAt)
            }
        }
        if !latencies.isEmpty {
            highLatencyMean = latencies.reduce(0, +) / Double(latencies.count)
            highLatencyMax = latencies.max() ?? 0
        }
        if !ratios.isEmpty { actualOverEstimatedMean = ratios.reduce(0, +) / Double(ratios.count) }
    }
}
