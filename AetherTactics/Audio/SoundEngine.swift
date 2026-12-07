import Foundation
import AVFoundation

enum SoundEffect {
    case tap
    case step
    case meleeHit
    case magicBolt
    case heal
    case buffOrChest
    case trapDamage
    case levelUp
    case victory
}

final class SoundEngine {
    static let shared = SoundEngine()
    
    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var buffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    var isMuted: Bool = false
    
    private init() {
        let sampleRate: Double = 44100.0
        self.format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: format)
        
        prebuildBuffers(sampleRate: sampleRate)
        
        do {
            try engine.start()
        } catch {
            print("AudioEngine failed to start: \(error)")
        }
    }
    
    func play(_ effect: SoundEffect) {
        guard !isMuted, let buffer = buffers[effect] else { return }
        if !engine.isRunning {
            try? engine.start()
        }
        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !playerNode.isPlaying {
            playerNode.play()
        }
    }
    
    private func prebuildBuffers(sampleRate: Double) {
        buffers[.tap] = makeTone(sampleRate: sampleRate, duration: 0.055, startFreq: 680, endFreq: 920, volume: 0.14)
        buffers[.step] = makeTone(sampleRate: sampleRate, duration: 0.07, startFreq: 210, endFreq: 130, volume: 0.18)
        buffers[.meleeHit] = makeNoiseBurst(sampleRate: sampleRate, duration: 0.14, baseFreq: 140, volume: 0.28)
        buffers[.magicBolt] = makeTone(sampleRate: sampleRate, duration: 0.22, startFreq: 980, endFreq: 320, volume: 0.20)
        buffers[.heal] = makeArpeggio(sampleRate: sampleRate, notes: [523.25, 659.25, 783.99, 1046.50], stepDuration: 0.06, volume: 0.16)
        buffers[.buffOrChest] = makeArpeggio(sampleRate: sampleRate, notes: [587.33, 739.99, 880.00], stepDuration: 0.07, volume: 0.18)
        buffers[.trapDamage] = makeNoiseBurst(sampleRate: sampleRate, duration: 0.20, baseFreq: 95, volume: 0.26)
        buffers[.levelUp] = makeArpeggio(sampleRate: sampleRate, notes: [440.0, 554.37, 659.25, 880.0, 1108.73], stepDuration: 0.075, volume: 0.20)
        buffers[.victory] = makeArpeggio(sampleRate: sampleRate, notes: [523.25, 659.25, 783.99, 1046.50, 1318.51], stepDuration: 0.09, volume: 0.20)
    }
    
    private func makeTone(sampleRate: Double, duration: Double, startFreq: Double, endFreq: Double, volume: Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        
        guard let data = buffer.floatChannelData?[0] else { return nil }
        var phase: Double = 0.0
        
        for i in 0..<Int(frameCount) {
            let progress = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * progress
            let envelope = Float(sin(progress * .pi)) * Float(1.0 - progress * 0.4)
            
            phase += (2.0 * .pi * freq) / sampleRate
            data[i] = Float(sin(phase)) * volume * envelope
        }
        return buffer
    }
    
    private func makeNoiseBurst(sampleRate: Double, duration: Double, baseFreq: Double, volume: Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        
        guard let data = buffer.floatChannelData?[0] else { return nil }
        var phase: Double = 0.0
        
        for i in 0..<Int(frameCount) {
            let progress = Double(i) / Double(frameCount)
            let decay = Float(pow(1.0 - progress, 2.2))
            let freq = baseFreq * (1.0 - progress * 0.5)
            phase += (2.0 * .pi * freq) / sampleRate
            
            let punch = Float(sin(phase)) * 0.65
            let grit = Float.random(in: -0.35...0.35)
            data[i] = (punch + grit) * volume * decay
        }
        return buffer
    }
    
    private func makeArpeggio(sampleRate: Double, notes: [Double], stepDuration: Double, volume: Float) -> AVAudioPCMBuffer? {
        let totalDuration = Double(notes.count) * stepDuration
        let frameCount = AVAudioFrameCount(sampleRate * totalDuration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        
        guard let data = buffer.floatChannelData?[0] else { return nil }
        let framesPerStep = Int(sampleRate * stepDuration)
        var phase: Double = 0.0
        
        for i in 0..<Int(frameCount) {
            let noteIdx = min(notes.count - 1, i / max(1, framesPerStep))
            let localProgress = Double(i % max(1, framesPerStep)) / Double(max(1, framesPerStep))
            let env = Float(1.0 - localProgress * 0.65)
            
            phase += (2.0 * .pi * notes[noteIdx]) / sampleRate
            data[i] = Float(sin(phase)) * volume * env
        }
        return buffer
    }
}
