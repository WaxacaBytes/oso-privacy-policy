import SwiftUI

#Preview {
    // Provide dummy data for the preview
    @State var dummySize = 8
    @State var dummyP1Name = "Player 1"
    @State var dummyP2Name = "Player 2"
    // Create a dummy manager for the preview
    let dummyLocalizationManager = LocalizationManager.shared

    return SettingsView(
        boardSize: $dummySize,
        player1Name: $dummyP1Name,
        player2Name: $dummyP2Name,
        onSave: { print("Preview Save Tapped") }
    )
    .environmentObject(dummyLocalizationManager) // Provide for preview
}

// --- NEW Settings View ---
struct SettingsView: View {
    @Binding var boardSize: Int
    @Binding var player1Name: String
    @Binding var player2Name: String

    // Access the manager from the environment
    @EnvironmentObject var localizationManager: LocalizationManager

    // State for language selection - REMOVED (now uses manager)
    // @State private var selectedLanguageCode: String = ...

    var onSave: () -> Void // Callback to apply settings
    @Environment(\.dismiss) var dismiss

    // Define allowed board size range
    let boardSizeRange = 4...12

    var body: some View {
        NavigationView {
            Form {
                // Use localizedString directly for Section/Picker titles
                Section(localizationManager.localizedString(forKey: "settings_section_language")) {
                    Picker(localizationManager.localizedString(forKey: "settings_picker_language"), selection: $localizationManager.currentLanguage) {
                        // Text views inside Picker content are fine
                        Text(localized: "spanish", localizationManager: localizationManager).tag("es")
                        Text(localized: "english", localizationManager: localizationManager).tag("en")
                    }
                    .pickerStyle(.segmented)
                }

                Section(localizationManager.localizedString(forKey: "settings_section_board_size")) {
                    Stepper(localizationManager.localizedString(forKey: "settings_stepper_size_format", arguments: boardSize, boardSize), value: $boardSize, in: boardSizeRange)
                }

                Section(localizationManager.localizedString(forKey: "settings_section_player_names")) {
                    TextField(localizationManager.localizedString(forKey: "settings_textfield_player_1"), text: $player1Name)
                        .textContentType(.nickname)
                    TextField(localizationManager.localizedString(forKey: "settings_textfield_player_2"), text: $player2Name)
                        .textContentType(.nickname)
                }
            }
            // navigationTitle can take a Text view directly
            .navigationTitle(Text(localized: "settings_title", localizationManager: localizationManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        // Text inside Button is fine
                        Text(localized: "cancel", localizationManager: localizationManager)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        onSave()
                        dismiss()
                    }) {
                        // Text inside Button is fine
                         Text(localized: "save", localizationManager: localizationManager)
                    }
                    .bold()
                }
            }
        }
    }
}
