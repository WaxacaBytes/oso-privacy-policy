//
//  Oso_gameApp.swift
//  Oso game
//
//  Created by David Pacheco on 4/24/25.
//

import SwiftUI

@main
struct Oso_gameApp: App {
    // Create the localization manager instance
    @StateObject private var localizationManager = LocalizationManager.shared

    var body: some Scene {
        WindowGroup {
            SplashScreenView()
                // Inject the manager into the environment
                .environmentObject(localizationManager)
        }
    }
}
