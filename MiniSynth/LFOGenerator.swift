//
//  LFOGenerator.swift
//  MiniSynth
//
//  Low Frequency Oscillator that generates a sine wave
//

import AVFoundation

class LFOGenerator {
    private(set) var sourceNode: AVAudioSourceNode!

    // LFO parameters
    var frequency: Double = 5.0  // LFO frequency in Hz (default 5Hz)
    var amplitude: Float = 1.0   // LFO amplitude (0.0 to 1.0)

    // Phase storage - use class to maintain state across render calls
    private class PhaseStorage {
        var value: Double = 0
    }
    private let phaseStorage = PhaseStorage()

    init(format: AVAudioFormat) {
        setupSourceNode(format: format)
    }

    private func setupSourceNode(format: AVAudioFormat) {
        let sampleRate = format.sampleRate
        let phaseStorage = self.phaseStorage

        // Create the audio source node that generates the LFO sine wave
        sourceNode = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }

            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            var phase = phaseStorage.value

            #if DEBUG
            struct LFODebugCounter {
                static var count = 0
            }
            if LFODebugCounter.count < 1 {
                LFODebugCounter.count += 1
                print("LFO Render called! FrameCount: \(frameCount), Initial Phase: \(phase), Frequency: \(self.frequency)")
            }
            #endif

            for frame in 0..<Int(frameCount) {
                // Calculate sine wave sample for LFO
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

            #if DEBUG
            if LFODebugCounter.count == 1 {
                LFODebugCounter.count += 1
                let firstBuffer = ablPointer[0].mData?.assumingMemoryBound(to: Float.self)
                print("LFO First samples written: \(firstBuffer?[0] ?? 0), \(firstBuffer?[1] ?? 0), Final Phase: \(phase)")
            }
            #endif

            // Store phase back
            phaseStorage.value = phase

            return noErr
        }
    }
}
