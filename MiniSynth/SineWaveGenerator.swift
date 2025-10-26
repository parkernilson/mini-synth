//
//  SineWaveGenerator.swift
//  MiniSynth
//
//  FM sine wave generator
//

import AVFoundation

class SineWaveGenerator {
    private let audioEngine = AVAudioEngine()

    init() {
        setupAudioEngine()
    }

    private func setupAudioEngine() {
        let format = audioEngine.outputNode.inputFormat(forBus: 0)

        // Register audio units
        let oscDesc = AudioComponentDescription(
            componentType: kAudioUnitType_MusicEffect,
            componentSubType: 0x6d6f7363,  // 'mosc'
            componentManufacturer: 0x64656d6f,  // 'demo'
            componentFlags: 0,
            componentFlagsMask: 0
        )

        let lfoDesc = AudioComponentDescription(
            componentType: kAudioUnitType_Generator,
            componentSubType: 0x6c666f31,  // 'lfo1'
            componentManufacturer: 0x64656d6f,  // 'demo'
            componentFlags: 0,
            componentFlagsMask: 0
        )

        AUAudioUnit.registerSubclass(ModulatedOscillatorAudioUnit.self, as: oscDesc, name: "Modulated Oscillator", version: 1)
        AUAudioUnit.registerSubclass(LFOAudioUnit.self, as: lfoDesc, name: "LFO", version: 1)
        
        // TODO: I think I can use the helpers from AudioKit to instantiate and register these AVAudioUnits better:
        // See Oscillator from SoundpipeAudioKit, where it instantiates its avAudioNode like this:
        // public var avAudioNode = instantiate(instrument: "oscl")
        // This works because they have set up a global way to instantiate audio nodes via semaphores.
        
        // Instantiate and connect
        AVAudioUnit.instantiate(with: lfoDesc, options: []) { [weak self] lfoUnit, _ in
            guard let self = self, let lfoUnit = lfoUnit else { return }

            if let lfo = lfoUnit.auAudioUnit as? LFOAudioUnit {
                lfo.frequency = 5.0
                lfo.amplitude = 1.0
            }

            AVAudioUnit.instantiate(with: oscDesc, options: []) { [weak self] oscUnit, _ in
                guard let self = self, let oscUnit = oscUnit else { return }

                if let osc = oscUnit.auAudioUnit as? ModulatedOscillatorAudioUnit {
                    osc.frequency = 440.0
                    osc.amplitude = 0.3
                }

                self.audioEngine.attach(lfoUnit)
                self.audioEngine.attach(oscUnit)
                // TODO: how do I set this up in a way such that I can dynamically connect and
                // disconnect the audio units from eachother?
                // When I comment out the connect from lfoUnot to oscUnit, it stops working...
                // Why exactly is that?
                self.audioEngine.connect(lfoUnit, to: oscUnit, fromBus: 0, toBus: 0, format: format)
                self.audioEngine.connect(oscUnit, to: self.audioEngine.mainMixerNode, format: format)
                self.audioEngine.connect(self.audioEngine.mainMixerNode, to: self.audioEngine.outputNode, format: format)
            }
        }
    }

    func start() {
        do {
            try audioEngine.start()
        } catch {
            print("Error starting audio engine: \(error)")
        }
    }

    func stop() {
        audioEngine.stop()
    }
}
