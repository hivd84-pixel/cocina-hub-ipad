import Foundation
import AVFoundation

/// Synthesizes a clear, loud kitchen timer alarm chime using AVAudioEngine (works on iOS 15+ and macOS 13+ with zero audio asset files).
final class TimerSoundService {
    static let shared = TimerSoundService()

    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var alarmTimer: Timer?
    private var isPlaying = false

    private init() {}

    func startAlarm() {
        guard !isPlaying else { return }
        isPlaying = true

        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Best-effort audio session activation
        }
        #endif

        setupEngineIfNeeded()
        playChimeBurst()

        DispatchQueue.main.async { [weak self] in
            self?.alarmTimer?.invalidate()
            self?.alarmTimer = Timer.scheduledTimer(withTimeInterval: 1.4, repeats: true) { [weak self] _ in
                self?.playChimeBurst()
            }
        }
    }

    func stopAlarm() {
        isPlaying = false
        DispatchQueue.main.async { [weak self] in
            self?.alarmTimer?.invalidate()
            self?.alarmTimer = nil
        }
        playerNode?.stop()
    }

    private func setupEngineIfNeeded() {
        if engine != nil { return }
        let eng = AVAudioEngine()
        let node = AVAudioPlayerNode()
        eng.attach(node)

        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        eng.connect(node, to: eng.mainMixerNode, format: format)

        do {
            try eng.start()
            self.engine = eng
            self.playerNode = node
        } catch {
            // Audio unavailable
        }
    }

    private func playChimeBurst() {
        guard let engine = engine, let node = playerNode else { return }
        if !engine.isRunning {
            try? engine.start()
        }

        let sampleRate = 44100.0
        let duration = 0.72
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            return
        }
        buffer.frameLength = frameCount
        guard let channelData = buffer.floatChannelData?[0] else { return }

        // Three crisp high-visibility kitchen beeps (880 Hz -> 1174 Hz -> 1318 Hz)
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            var sample: Double = 0
            if t < 0.16 {
                let env = sin(.pi * t / 0.16)
                sample = sin(2.0 * .pi * 880.0 * t) * env * 0.65
            } else if t >= 0.22 && t < 0.38 {
                let lt = t - 0.22
                let env = sin(.pi * lt / 0.16)
                sample = sin(2.0 * .pi * 1174.66 * lt) * env * 0.65
            } else if t >= 0.44 && t < 0.68 {
                let lt = t - 0.44
                let env = sin(.pi * lt / 0.24)
                sample = sin(2.0 * .pi * 1318.51 * lt) * env * 0.75
            }
            channelData[i] = Float(sample)
        }

        node.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }
}
