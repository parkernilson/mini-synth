//
//  SineWaveGenerator.swift
//  MiniSynth
//
//  Simple sine wave generator using AVAudioEngine
//

import AVFoundation

class SineWaveGenerator {
    private let audioEngine = AVAudioEngine()
    private var oscillatorNode: AVAudioSourceNode!
    private var lfoNode: AVAudioSourceNode!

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

        // Create component description for our custom audio unit
        var componentDescription = AudioComponentDescription()
        componentDescription.componentType = kAudioUnitType_MusicEffect  // Use MusicEffect which supports input and output
        componentDescription.componentSubType = 0x6d6f7363  // 'mosc' - modulated oscillator
        componentDescription.componentManufacturer = 0x64656d6f  // 'demo'
        componentDescription.componentFlags = 0
        componentDescription.componentFlagsMask = 0

        // Register our custom audio unit
        AUAudioUnit.registerSubclass(
            ModulatedOscillatorAudioUnit.self,
            as: componentDescription,
            name: "Modulated Oscillator",
            version: 1
        )

        // Register LFO audio unit
        var lfoComponentDescription = AudioComponentDescription()
        lfoComponentDescription.componentType = kAudioUnitType_Generator
        lfoComponentDescription.componentSubType = 0x6c666f31  // 'lfo1'
        lfoComponentDescription.componentManufacturer = 0x64656d6f  // 'demo'
        lfoComponentDescription.componentFlags = 0
        lfoComponentDescription.componentFlagsMask = 0

        AUAudioUnit.registerSubclass(
            LFOAudioUnit.self,
            as: lfoComponentDescription,
            name: "LFO Generator",
            version: 1
        )

        // Instantiate LFO audio unit first
        AVAudioUnit.instantiate(with: lfoComponentDescription, options: []) { [weak self] lfoAVAudioUnit, lfoError in
            guard let self = self else { return }

            if let lfoError = lfoError {
                print("Failed to instantiate LFO: \(lfoError.localizedDescription)")
                return
            }

            guard let lfoAudioUnit = lfoAVAudioUnit else {
                print("LFO audio unit is nil")
                return
            }

            print("LFO audio unit instantiated successfully")

            if let lfoUnit = lfoAudioUnit.auAudioUnit as? LFOAudioUnit {
                lfoUnit.frequency = 5.0
                lfoUnit.amplitude = 1.0
                print("LFO configured: freq=5Hz, amp=1.0")
            }

            // Now instantiate the oscillator audio unit
            AVAudioUnit.instantiate(with: componentDescription, options: []) { [weak self] avAudioUnit, error in
                guard let self = self else { return }

                if let error = error {
                    print("Failed to instantiate oscillator: \(error.localizedDescription)")
                    return
                }

                guard let audioUnit = avAudioUnit else {
                    print("Oscillator audio unit is nil")
                    return
                }

                print("Oscillator audio unit instantiated successfully")

                if let customUnit = audioUnit.auAudioUnit as? ModulatedOscillatorAudioUnit {
                    customUnit.frequency = self.frequency
                    customUnit.amplitude = self.amplitude
                    print("Oscillator configured")
                }

                // Attach nodes
                self.audioEngine.attach(lfoAudioUnit)
                self.audioEngine.attach(audioUnit)
                print("Nodes attached to engine")

                // Connect LFO to oscillator's input bus 0
                self.audioEngine.connect(lfoAudioUnit, to: audioUnit, fromBus: 0, toBus: 0, format: format)
                print("LFO connected to oscillator input bus 0")

                // Connect oscillator to output
                self.audioEngine.connect(audioUnit, to: mainMixer, format: format)
                self.audioEngine.connect(mainMixer, to: outputNode, format: format)
                print("Oscillator connected to output")

                print("Audio graph set up successfully!")
            }
        }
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
