// FeatureChat/Domain/Services/VoiceNoteWireMetadata.swift
//
// MESSENGER-07.5 — the duration and waveform of a voice note travel in the
// message's own `mediaDurationMs` and `waveform` fields; the server does not
// read them from `content`. Its limits (backend, 23 Nov 2026):
//   - `mediaDurationMs`: 1 to 14,400,000;
//   - `waveform`: 1 to 128 integers between 0 and 100;
//   - both only on VOICE and AUDIO.
// A value outside them gets the whole message refused, so it is left out
// rather than bent to fit.
//
// On the phone a waveform is a list of levels between 0 and 1.

import Foundation

enum VoiceNoteWireMetadata {

    static let maxDurationMs: Int64 = 14_400_000
    static let maxSamples = 128

    /// The two types the server accepts these fields on.
    static func carriesMetadata(_ type: MessageTypeProps) -> Bool {
        type == .VOICE || type == .AUDIO
    }

    // MARK: Phone → wire

    static func durationMs(seconds: TimeInterval?) -> Int64? {
        guard let seconds, seconds.isFinite, seconds > 0 else { return nil }
        let ms = Int64((seconds * 1_000).rounded())
        return (1...maxDurationMs).contains(ms) ? ms : nil
    }

    /// Levels 0–1 as integers 0–100, at most 128 of them (evenly picked).
    static func waveform(levels: [Float]?) -> [Int]? {
        guard let levels, !levels.isEmpty else { return nil }
        let picked = levels.count <= maxSamples
            ? levels
            : (0..<maxSamples).map { levels[$0 * levels.count / maxSamples] }
        return picked.map { level in
            let bounded = level.isFinite ? min(max(level, 0), 1) : 0
            return Int((bounded * 100).rounded())
        }
    }

    // MARK: Wire → phone

    static func durationSeconds(ms: Int64?) -> Double? {
        guard let ms, ms > 0 else { return nil }
        return Double(ms) / 1_000
    }

    static func levels(waveform: [Int]?) -> [Float]? {
        guard let waveform, !waveform.isEmpty else { return nil }
        return waveform.map { Float(min(max($0, 0), 100)) / 100 }
    }
}
