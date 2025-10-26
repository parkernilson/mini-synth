//
//  LFOAudioUnit.swift
//  MiniSynth
//
//  LFO as an AUAudioUnit so it can be properly connected via AVAudioEngine
//

import AVFoundation
import AudioToolbox

class LFOAudioUnit: AUAudioUnit {
    private var outputBus: AUAudioUnitBus!
    private var outputBusArray: AUAudioUnitBusArray!

    // Phase storage
    private class PhaseStorage {
        var value: Double = 0
    }
    private let phaseStorage = PhaseStorage()

    var frequency: Double = 5.0
    var amplitude: Float = 1.0

    override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
        try super.init(componentDescription: componentDescription, options: options)
        setupAudioBuses()
    }

    private func setupAudioBuses() {
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!

        outputBus = try! AUAudioUnitBus(format: format)
        outputBus.maximumChannelCount = 2
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])
    }

    override var outputBusses: AUAudioUnitBusArray {
        return outputBusArray
    }

    override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        print("LFOAudioUnit: allocateRenderResources called")
    }

    override var internalRenderBlock: AUInternalRenderBlock {
        let phaseStorage = self.phaseStorage

        return { [weak self] (
            actionFlags,
            timestamp,
            frameCount,
            outputBusNumber,
            outputData,
            renderEvents,
            pullInputBlock
        ) in
            guard let self = self else { return noErr }

            let outputBuffer = UnsafeMutableAudioBufferListPointer(outputData)
            let sampleRate = self.outputBus.format.sampleRate
            var phase = phaseStorage.value

            #if DEBUG
            struct LFODebugCounter {
                static var count = 0
            }
            if LFODebugCounter.count < 1 {
                LFODebugCounter.count += 1
                print("LFO AUAudioUnit Render called! FrameCount: \(frameCount), Frequency: \(self.frequency)")
            }
            #endif

            for frame in 0..<Int(frameCount) {
                let sample = sin(2.0 * Double.pi * phase) * Double(self.amplitude)

                phase += self.frequency / sampleRate
                if phase >= 1.0 {
                    phase -= 1.0
                }

                // Write to all output channels
                for bufferIndex in 0..<outputBuffer.count {
                    let buffer = outputBuffer[bufferIndex]
                    let channelData = buffer.mData?.assumingMemoryBound(to: Float.self)
                    let numChannels = Int(buffer.mNumberChannels)

                    if numChannels == 1 {
                        channelData?[frame] = Float(sample)
                    } else {
                        for channel in 0..<numChannels {
                            channelData?[frame * numChannels + channel] = Float(sample)
                        }
                    }
                }
            }

            #if DEBUG
            if LFODebugCounter.count == 1 {
                LFODebugCounter.count += 1
                let firstBuffer = outputBuffer[0].mData?.assumingMemoryBound(to: Float.self)
                print("LFO First samples: \(firstBuffer?[0] ?? 0), \(firstBuffer?[1] ?? 0)")
            }
            #endif

            phaseStorage.value = phase

            return noErr
        }
    }

    override var canProcessInPlace: Bool {
        return false
    }
}
