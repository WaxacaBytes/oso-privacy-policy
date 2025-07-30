import SwiftUI

#Preview {
    // Provide dummy data for the preview
    @State var dummySize = 5
    // Create a dummy model for preview state
    let dummyGameModel = GameModel()
    dummyGameModel.numberOfPlayers = 3 // Example for preview
    dummyGameModel.playerNames = ["Alice", "Bob", "Charlie", "Player 4"]

    // Create a dummy manager for the preview
    let dummyLocalizationManager = LocalizationManager.shared

    return SettingsView(
        // Pass dummy bindings derived from the dummy model
        boardSize: Binding(get: { dummyGameModel.boardSize }, set: { _ in }),
        gameModel: dummyGameModel, // Pass the model itself
        onSave: { print("Preview Save Tapped") }
    )
    .environmentObject(dummyLocalizationManager) // Provide for preview
}

// --- Settings View ---
struct SettingsView: View {
    // Use the actual game model to initialize state
    @ObservedObject var gameModel: GameModel

    // Temporary state for editing within the modal
    @State private var tempBoardSize: Int
    @State private var tempNumberOfPlayers: Int
    // Ensure tempPlayerNames always has capacity for max players (e.g., 4)
    @State private var tempPlayerNames: [String]
    @FocusState private var focusedField: Int?

    // Language manager from environment
    @EnvironmentObject var localizationManager: LocalizationManager
    var onSave: () -> Void // Callback to apply settings
    @Environment(\.dismiss) var dismiss

    // Define allowed ranges
    let boardSizeRange = 4...12
    let numberOfPlayersRange = 2...4

    // Initialize temporary state from the gameModel
    init(boardSize: Binding<Int>, gameModel: GameModel, onSave: @escaping () -> Void) {
        // Note: boardSize binding isn't used directly anymore, but kept for signature compatibility if needed elsewhere.
        // We primarily interact with gameModel now.
        self.gameModel = gameModel
        self._tempBoardSize = State(initialValue: gameModel.boardSize)
        self._tempNumberOfPlayers = State(initialValue: gameModel.numberOfPlayers)
        // Ensure tempPlayerNames has enough elements for TextFields binding
        var initialNames = gameModel.playerNames
        while initialNames.count < 4 {
             initialNames.append("Player \(initialNames.count + 1)") // Add placeholders if needed
        }
        self._tempPlayerNames = State(initialValue: initialNames)
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            Form {
                Section(localizationManager.localizedString(forKey: "settings_section_language")) {
                    Picker(localizationManager.localizedString(forKey: "settings_picker_language"), selection: $localizationManager.currentLanguage) {
                        Text(localized: "spanish", localizationManager: localizationManager).tag("es")
                        Text(localized: "english", localizationManager: localizationManager).tag("en")
                    }
                    .pickerStyle(.segmented)
                }

                Section(localizationManager.localizedString(forKey: "settings_section_board_size")) {
                    Stepper(localizationManager.localizedString(forKey: "settings_stepper_size_format", arguments: tempBoardSize, tempBoardSize), value: $tempBoardSize, in: boardSizeRange)
                }

                Section(localizationManager.localizedString(forKey: "settings_section_number_of_players")) {
                    Stepper(localizationManager.localizedString(forKey: "settings_stepper_players_format", arguments: tempNumberOfPlayers), value: $tempNumberOfPlayers, in: numberOfPlayersRange)
                }

                Section(localizationManager.localizedString(forKey: "settings_section_player_names")) {
                    // Dynamically show TextFields based on tempNumberOfPlayers
                    ForEach(0..<tempNumberOfPlayers, id: \.self) { index in
                        HStack {
                            // Use index to access the correct element in tempPlayerNames
                            TextField("Player \(index + 1) Name", text: $tempPlayerNames[index])
                                .textContentType(.nickname)
                                .focused($focusedField, equals: index)
                                .onTapGesture {
                                    // Ensure focus is set when tapping the text field
                                    focusedField = index
                                }

                            // Clear button (x) to reset the player name
                            if !tempPlayerNames[index].isEmpty {
                                Button(action: {
                                    // Clear the field
                                    tempPlayerNames[index] = ""
                                    // Set focus to this field to show keyboard
                                    focusedField = index
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                        .font(.system(size: 16))
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                }
            }
            .navigationTitle(Text(localized: "settings_title", localizationManager: localizationManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Text(localized: "cancel", localizationManager: localizationManager)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        // Apply settings using the temporary state
                        gameModel.applySettings(
                            newNumPlayers: tempNumberOfPlayers,
                            newSize: tempBoardSize,
                            potentialNames: tempPlayerNames // Pass the full array
                        )
                        // Language is handled by LocalizationManager binding
                        onSave() // Keep original onSave callback if it does other things
                        dismiss()
                    }) {
                         Text(localized: "save", localizationManager: localizationManager)
                    }
                    .bold()
                }
            }
            .onTapGesture {
                // Hide keyboard when tapping outside text fields
                focusedField = nil
            }
            .background(
                // Add a background that responds to taps to dismiss keyboard
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        focusedField = nil
                    }
            )
            // No .onAppear needed here as init handles state setup
        }
    }
}
