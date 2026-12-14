import AVFoundation
import UIKit

enum GameSFX {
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

private enum ChiptuneWave: String {
    case pulse25
    case triangle
    case noise
}

final class SoundEngine {
    static let shared = SoundEngine()
    
    var isMuted: Bool = false {
        didSet {
            if isMuted {
                stopAmbientMusic()
            } else if currentMusicTempo > 0 {
                startAmbientMusic(isBossFloor: currentMusicTempo > 1.2)
            }
        }
    }
    
    private var audioPlayers: [AVAudioPlayer] = []
    private var wavBufferCache: [String: Data] = [:]
    private var ambientTimer: Timer?
    private var ambientStep: Int = 0
    private var currentMusicTempo: Double = 0
    
    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    
    // MARK: - Haptic Feedback
    func triggerHaptic(_ style: HapticStyle) {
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
    
    // MARK: - 8-Bit Chiptune Ambient Loop
    func startAmbientMusic(isBossFloor: Bool) {
        currentMusicTempo = isBossFloor ? 1.35 : 1.0
        guard !isMuted else { return }
        
        ambientTimer?.invalidate()
        ambientStep = 0
        let interval = isBossFloor ? 0.24 : 0.34
        
        ambientTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.playNextAmbientNote(isBossFloor: isBossFloor)
        }
    }
    
    func stopAmbientMusic() {
        ambientTimer?.invalidate()
        ambientTimer = nil
    }
    
    private func playNextAmbientNote(isBossFloor: Bool) {
        guard !isMuted else { return }
        
        // Arpeggio RPG 8-bit dalam tangga nada D-Minor & Boss Ostinato
        let normalMelody: [Double] = [293.66, 349.23, 440.00, 523.25, 440.00, 349.23, 392.00, 329.63]
        let normalBass: [Double]   = [146.83, 146.83, 174.61, 174.61, 130.81, 130.81, 110.00, 110.00]
        
        let bossMelody: [Double]   = [220.00, 261.63, 329.63, 220.00, 293.66, 349.23, 329.63, 246.94]
        let bossBass: [Double]     = [110.00, 110.00, 98.00,  98.00,  87.31,  87.31,  82.41,  82.41]
        
        let step = ambientStep % 8
        ambientStep += 1
        
        let leadFreq = isBossFloor ? bossMelody[step] : normalMelody[step]
        let bassFreq = isBossFloor ? bossBass[step] : normalBass[step]
        
        playTone(startFreq: leadFreq, endFreq: leadFreq, duration: 0.18, volume: 0.045, wave: .pulse25)
        if step % 2 == 0 {
            playTone(startFreq: bassFreq, endFreq: bassFreq, duration: 0.28, volume: 0.065, wave: .triangle)
        }
    }
    
    // MARK: - 8-Bit Sound Effects (SFX)
    func play(_ sfx: GameSFX) {
        switch sfx {
        case .tap:
            triggerHaptic(.light)
            playTone(startFreq: 880, endFreq: 1174.66, duration: 0.045, volume: 0.14, wave: .pulse25)
        case .step:
            triggerHaptic(.light)
            playTone(startFreq: 240, endFreq: 140, duration: 0.04, volume: 0.11, wave: .noise)
        case .meleeHit:
            triggerHaptic(.medium)
            playTone(startFreq: 320, endFreq: 75, duration: 0.12, volume: 0.24, wave: .noise)
        case .magicBolt:
            triggerHaptic(.light)
            playTone(startFreq: 520, endFreq: 1040, duration: 0.15, volume: 0.18, wave: .pulse25)
        case .heal:
            triggerHaptic(.success)
            playSequence([(523.25, 0.07), (659.25, 0.07), (783.99, 0.11)], volume: 0.18, wave: .triangle)
        case .buffOrChest:
            triggerHaptic(.success)
            playSequence([(587.33, 0.07), (739.99, 0.07), (880.00, 0.13)], volume: 0.20, wave: .pulse25)
        case .trapDamage:
            triggerHaptic(.error)
            playTone(startFreq: 190, endFreq: 55, duration: 0.19, volume: 0.26, wave: .noise)
        case .levelUp:
            triggerHaptic(.heavy)
            playSequence([(440.00, 0.07), (554.37, 0.07), (659.25, 0.07), (880.00, 0.18)], volume: 0.22, wave: .pulse25)
        case .victory:
            triggerHaptic(.success)
            playSequence([(523.25, 0.09), (659.25, 0.09), (783.99, 0.09), (1046.50, 0.24)], volume: 0.22, wave: .pulse25)
        case .defeat:
            triggerHaptic(.error)
            playSequence([(329.63, 0.13), (293.66, 0.13), (261.63, 0.13), (196.00, 0.28)], volume: 0.20, wave: .triangle)
        }
    }
    
    private func playSequence(_ notes: [(Double, Double)], volume: Float, wave: ChiptuneWave) {
        guard !isMuted else { return }
        var delay: TimeInterval = 0
        for (freq, dur) in notes {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.playTone(startFreq: freq, endFreq: freq, duration: dur, volume: volume, wave: wave)
            }
            delay += dur * 0.85
        }
    }
    
    private func playTone(startFreq: Double, endFreq: Double, duration: Double, volume: Float, wave: ChiptuneWave) {
        guard !isMuted else { return }
        
        let cacheKey = "\(wave.rawValue)_\(Int(startFreq))_\(Int(endFreq))_\(Int(duration * 1000))_\(Int(volume * 100))"
        let wavData: Data
        
        if let cached = wavBufferCache[cacheKey] {
            wavData = cached
        } else {
            let sampleRate = 22050.0
            let frameCount = Int(sampleRate * duration)
            guard frameCount > 0 else { return }
            
            var pcmData = Data(capacity: frameCount * 2)
            var phase = 0.0
            var noiseState: UInt16 = 0xACE1
            var currentNoiseSample: Double = 1.0
            
            for i in 0..<frameCount {
                let progress = Double(i) / Double(frameCount)
                let currentFreq = startFreq + (endFreq - startFreq) * progress
                let envelope = Float(1.0 - progress)
                let normalizedPhase = phase.truncatingRemainder(dividingBy: 1.0)
                
                let rawWave: Double
                switch wave {
                case .pulse25:
                    rawWave = normalizedPhase < 0.25 ? 1.0 : -1.0
                case .triangle:
                    rawWave = 4.0 * abs(normalizedPhase - 0.5) - 1.0
                case .noise:
                    if i % max(1, Int(sampleRate / max(60.0, currentFreq * 8.0))) == 0 {
                        let bit = ((noiseState >> 0) ^ (noiseState >> 2) ^ (noiseState >> 3) ^ (noiseState >> 5)) & 1
                        noiseState = (noiseState >> 1) | (bit << 15)
                        currentNoiseSample = (noiseState & 1) == 1 ? 1.0 : -1.0
                    }
                    rawWave = currentNoiseSample
                }
                
                let sample = Float(rawWave) * volume * envelope
                var intSample = Int16(max(-1.0, min(1.0, sample)) * Float(Int16.max))
                withUnsafeBytes(of: &intSample) { pcmData.append(contentsOf: $0) }
                phase += currentFreq / sampleRate
            }
            
            wavData = createWAVData(pcmData: pcmData, sampleRate: Int(sampleRate))
            wavBufferCache[cacheKey] = wavData
        }
        
        do {
            let player = try AVAudioPlayer(data: wavData)
            player.prepareToPlay()
            player.play()
            audioPlayers.append(player)
            audioPlayers.removeAll { !$0.isPlaying }
        } catch { }
    }
    
    private func createWAVData(pcmData: Data, sampleRate: Int) -> Data {
        var header = Data()
        let byteRate = sampleRate * 2
        let totalDataLen = pcmData.count + 36
        
        header.append("RIFF".data(using: .ascii)!)
        header.append(uint32Bytes(UInt32(totalDataLen)))
        header.append("WAVE".data(using: .ascii)!)
        header.append("fmt ".data(using: .ascii)!)
        header.append(uint32Bytes(16))
        header.append(uint16Bytes(1))
        header.append(uint16Bytes(1))
        header.append(uint32Bytes(UInt32(sampleRate)))
        header.append(uint32Bytes(UInt32(byteRate)))
        header.append(uint16Bytes(2))
        header.append(uint16Bytes(16))
        header.append("data".data(using: .ascii)!)
        header.append(uint32Bytes(UInt32(pcmData.count)))
        header.append(pcmData)
        return header
    }
    
    private func uint32Bytes(_ value: UInt32) -> Data {
        var val = value.littleEndian
        return Data(bytes: &val, count: 4)
    }
    
    private func uint16Bytes(_ value: UInt16) -> Data {
        var val = value.littleEndian
        return Data(bytes: &val, count: 2)
    }
}
