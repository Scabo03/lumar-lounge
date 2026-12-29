import Foundation
@testable import UI
import Audio

/// An `AudioServicing` that records, in order, every sound it is asked to play —
/// used to characterise the audio layer and to print a sound log for a hand.
/// The completion variant fires immediately so a `SpeechConductor` sequence
/// advances synchronously in tests.
final class RecordingAudioService: AudioServicing {
    struct Entry: Equatable { let id: SoundID; let category: SoundCategory }

    private(set) var log: [Entry] = []
    private(set) var ambient: [SoundID] = []
    private(set) var stoppedAll = 0
    /// Main-bed scale calls (for the ClockTower mixing test, D-080).
    private(set) var ambientScales: [Float] = []
    /// Layer starts (id + volume) — the clock starts silent (volume 0) when dosed (D-080).
    private(set) var layerStarts: [(id: SoundID, volume: Float)] = []
    /// Layer-volume fades — the clock dosing raises then drops the layer (D-080).
    private(set) var layerVolumes: [Float] = []
    /// Raw values of sounds to report as NOT in the bundle (for the fallback test).
    var missing: Set<String> = []

    func isAvailable(_ id: SoundID) -> Bool { !missing.contains(id.rawValue) }
    /// Test seam (D-085): per-clip nominal durations the channel budget can read.
    var durations: [String: TimeInterval] = [:]
    func duration(of id: SoundID) -> TimeInterval? { durations[id.rawValue] ?? 1.5 }
    /// Test seam (D-085): observes each play in ORDER, so a test can assert that an
    /// outcome cue never precedes the announcement that reveals the outcome.
    var onPlay: ((SoundID, SoundCategory) -> Void)?

    func startAmbient(_ id: SoundID) { ambient.append(id) }
    func play(_ id: SoundID, category: SoundCategory) {
        log.append(Entry(id: id, category: category)); onPlay?(id, category)
    }
    func play(_ id: SoundID, category: SoundCategory, completion: (() -> Void)?) {
        log.append(Entry(id: id, category: category)); onPlay?(id, category); completion?()
    }
    func stopAll() { stoppedAll += 1 }
    /// The clips stopped by name, with their fade (D-140).
    private(set) var stopped: [(id: SoundID, fade: TimeInterval)] = []
    func stop(_ id: SoundID, fade: TimeInterval) { stopped.append((id, fade)) }
    func setMasterVolume(_ volume: Float) {}
    func setMuted(_ muted: Bool) {}
    func spokenAudioRemaining() -> TimeInterval { 0 }
    func crossfadeAmbient(to id: SoundID, duration: TimeInterval) { ambient.append(id) }
    func startAmbientLayer(_ id: SoundID, volume: Float) { layerStarts.append((id, volume)) }
    func setAmbientLayerVolume(_ volume: Float, duration: TimeInterval) { layerVolumes.append(volume) }
    func setAmbientScale(_ scale: Float, duration: TimeInterval) { ambientScales.append(scale) }

    /// Convenience view used by several tests.
    var played: [(id: SoundID, category: SoundCategory)] { log.map { ($0.id, $0.category) } }
    var croupierPlays: [SoundID] { log.filter { $0.category == .croupier }.map(\.id) }
    var botVoicePlays: [SoundID] { log.filter { $0.category == .botVoice }.map(\.id) }
}
