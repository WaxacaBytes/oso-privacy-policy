//
//  SplashScreenView.swift
//  Oso game
//
//  Created by David Pacheco on 4/24/25.
//

import SwiftUI

struct SplashScreenView: View {
    @State private var isGameStarted = false
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        if isGameStarted {
            GameView()
                .environmentObject(localizationManager)
        } else {
            ZStack {
                Color.blue.opacity(0.2).ignoresSafeArea()

                VStack(spacing: 40) {
                    Text(localized: "oso_game_title", localizationManager: localizationManager)
                        .font(.system(size: 70, weight: .bold, design: .rounded))
                        .foregroundColor(.blue)
                        .shadow(color: .gray, radius: 2, x: 2, y: 2)

                    Image("OsoSplashScreen") // Assuming this is the name of your image asset
                        .resizable()
                        .scaledToFit()
                        .frame(width: 300, height: 300)
                        .shadow(color: .gray.opacity(0.5), radius: 5, x: 0, y: 5) // Optional shadow

                    VStack(spacing: 20) {
                        Text(localized: "splash_subtitle", localizationManager: localizationManager)
                            .font(.title2)
                            .foregroundColor(.gray)

                        Text(localized: "splash_description", localizationManager: localizationManager)
                            .font(.headline)
                            .foregroundColor(.gray)
                    }
                }
                .padding()
                .onAppear {
                    // Wait for 3 seconds then start the game
                    Task {
                        try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
                        isGameStarted = true
                    }
                }
            }
            .transition(.opacity)
            .animation(.easeInOut, value: isGameStarted)
        }
    }
}

#Preview {
    SplashScreenView()
        .environmentObject(LocalizationManager.shared)
}
