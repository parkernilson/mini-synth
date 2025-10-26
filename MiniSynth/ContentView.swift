//
//  ContentView.swift
//  MiniSynth
//
//  Created by Parker Nilson on 10/24/25.
//

import SwiftUI

struct ContentView: View {
    @State private var audioManager = AudioManager()

    var body: some View {
        VStack(spacing: 20) {
            Text("MiniSynth")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text(audioManager.isPlaying ? "Playing 440Hz Sine Wave" : "Stopped")
                .font(.title3)
                .foregroundColor(audioManager.isPlaying ? .green : .gray)

            Button(action: {
                audioManager.togglePlayback()
            }) {
                Text(audioManager.isPlaying ? "Stop" : "Play")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 200, height: 60)
                    .background(audioManager.isPlaying ? Color.red : Color.blue)
                    .cornerRadius(10)
            }

            if audioManager.isPlaying {
                Button(action: {
                    audioManager.toggleLFO()
                }) {
                    Text(audioManager.lfoConnected ? "Disconnect LFO" : "Connect LFO")
                        .font(.title3)
                        .foregroundColor(.white)
                        .frame(width: 200, height: 50)
                        .background(audioManager.lfoConnected ? Color.orange : Color.green)
                        .cornerRadius(10)
                }
            }
        }
        .padding()
    }
}

// Observable object to manage audio state
@Observable
class AudioManager {
    var isPlaying = false
    var lfoConnected = false
    private var sineWaveGenerator: SineWaveGenerator?

    func togglePlayback() {
        if isPlaying {
            stop()
        } else {
            play()
        }
    }

    func play() {
        sineWaveGenerator = SineWaveGenerator()
        sineWaveGenerator?.start()
        isPlaying = true
    }

    func stop() {
        sineWaveGenerator?.stop()
        sineWaveGenerator = nil
        isPlaying = false
        lfoConnected = false
    }

    func toggleLFO() {
        if lfoConnected {
            sineWaveGenerator?.disconnectLFO()
            lfoConnected = false
        } else {
            sineWaveGenerator?.connectLFO()
            lfoConnected = true
        }
    }
}

#Preview {
    ContentView()
}
