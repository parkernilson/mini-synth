//
//  SilentGenerator.swift
//  MiniSynth
//
//  Outputs silence (zeros) - used as a placeholder input
//

import AVFoundation

class SilentGenerator: AUAudioUnit {
    private var outputBus: AUAudioUnitBus!
    private var outputBusArray: AUAudioUnitBusArray!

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
        return { (_, _, frameCount, _, outputData, _, _) in
            let outputBuffer = UnsafeMutableAudioBufferListPointer(outputData)

            // Write zeros to all buffers
            for bufferIndex in 0..<outputBuffer.count {
                let buffer = outputBuffer[bufferIndex]
                if let data = buffer.mData {
                    memset(data, 0, Int(buffer.mDataByteSize))
                }
            }

            return noErr
        }
    }

    override var canProcessInPlace: Bool { false }
}
