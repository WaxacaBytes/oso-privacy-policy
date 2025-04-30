import Foundation
import Combine
import SwiftUI // Needed for ObservableObject

// Key for UserDefaults
private let selectedLanguageKey = "SelectedLanguageKey"

class LanguageManager: ObservableObject {
    // Singleton for easy access, though EnvironmentObject is preferred in SwiftUI views
    static let shared = LanguageManager()

    // Published property to notify SwiftUI views of changes
    @Published var currentLanguage: String {
        didSet {
            // Save the new language selection whenever it changes
            UserDefaults.standard.set(currentLanguage, forKey: selectedLanguageKey)
            // Ensure the bundle is updated
            objectWillChange.send()
        }
    }

    // Computed property to get the bundle for the current language
    var bundle: Bundle {
        // Try to get the path for the current language
        let path = Bundle.main.path(forResource: currentLanguage, ofType: "lproj")
        // If that fails, try to get the path for English
        ?? Bundle.main.path(forResource: "en", ofType: "lproj")! // <--- Force unwrap
        // Create a bundle from the path, or return the main bundle if that fails too
        return Bundle(path: path) ?? Bundle.main
    }

    private init() {
        // Load the saved language or default to Spanish ("es")
        self.currentLanguage = UserDefaults.standard.string(forKey: selectedLanguageKey) ?? "es"
    }

    // Function to switch language
    func switchLanguage() {
        if currentLanguage == "en" {
            currentLanguage = "es"
        } else {
            currentLanguage = "en"
        }
        print("Switched language to: \(currentLanguage)")
        print("Current bundle path: \(bundle.bundlePath)")
    }
}

// Helper extension for easy localization within Views
extension String {
    func localized(using languageManager: LanguageManager) -> String {
        return NSLocalizedString(self, tableName: nil, bundle: languageManager.bundle, value: "", comment: "")
    }
}
