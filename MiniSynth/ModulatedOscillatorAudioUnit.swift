//
//  ModulatedOscillatorAudioUnit.swift
//  MiniSynth
//
//  Oscillator with frequency modulation input
//

import AVFoundation

class ModulatedOscillatorAudioUnit: AUAudioUnit {
    private var inputBus: AUAudioUnitBus!
    private var outputBus: AUAudioUnitBus!
    private var inputBusArray: AUAudioUnitBusArray!
    private var outputBusArray: AUAudioUnitBusArray!

    private class PhaseStorage {
        var value: Double = 0
    }
    private let phaseStorage = PhaseStorage()

    var frequency: Double = 440.0
    var amplitude: Float = 0.3
    var modulationAmount: Double = 100.0

    override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
        try super.init(componentDescription: componentDescription, options: options)

        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!

        inputBus = try! AUAudioUnitBus(format: format)
        inputBus.shouldAllocateBuffer = true
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inputBus])

        outputBus = try! AUAudioUnitBus(format: format)
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])
    }

    override var inputBusses: AUAudioUnitBusArray {
        return inputBusArray
    }

    override var outputBusses: AUAudioUnitBusArray {
        return outputBusArray
    }

    override var internalRenderBlock: AUInternalRenderBlock {
        let phaseStorage = self.phaseStorage

        return { [weak self] (_, timestamp, frameCount, _, outputData, _, pullInputBlock) in
            guard let self = self else { return noErr }

            let outputBuffer = UnsafeMutableAudioBufferListPointer(outputData)
            let sampleRate = self.outputBus.format.sampleRate
            let inputChannelCount = Int(self.inputBus.format.channelCount)

            var inputBufferList = AudioBufferList()
            inputBufferList.mNumberBuffers = UInt32(inputChannelCount)

            let inputData = UnsafeMutablePointer<Float>.allocate(capacity: Int(frameCount) * inputChannelCount)
            defer { inputData.deallocate() }

            withUnsafeMutablePointer(to: &inputBufferList) { ablPtr in
                let bufferListPtr = UnsafeMutableAudioBufferListPointer(ablPtr)
                for i in 0..<inputChannelCount {
                    bufferListPtr[i].mNumberChannels = 1
                    bufferListPtr[i].mDataByteSize = frameCount * UInt32(MemoryLayout<Float>.size)
                    bufferListPtr[i].mData = UnsafeMutableRawPointer(inputData.advanced(by: i * Int(frameCount)))
                }
            }

            // Try to pull input (modulation) signal
            var hasInput = false
            if let pullBlock = pullInputBlock {
                var pullFlags = AudioUnitRenderActionFlags()
                var status: OSStatus = noErr
                withUnsafeMutablePointer(to: &inputBufferList) { ablPtr in
                    status = pullBlock(&pullFlags, timestamp, frameCount, 0, ablPtr)
                }
                hasInput = (status == noErr)
            }

            #if DEBUG
            struct DebugCounter {
                static var count = 0
            }
            if DebugCounter.count < 3 {
                DebugCounter.count += 1
                print("Osc render: hasInput=\(hasInput), pullInputBlock=\(pullInputBlock != nil)")
            }
            #endif

            var phase = phaseStorage.value

            for frame in 0..<Int(frameCount) {
                let modulationValue: Float = hasInput ? inputData[frame] : 0.0
                let modulatedFrequency = self.frequency + (Double(modulationValue) * self.modulationAmount)
                let sample = sin(2.0 * Double.pi * phase) * Double(self.amplitude)

                phase += modulatedFrequency / sampleRate
                if phase >= 1.0 { phase -= 1.0 }
                if phase < 0.0 { phase += 1.0 }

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
