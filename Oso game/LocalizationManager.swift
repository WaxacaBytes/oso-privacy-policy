import Foundation
import SwiftUI

class LocalizationManager: ObservableObject {
    // Published property to notify views of language changes
    @Published var currentLanguage: String = UserDefaults.standard.stringArray(forKey: "AppleLanguages")?.first ?? Locale.preferredLanguages.first?.split(separator: "-").first.map(String.init) ?? "en" {
        didSet {
            // Save the new language preference when it changes
            UserDefaults.standard.set([currentLanguage], forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
            // We might need to trigger objectWillChange manually if complex updates are needed,
            // but @Published often handles this for simple property changes.
            // objectWillChange.send() // Uncomment if views don't update reliably
        }
    }

    // Singleton for easy access, though EnvironmentObject is preferred for SwiftUI views
    static let shared = LocalizationManager()
    private init() {} // Private init for singleton pattern

    // Function to get the localized string for the current language
    func localizedString(forKey key: String) -> String {
        // Attempt to find the path for the specified language ".lproj" directory
        guard let path = Bundle.main.path(forResource: currentLanguage, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            // Fallback to the base localization (usually English) if the specific language bundle isn't found
            // Or handle the error appropriately
            print("Warning: Bundle for language \(currentLanguage) not found. Falling back.")
            return Bundle.main.localizedString(forKey: key, value: "**\(key)**", table: nil) // Use a default value or base localization
        }

        // Return the localized string from the specific language bundle
        return bundle.localizedString(forKey: key, value: "**\(key)**", table: nil) // Use a default value if key is missing
    }

    // Function to get localized formatted string
    func localizedString(forKey key: String, arguments: CVarArg...) -> String {
        let format = localizedString(forKey: key)
        return String(format: format, arguments: arguments)
    }
}

// Helper extension for SwiftUI Text views
extension Text {
    init(localized key: String, localizationManager: LocalizationManager) {
        self.init(localizationManager.localizedString(forKey: key))
    }

    init(localized key: String, arguments: [CVarArg], localizationManager: LocalizationManager) {
        self.init(localizationManager.localizedString(forKey: key, arguments: arguments))
    }
}
