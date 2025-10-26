//
//  LFOAudioUnit.swift
//  MiniSynth
//
//  LFO generator audio unit
//

import AVFoundation

class LFOAudioUnit: AUAudioUnit {
    private var outputBus: AUAudioUnitBus!
    private var outputBusArray: AUAudioUnitBusArray!

    private class PhaseStorage {
        var value: Double = 0
    }
    private let phaseStorage = PhaseStorage()

    var frequency: Double = 5.0
    var amplitude: Float = 1.0

    override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
        try super.init(componentDescription: componentDescription, options: options)

        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        outputBus = try! AUAudioUnitBus(format: format)
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])
    }

    override var outputBusses: AUAudioUnitBusArray {
        return outputBusArray
    }

    override var internalRenderBlock: AUInternalRenderBlock {
        let phaseStorage = self.phaseStorage

        return { [weak self] (_, _, frameCount, _, outputData, _, _) in
            guard let self = self else { return noErr }

            let outputBuffer = UnsafeMutableAudioBufferListPointer(outputData)
            let sampleRate = self.outputBus.format.sampleRate
            var phase = phaseStorage.value

            for frame in 0..<Int(frameCount) {
                let sample = sin(2.0 * Double.pi * phase) * Double(self.amplitude)
                phase += self.frequency / sampleRate
                if phase >= 1.0 { phase -= 1.0 }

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

            phaseStorage.value = phase
            return noErr
        }
    }

    override var canProcessInPlace: Bool { false }
}
