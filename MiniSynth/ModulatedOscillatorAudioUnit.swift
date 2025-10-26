//
//  ModulatedOscillatorAudioUnit.swift
//  MiniSynth
//
//  Custom audio unit that accepts modulation input on bus 0 and outputs modulated sine wave on bus 0
//

import AVFoundation
import AudioToolbox

class ModulatedOscillatorAudioUnit: AUAudioUnit {
    private var inputBus: AUAudioUnitBus!
    private var outputBus: AUAudioUnitBus!
    private var inputBusArray: AUAudioUnitBusArray!
    private var outputBusArray: AUAudioUnitBusArray!

    // Atomic storage for phase
    private class PhaseStorage {
        var value: Double = 0
    }
    private let phaseStorage = PhaseStorage()

    var frequency: Double = 440.0
    var amplitude: Float = 0.3
    var modulationAmount: Double = 100.0  // How much the input affects frequency

    override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
        try super.init(componentDescription: componentDescription, options: options)

        setupAudioBuses()
    }

    private func setupAudioBuses() {
        // Create default format (44.1kHz, stereo)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!

        // Create input bus (for modulation signal)
        inputBus = try! AUAudioUnitBus(format: format)
        inputBus.maximumChannelCount = 2
        inputBus.shouldAllocateBuffer = true  // Tell framework to allocate buffer for input
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inputBus])

        // Create output bus (for audio output)
        outputBus = try! AUAudioUnitBus(format: format)
        outputBus.maximumChannelCount = 2
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])
    }

    override var inputBusses: AUAudioUnitBusArray {
        return inputBusArray
    }

    override var outputBusses: AUAudioUnitBusArray {
        return outputBusArray
    }

    override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        print("ModulatedOscillatorAudioUnit: allocateRenderResources called")
        print("  Input bus 0 format: \(inputBus.format)")
        print("  Output bus 0 format: \(outputBus.format)")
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
            let outputChannelCount = Int(self.outputBus.format.channelCount)

            // Prepare input buffer for modulation signal - match the input format
            let inputChannelCount = Int(self.inputBus.format.channelCount)

            // Create proper buffer list for input with correct number of buffers
            var inputBufferList = AudioBufferList()
            inputBufferList.mNumberBuffers = UInt32(inputChannelCount)

            // Allocate a single interleaved buffer for simplicity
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

            // Pull input (modulation) signal
            var pullFlags = AudioUnitRenderActionFlags()
            var status: OSStatus = noErr

            #if DEBUG
            struct PullDebug {
                static var count = 0
            }
            if PullDebug.count < 1 {
                PullDebug.count += 1
                print("pullInputBlock is nil: \(pullInputBlock == nil)")
            }
            #endif

            withUnsafeMutablePointer(to: &inputBufferList) { ablPtr in
                status = pullInputBlock?(&pullFlags, timestamp, frameCount, 0, ablPtr) ?? -1
            }

            let hasInput = (status == noErr)

            // Get current phase
            var phase = phaseStorage.value

            // Debug: Print first render to verify LFO
            #if DEBUG
            struct DebugCounter {
                static var count = 0
            }
            if DebugCounter.count < 1 {
                DebugCounter.count += 1
                print("HasInput: \(hasInput), Status: \(status), FrameCount: \(frameCount)")
                if hasInput && frameCount > 0 {
                    print("First LFO samples: \(inputData[0]), \(inputData[min(1, Int(frameCount)-1)])")
                }
            }
            #endif

            // Generate output samples
            for frame in 0..<Int(frameCount) {
                // Get modulation value from input (0 if no input connected)
                // Read only first channel of input
                var modulationValue: Float = 0.0
                if hasInput {
                    modulationValue = inputData[frame]
                }

                // Apply frequency modulation
                let modulatedFrequency = self.frequency + (Double(modulationValue) * self.modulationAmount)

                // Generate sine wave sample
                let sample = sin(2.0 * Double.pi * phase) * Double(self.amplitude)

                // Advance phase
                phase += modulatedFrequency / sampleRate
                if phase >= 1.0 {
                    phase -= 1.0
                }
                if phase < 0.0 {
                    phase += 1.0
                }

                // Write to all output channels (properly handle interleaved/non-interleaved)
                for bufferIndex in 0..<outputBuffer.count {
                    let buffer = outputBuffer[bufferIndex]
                    let channelData = buffer.mData?.assumingMemoryBound(to: Float.self)
                    let numChannels = Int(buffer.mNumberChannels)

                    if numChannels == 1 {
                        // Non-interleaved: one channel per buffer
                        channelData?[frame] = Float(sample)
                    } else {
                        // Interleaved: multiple channels in one buffer
                        for channel in 0..<numChannels {
                            channelData?[frame * numChannels + channel] = Float(sample)
                        }
                    }
                }
            }

            // Store phase back
            phaseStorage.value = phase

            return noErr
        }
    }

    override var canProcessInPlace: Bool {
        return false
    }
}
