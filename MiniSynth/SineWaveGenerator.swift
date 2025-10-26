//
//  SineWaveGenerator.swift
//  MiniSynth
//
//  FM sine wave generator
//

import AVFoundation

class SineWaveGenerator {
    private let audioEngine = AVAudioEngine()
    private var lfoUnit: AVAudioUnit?
    private var oscUnit: AVAudioUnit?
    private var silentUnit: AVAudioUnit?
    private let format: AVAudioFormat

    init() {
        format = audioEngine.outputNode.inputFormat(forBus: 0)
        setupAudioEngine()
    }

    private func setupAudioEngine() {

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

        let silentDesc = AudioComponentDescription(
            componentType: kAudioUnitType_Generator,
            componentSubType: 0x73696c30,  // 'sil0'
            componentManufacturer: 0x64656d6f,  // 'demo'
            componentFlags: 0,
            componentFlagsMask: 0
        )

        AUAudioUnit.registerSubclass(ModulatedOscillatorAudioUnit.self, as: oscDesc, name: "Modulated Oscillator", version: 1)
        AUAudioUnit.registerSubclass(LFOAudioUnit.self, as: lfoDesc, name: "LFO", version: 1)
        AUAudioUnit.registerSubclass(SilentGenerator.self, as: silentDesc, name: "Silent", version: 1)

        // Instantiate Silent Generator
        AVAudioUnit.instantiate(with: silentDesc, options: []) { [weak self] unit, _ in
            guard let self = self, let unit = unit else { return }
            self.silentUnit = unit
            self.audioEngine.attach(unit)
        }

        // Instantiate LFO
        AVAudioUnit.instantiate(with: lfoDesc, options: []) { [weak self] unit, _ in
            guard let self = self, let unit = unit else { return }

            if let lfo = unit.auAudioUnit as? LFOAudioUnit {
                lfo.frequency = 5.0
                lfo.amplitude = 1.0
            }

            self.lfoUnit = unit
            self.audioEngine.attach(unit)
        }

        // Instantiate Oscillator
        AVAudioUnit.instantiate(with: oscDesc, options: []) { [weak self] unit, _ in
            guard let self = self, let unit = unit else { return }

            if let osc = unit.auAudioUnit as? ModulatedOscillatorAudioUnit {
                osc.frequency = 440.0
                osc.amplitude = 0.3
            }

            self.oscUnit = unit
            self.audioEngine.attach(unit)

            // Initially connect silent generator to oscillator input
            if let silent = self.silentUnit {
                self.audioEngine.connect(silent, to: unit, fromBus: 0, toBus: 0, format: self.format)
            }

            self.audioEngine.connect(unit, to: self.audioEngine.mainMixerNode, format: self.format)
            self.audioEngine.connect(self.audioEngine.mainMixerNode, to: self.audioEngine.outputNode, format: self.format)
        }
    }

    func connectLFO() {
        guard let lfo = lfoUnit, let osc = oscUnit else { return }
        // Disconnect whatever is connected, then connect LFO
        audioEngine.disconnectNodeInput(osc, bus: 0)
        audioEngine.connect(lfo, to: osc, fromBus: 0, toBus: 0, format: format)
    }

    func disconnectLFO() {
        guard let silent = silentUnit, let osc = oscUnit else { return }
        // Disconnect LFO, then connect silent generator
        audioEngine.disconnectNodeInput(osc, bus: 0)
        audioEngine.connect(silent, to: osc, fromBus: 0, toBus: 0, format: format)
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
