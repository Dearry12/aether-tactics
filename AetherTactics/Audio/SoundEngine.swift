import Foundation
import AVFoundation
import UIKit

enum SoundEffect: CaseIterable {
    case tap
    case step
    case meleeHit
    case magicBolt
    case heal
    case buffOrChest
    case trapDamage
    case levelUp
    case victory
    case defeat
}

enum HapticStyle {
    case light
    case medium
    case heavy
    case success
    case error
}

final class SoundEngine: @unchecked Sendable {
    static let shared = SoundEngine()
    
    private enum WaveType {
        case square
        case triangle
        case noise
    }
    
    private let audioQueue = DispatchQueue(label: "com.aethertactics.soundengine", qos: .userInitiated)
    private let sampleRate: Double = 44100.0
    private lazy var monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
    
    private let engine = AVAudioEngine()
    private let sfxPlayer = AVAudioPlayerNode()
    private let bgmPlayer = AVAudioPlayerNode()
    
    private var isSessionConfigured = false
    private var isEngineConfigured = false
    private var bufferCache: [SoundEffect: AVAudioPCMBuffer] = [:]
    
    private var ambientTimer: DispatchSourceTimer?
    private var shouldPlayAmbient = false
    private var isBossTrack = false
    private var ambientStep = 0
    
    private var _isMuted = false
    var isMuted: Bool {
        get {
            audioQueue.sync { _isMuted }
        }
        set {
            audioQueue.async { [weak self] in
                guard let self = self else { return }
                self._isMuted = newValue
                if newValue {
                    self.sfxPlayer.stop()
                    self.bgmPlayer.stop()
                    self.stopAmbientTimerLocked()
                } else if self.shouldPlayAmbient {
                    self.startAmbientTimerLocked()
                }
            }
        }
    }
    
    private init() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSessionDidBecomeInactive),
            name: AVAudioSession.didBecomeInactiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSessionDidBecomeActive),
            name: AVAudioSession.didBecomeActiveNotification,
            object: nil
        )
        
        audioQueue.async { [weak self] in
            self?.prepareAudioPipelineLocked()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Controls
    func play(_ effect: SoundEffect) {
        audioQueue.async { [weak self] in
            guard let self = self, !self._isMuted else { return }
            self.prepareAudioPipelineLocked()
            
            guard let buffer = self.cachedBuffer(for: effect) else { return }
            if !self.engine.isRunning {
                try? self.engine.start()
            }
            if !self.sfxPlayer.isPlaying {
                self.sfxPlayer.play(at: nil)
            }
            self.sfxPlayer.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        }
    }
    
    func startAmbientMusic(isBossFloor: Bool = false) {
        audioQueue.async { [weak self] in
            guard let self = self else { return }
            self.shouldPlayAmbient = true
            self.isBossTrack = isBossFloor
            self.ambientStep = 0
            
            guard !self._isMuted else { return }
            self.prepareAudioPipelineLocked()
            self.startAmbientTimerLocked()
        }
    }
    
    func stopAmbientMusic() {
        audioQueue.async { [weak self] in
            guard let self = self else { return }
            self.shouldPlayAmbient = false
            self.bgmPlayer.stop()
            self.stopAmbientTimerLocked()
        }
    }
    
    func triggerHaptic(_ style: HapticStyle) {
        let execute = {
            switch style {
            case .light:
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            case .medium:
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            case .heavy:
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            case .success:
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            case .error:
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            }
        }
        
        if Thread.isMainThread {
            execute()
        } else {
            DispatchQueue.main.async(execute: execute)
        }
    }
    
    // MARK: - Background Audio Session & Engine Setup
    private func prepareAudioPipelineLocked() {
        if !isSessionConfigured {
            let session = AVAudioSession.sharedInstance()
            do {
                try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
                try session.setActive(true)
                isSessionConfigured = true
            } catch {
                return
            }
        }
        
        if !isEngineConfigured {
            engine.attach(sfxPlayer)
            engine.attach(bgmPlayer)
            engine.connect(
                sfxPlayer,
                to: engine.mainMixerNode,
                fromBus: 0,
                toBus: engine.mainMixerNode.nextAvailableInputBus,
                format: monoFormat
            )
            engine.connect(
                bgmPlayer,
                to: engine.mainMixerNode,
                fromBus: 0,
                toBus: engine.mainMixerNode.nextAvailableInputBus,
                format: monoFormat
            )
            engine.prepare()
            isEngineConfigured = true
        }
        
        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                return
            }
        }
    }
    
    @objc private func handleSessionDidBecomeInactive() {
        audioQueue.async { [weak self] in
            self?.isSessionConfigured = false
            self?.stopAmbientTimerLocked()
        }
    }
    
    @objc private func handleSessionDidBecomeActive() {
        audioQueue.async { [weak self] in
            guard let self = self else { return }
            self.prepareAudioPipelineLocked()
            if self.shouldPlayAmbient && !self._isMuted {
                self.startAmbientTimerLocked()
            }
        }
    }
    
    // MARK: - Ambient 8-Bit Chiptune Loop
    private func startAmbientTimerLocked() {
        stopAmbientTimerLocked()
        
        let interval: TimeInterval = isBossTrack ? 0.24 : 0.32
        let timer = DispatchSource.makeTimerSource(queue: audioQueue)
        timer.schedule(deadline: .now(), repeating: interval)
        timer.setEventHandler { [weak self] in
            self?.tickAmbientNoteLocked()
        }
        ambientTimer = timer
        timer.resume()
    }
    
    private func stopAmbientTimerLocked() {
        ambientTimer?.cancel()
        ambientTimer = nil
    }
    
    private func tickAmbientNoteLocked() {
        guard shouldPlayAmbient, !_isMuted else { return }
        if !engine.isRunning {
            try? engine.start()
        }
        
        let dungeonNotes: [Double] = [146.83, 174.61, 220.00, 174.61, 130.81, 164.81, 196.00, 164.81]
        let bossNotes: [Double] = [110.00, 116.54, 146.83, 110.00, 130.81, 164.81, 155.56, 116.54]
        let sequence = isBossTrack ? bossNotes : dungeonNotes
        
        let freq = sequence[ambientStep % sequence.count]
        ambientStep += 1
        
        guard let buf = makeToneBuffer(
            notes: [(freq: freq, duration: 0.16)],
            wave: .triangle,
            volume: 0.045
        ) else { return }
        
        if !bgmPlayer.isPlaying {
            bgmPlayer.play(at: nil)
        }
        bgmPlayer.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
    }
    
    // MARK: - 8-Bit Sound Effect Synthesizer
    private func cachedBuffer(for effect: SoundEffect) -> AVAudioPCMBuffer? {
        if let existing = bufferCache[effect] {
            return existing
        }
        
        let buffer: AVAudioPCMBuffer?
        switch effect {
        case .tap:
            buffer = makeToneBuffer(notes: [(740, 0.035), (987, 0.045)], wave: .square, volume: 0.12)
        case .step:
            buffer = makeToneBuffer(notes: [(210, 0.03)], wave: .triangle, volume: 0.10)
        case .meleeHit:
            buffer = makeToneBuffer(notes: [(190, 0.04), (110, 0.07)], wave: .noise, volume: 0.22)
        case .magicBolt:
            buffer = makeToneBuffer(notes: [(520, 0.04), (780, 0.05), (1040, 0.06)], wave: .square, volume: 0.14)
        case .heal:
            buffer = makeToneBuffer(notes: [(440, 0.06), (554, 0.06), (659, 0.09)], wave: .triangle, volume: 0.16)
        case .buffOrChest:
            buffer = makeToneBuffer(notes: [(587, 0.06), (740, 0.06), (880, 0.07), (1174, 0.11)], wave: .square, volume: 0.15)
        case .trapDamage:
            buffer = makeToneBuffer(notes: [(260, 0.05), (140, 0.09)], wave: .noise, volume: 0.20)
        case .levelUp:
            buffer = makeToneBuffer(notes: [(523, 0.07), (659, 0.07), (784, 0.07), (1046, 0.14)], wave: .square, volume: 0.16)
        case .victory:
            buffer = makeToneBuffer(notes: [(523, 0.09), (659, 0.09), (784, 0.09), (1046, 0.12), (784, 0.08), (1046, 0.20)], wave: .square, volume: 0.17)
        case .defeat:
            buffer = makeToneBuffer(notes: [(392, 0.12), (349, 0.12), (311, 0.14), (261, 0.24)], wave: .triangle, volume: 0.17)
        }
        
        if let buffer = buffer {
            bufferCache[effect] = buffer
        }
        return buffer
    }
    
    private func makeToneBuffer(notes: [(freq: Double, duration: Double)], wave: WaveType, volume: Float) -> AVAudioPCMBuffer? {
        let totalSamples = notes.reduce(0) { $0 + Int($1.duration * sampleRate) }
        guard totalSamples > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: AVAudioFrameCount(totalSamples)),
              let channelData = buffer.floatChannelData?[0] else {
            return nil
        }
        
        buffer.frameLength = AVAudioFrameCount(totalSamples)
        var cursor = 0
        var phase: Double = 0.0
        
        for note in notes {
            let count = Int(note.duration * sampleRate)
            let phaseStep = note.freq / sampleRate
            
            for i in 0..<count {
                let progress = Double(i) / Double(max(1, count))
                let envelope = Float(1.0 - progress * 0.85)
                
                let rawSample: Float
                switch wave {
                case .square:
                    rawSample = phase < 0.5 ? 1.0 : -1.0
                case .triangle:
                    rawSample = Float(4.0 * abs(phase - 0.5) - 1.0)
                case .noise:
                    rawSample = Float.random(in: -1.0...1.0)
                }
                
                channelData[cursor] = rawSample * volume * envelope
                cursor += 1
                phase += phaseStep
                if phase >= 1.0 { phase -= 1.0 }
            }
        }
        
        return buffer
    }
}
