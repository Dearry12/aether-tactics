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
    private var ambientTimer: Timer?
    private var ambientStep: Int = 0
    private var currentMusicTempo: Double = 0
    
    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    
    // MARK: - Haptic Feedback (iOS Tactile Juice)
    func triggerHaptic(_ style: HapticStyle) {
        switch style {
        case .light:
            let gen = UIImpactFeedbackGenerator(style: .light)
            gen.impactOccurred()
        case .medium:
            let gen = UIImpactFeedbackGenerator(style: .medium)
            gen.impactOccurred()
        case .heavy:
            let gen = UIImpactFeedbackGenerator(style: .heavy)
            gen.impactOccurred()
        case .success:
            let gen = UINotificationFeedbackGenerator()
            gen.notificationOccurred(.success)
        case .error:
            let gen = UINotificationFeedbackGenerator()
            gen.notificationOccurred(.error)
        }
    }
    
    // MARK: - Procedural Ambient Synth Loop
    func startAmbientMusic(isBossFloor: Bool) {
        currentMusicTempo = isBossFloor ? 1.35 : 1.0
        guard !isMuted else { return }
        
        ambientTimer?.invalidate()
        ambientStep = 0
        let interval = isBossFloor ? 0.34 : 0.46
        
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
        
        // Skala D Minor Pentatonic / Dark Dorian untuk atmosfer dungeon taktis
        let normalNotes: [Double] = [146.83, 174.61, 220.00, 261.63, 293.66, 220.00, 174.61, 196.00]
        let bossNotes: [Double] = [110.00, 130.81, 164.81, 110.00, 146.83, 174.61, 164.81, 130.81]
        
        let scale = isBossFloor ? bossNotes : normalNotes
        let freq = scale[ambientStep % scale.count]
        ambientStep += 1
        
        playTone(startFreq: freq, endFreq: freq * 0.995, duration: 0.36, volume: 0.055, isSquare: false)
    }
    
    // MARK: - Sound Effects (SFX)
    func play(_ sfx: GameSFX) {
        switch sfx {
        case .tap:
            triggerHaptic(.light)
            playTone(startFreq: 620, endFreq: 780, duration: 0.05, volume: 0.16, isSquare: false)
        case .step:
            triggerHaptic(.light)
            playTone(startFreq: 190, endFreq: 130, duration: 0.045, volume: 0.12, isSquare: false)
        case .meleeHit:
            triggerHaptic(.medium)
            playTone(startFreq: 210, endFreq: 68, duration: 0.13, volume: 0.30, isSquare: true)
        case .magicBolt:
            triggerHaptic(.light)
            playTone(startFreq: 480, endFreq: 960, duration: 0.16, volume: 0.22, isSquare: false)
        case .heal:
            triggerHaptic(.success)
            playTone(startFreq: 440, endFreq: 660, duration: 0.18, volume: 0.20, isSquare: false)
        case .buffOrChest:
            triggerHaptic(.success)
            playSequence([(523.25, 0.08), (659.25, 0.08), (783.99, 0.14)], volume: 0.22)
        case .trapDamage:
            triggerHaptic(.error)
            playTone(startFreq: 165, endFreq: 55, duration: 0.20, volume: 0.32, isSquare: true)
        case .levelUp:
            triggerHaptic(.heavy)
            playSequence([(440, 0.08), (554.37, 0.08), (659.25, 0.08), (880, 0.20)], volume: 0.25)
        case .victory:
            triggerHaptic(.success)
            playSequence([(523.25, 0.10), (659.25, 0.10), (783.99, 0.10), (1046.50, 0.26)], volume: 0.26)
        case .defeat:
            triggerHaptic(.error)
            playSequence([(329.63, 0.14), (293.66, 0.14), (261.63, 0.14), (196.00, 0.30)], volume: 0.25)
        }
    }
    
    private func playSequence(_ notes: [(Double, Double)], volume: Float) {
        guard !isMuted else { return }
        var delay: TimeInterval = 0
        for (freq, dur) in notes {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.playTone(startFreq: freq, endFreq: freq, duration: dur, volume: volume, isSquare: false)
            }
            delay += dur * 0.85
        }
    }
    
    private func playTone(startFreq: Double, endFreq: Double, duration: Double, volume: Float, isSquare: Bool) {
        guard !isMuted else { return }
        let sampleRate = 44100.0
        let frameCount = Int(sampleRate * duration)
        guard frameCount > 0 else { return }
        
        var pcmData = Data(capacity: frameCount * 2)
        var phase = 0.0
        
        for i in 0..<frameCount {
            let progress = Double(i) / Double(frameCount)
            let currentFreq = startFreq + (endFreq - startFreq) * progress
            let envelope = Float(1.0 - progress)
            
            let rawWave = isSquare ? (sin(phase) >= 0 ? 1.0 : -1.0) : sin(phase)
            let sample = Float(rawWave) * volume * envelope
            var intSample = Int16(max(-1.0, min(1.0, sample)) * Float(Int16.max))
            
            withUnsafeBytes(of: &intSample) { pcmData.append(contentsOf: $0) }
            phase += (2.0 * .pi * currentFreq) / sampleRate
        }
        
        let wavData = createWAVData(pcmData: pcmData, sampleRate: Int(sampleRate))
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
