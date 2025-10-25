//
//  ModuleView.swift
//  MiniSynth
//
//  Created by Parker Nilson on 10/24/25.
//

import AudioKit
import SoundpipeAudioKit
import SwiftUI

@Observable
class ModuleConductor: HasAudioEngine {
    let engine = AudioEngine()
    let osc = Oscillator()
    let osc2 = Oscillator()
    
    init() {
        osc.amplitude = 0.2
        osc.frequency = 880
        osc2.amplitude = 0.2
        osc2.frequency = 440
        engine.output = osc
    }
    
    func startOscillators() {
        osc.start()
        osc2.start()
    }
    
    func stopOscillators() {
        osc.stop()
        osc2.stop()
    }
    
    var isPlaying = false {
        didSet {
            isPlaying ? startOscillators() : stopOscillators()
        }
    }
    
    func switchOscillators() {
        engine.output = engine.output === osc ? osc2 : osc
    }
    
    func start() {
        do {
            try engine.start()
        } catch {
            print("AudioEngine didn't start: \(error)")
        }
    }
    
    func stop() {
        engine.stop()
    }
}

struct ModuleView: View {
    @State
    var conductor = ModuleConductor()
    
    var body: some View {
        VStack {
            Text("Audio Module")
                .font(.title)
            
            Button(action: {
                conductor.isPlaying.toggle()
            }) {
                Text(conductor.isPlaying ? "Stop" : "Play")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(conductor.isPlaying ? Color.red : Color.green)
                    .cornerRadius(8)
            }
            
            Button(action: {
                conductor.switchOscillators()
            }) {
                Text("Switch Oscillators")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(8)
            }
        }
        .onAppear {
            conductor.start()
        }
        .onDisappear {
            conductor.stop()
        }
    }
}

#Preview {
    ModuleView()
}
