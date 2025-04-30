//
//  SplashScreenView.swift
//  Oso game
//
//  Created by David Pacheco on 4/24/25.
//

import SwiftUI

struct SplashScreenView: View {
    @State private var isGameStarted = false

    var body: some View {
        if isGameStarted {
            GameView()
        } else {
            ZStack {
                Color.blue.opacity(0.2).ignoresSafeArea()

                VStack(spacing: 40) {
                    Text("OSO")
                        .font(.system(size: 70, weight: .bold, design: .rounded))
                        .foregroundColor(.blue)
                        .shadow(color: .gray, radius: 2, x: 2, y: 2)

                    Image("OsoSplashScreen") // Assuming this is the name of your image asset
                        .resizable()
                        .scaledToFit()
                        .frame(width: 300, height: 300)
                        .shadow(color: .gray.opacity(0.5), radius: 5, x: 0, y: 5) // Optional shadow

                    VStack(spacing: 20) {
                        Text("The Classic O-S-O Game")
                            .font(.title2)
                            .foregroundColor(.gray)

                        Text("Form 'OSO' patterns to score points!")
                            .font(.headline)
                            .foregroundColor(.gray)
                    }

                    Button(action: {
                        isGameStarted = true
                    }) {
                        Text("Start Game")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .frame(width: 200, height: 60)
                            .background(Color.blue)
                            .cornerRadius(15)
                            .shadow(radius: 5)
                    }
                }
                .padding()
            }
            .transition(.opacity)
            .animation(.easeInOut, value: isGameStarted)
        }
    }
}

#Preview {
    SplashScreenView()
}
