//
//  SineWaveGenerator.swift
//  MiniSynth
//
//  Simple sine wave generator using AVAudioEngine
//

import AVFoundation

class SineWaveGenerator {
    private let audioEngine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode!
    private var currentPhase: Double = 0

    // Sine wave parameters
    var frequency: Double = 440.0  // A4 note
    var amplitude: Float = 0.3     // Volume (0.0 to 1.0)

    init() {
        setupAudioEngine()
    }

    private func setupAudioEngine() {
        let mainMixer = audioEngine.mainMixerNode
        let outputNode = audioEngine.outputNode
        let format = outputNode.inputFormat(forBus: 0)

        let sampleRate = format.sampleRate
        var phase: Double = 0

        // Create the audio source node that generates the sine wave
        sourceNode = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }

            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)

            for frame in 0..<Int(frameCount) {
                // Calculate sine wave sample
                let sample = sin(2.0 * Double.pi * phase) * Double(self.amplitude)

                // Advance phase
                phase += self.frequency / sampleRate
                if phase >= 1.0 {
                    phase -= 1.0
                }

                // Write sample to all channels
                for buffer in ablPointer {
                    let buf: UnsafeMutableBufferPointer<Float> = UnsafeMutableBufferPointer(buffer)
                    buf[frame] = Float(sample)
                }
            }

            return noErr
        }

        // Connect the nodes: sourceNode -> mainMixer -> output
        audioEngine.attach(sourceNode)
        audioEngine.connect(sourceNode, to: mainMixer, format: format)
        audioEngine.connect(mainMixer, to: outputNode, format: format)
    }

    func start() {
        do {
            try audioEngine.start()
            print("Audio engine started - playing sine wave at \(frequency)Hz")
        } catch {
            print("Error starting audio engine: \(error)")
        }
    }

    func stop() {
        audioEngine.stop()
        print("Audio engine stopped")
    }
}
