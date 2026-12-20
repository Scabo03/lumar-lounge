// trace-check — judges diagnostic traces against the invariants in TraceCheck (D-114).
//
//   swift run trace-check [options] <trace.jsonl | directory>...
//
//   --run <id>        only traces whose bench label carries this run id
//   --expect <g|s>    a game|scenario that MUST be present (repeatable); a bench
//                     whose trace never came back fails instead of passing empty
//   --markdown <path> also write the report as Markdown
//   --quiet           print failures and the summary only
//
// Exit status: 0 if every trace passes and every expected one is present, 1 otherwise.

import Foundation
import TraceCheck

var runID: String?
var expected: [String] = []
var markdownPath: String?
var quiet = false
var inputs: [String] = []

var arguments = Array(CommandLine.arguments.dropFirst())
while !arguments.isEmpty {
    let argument = arguments.removeFirst()
    switch argument {
    case "--run": runID = arguments.isEmpty ? nil : arguments.removeFirst()
    case "--expect": if !arguments.isEmpty { expected.append(arguments.removeFirst()) }
    case "--markdown": markdownPath = arguments.isEmpty ? nil : arguments.removeFirst()
    case "--quiet": quiet = true
    case "-h", "--help":
        print("usage: trace-check [--run <id>] [--expect <game|scenario>]... [--markdown <path>] [--quiet] <trace.jsonl|dir>...")
        exit(0)
    default: inputs.append(argument)
    }
}
guard !inputs.isEmpty else {
    FileHandle.standardError.write(Data("trace-check: no trace given (try --help)\n".utf8))
    exit(2)
}

// Collect the .jsonl files.
var files: [URL] = []
let manager = FileManager.default
for input in inputs {
    let url = URL(fileURLWithPath: input)
    var isDirectory: ObjCBool = false
    guard manager.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
        FileHandle.standardError.write(Data("trace-check: no such file: \(input)\n".utf8))
        continue
    }
    if isDirectory.boolValue {
        let walker = manager.enumerator(at: url, includingPropertiesForKeys: nil)
        while let next = walker?.nextObject() as? URL {
            if next.pathExtension == "jsonl" { files.append(next) }
        }
    } else {
        files.append(url)
    }
}
files.sort { $0.path < $1.path }

struct Row {
    let file: String
    let label: BenchLabel?
    let verdict: Verdict
    let system: String
    let malformed: Int
}

var rows: [Row] = []
for file in files {
    guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
    let (trace, malformed) = Trace.parse(text)
    let label = BenchLabel(trace.label)
    if let runID, label?.runID != runID { continue }
    rows.append(Row(file: file.lastPathComponent, label: label,
                    verdict: TraceRules.check(trace), system: trace.system, malformed: malformed))
}

func tally(_ counts: [String: Int]) -> String {
    ["high", "medium", "low"].map { "\(counts[$0, default: 0])" }.joined(separator: "/")
}
func f(_ value: Double) -> String { String(format: "%.2f", value) }

var report: [String] = []
var failed = false

for row in rows {
    let name = row.label.map { "\($0.game) · \($0.scenario) · iOS \(row.system) · VoiceOver \($0.voiceOver ? "on" : "off")\($0.appMode ? " · app mode on" : "")" }
        ?? "\(row.verdict.label) · iOS \(row.system)"
    let m = row.verdict.metrics
    let status = row.verdict.passed ? "PASS" : "FAIL"
    if !row.verdict.passed { failed = true }
    report.append("\(status)  \(name)   [\(row.file)]")
    if !quiet || !row.verdict.passed {
        report.append("      \(f(m.duration)) s · \(m.eventsPresented) events · \(m.actionsAccepted) actions accepted, \(m.actionsRefused) refused")
        report.append("      lines high/medium/low — enqueued \(tally(m.linesEnqueued)) · spoken \(tally(m.linesSpoken))"
                      + " · lost \(tally(m.linesDiedUnspoken)) (of which cut short \(tally(m.linesCutShort)))"
                      + " · dropped on purpose \(tally(m.linesDroppedOnPurpose))")
        report.append("      retries \(m.retries) (recovered \(m.linesRecoveredByRetry) lines) · HIGH latency mean \(f(m.highLatencyMean)) s, max \(f(m.highLatencyMax)) s"
                      + " · real/estimated speech \(f(m.actualOverEstimatedMean)) · channel owed at most \(f(m.maxChannelOwes)) s")
        if m.colourClips + m.colourYields > 0 {
            report.append("      opponents' colour: \(m.colourClips) played (\(f(m.colourSeconds)) s), \(m.colourYields) gave up their turn")
        }
    }
    if row.malformed > 0 { report.append("      note: \(row.malformed) malformed line(s) skipped") }
    // Failures are listed one by one. Warnings are grouped by rule with a count and
    // the first few examples: a pre-fix device trace raises hundreds of the same one,
    // and a wall of them hides the failures.
    for finding in row.verdict.failures {
        let at = finding.t.map { " @\(f($0))s" } ?? ""
        report.append("      ✗ [\(finding.rule)]\(at) \(finding.message)")
    }
    if !quiet {
        let grouped = Dictionary(grouping: row.verdict.warnings, by: \.rule)
        for rule in grouped.keys.sorted() {
            let group = grouped[rule] ?? []
            report.append("      ! [\(rule)] × \(group.count)")
            for finding in group.prefix(3) {
                let at = finding.t.map { "@\(f($0))s " } ?? ""
                report.append("          \(at)\(finding.message)")
            }
        }
    }
}

// Expected scenarios that never produced a trace.
for wanted in expected {
    let parts = wanted.split(separator: "|").map(String.init)
    guard parts.count == 2 else { continue }
    if !rows.contains(where: { $0.label?.game == parts[0] && $0.label?.scenario == parts[1] }) {
        failed = true
        report.append("FAIL  \(parts[0]) · \(parts[1])   no trace came back for this scenario")
    }
}

let passed = rows.filter { $0.verdict.passed }.count
let warnings = rows.reduce(0) { $0 + $1.verdict.warnings.count }
report.append("")
report.append("traces: \(rows.count) · passed: \(passed) · failed: \(rows.count - passed) · warnings: \(warnings)"
              + (rows.isEmpty ? "  (no trace matched — nothing was checked)" : ""))
if rows.isEmpty { failed = true }

print(report.joined(separator: "\n"))

if let markdownPath {
    var md = ["| Esito | Gioco | Scenario | iOS | VoiceOver | Durata | Azioni | Righe HIGH dette | Perse (H/M/L) | di cui troncate (H/M/L) | Ripubblicazioni | Avvisi |",
              "|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for row in rows {
        let m = row.verdict.metrics
        let l = row.label
        md.append("| \(row.verdict.passed ? "✓" : "✗") | \(l?.game ?? "—") | \(l?.scenario ?? row.verdict.label) | \(row.system) "
                  + "| \(l.map { $0.voiceOver ? "acceso" : ($0.appMode ? "modalità app" : "spento") } ?? "—") | \(f(m.duration)) s "
                  + "| \(m.actionsAccepted) | \(m.linesSpoken["high", default: 0]) di \(m.linesEnqueued["high", default: 0]) "
                  + "| \(tally(m.linesDiedUnspoken)) | \(tally(m.linesCutShort)) | \(m.retries) | \(row.verdict.warnings.count) |")
    }
    try? md.joined(separator: "\n").appending("\n").write(toFile: markdownPath, atomically: true, encoding: .utf8)
}

exit(failed ? 1 : 0)
