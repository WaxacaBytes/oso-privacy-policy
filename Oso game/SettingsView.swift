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

                // Eliminar la sección de número de jugadores
                // Section(localizationManager.localizedString(forKey: "Number of Players")) { // Add localization key if needed
                //     Stepper("\(tempNumberOfPlayers) Players", value: $tempNumberOfPlayers, in: numberOfPlayersRange)
                // }

                Section(localizationManager.localizedString(forKey: "settings_section_board_size")) {
                    Stepper(localizationManager.localizedString(forKey: "settings_stepper_size_format", arguments: tempBoardSize, tempBoardSize), value: $tempBoardSize, in: boardSizeRange)
                }

                Section(localizationManager.localizedString(forKey: "settings_section_player_names")) {
                    // Mostrar los nombres de los jugadores con botón de eliminar
                    ForEach(0..<tempNumberOfPlayers, id: \.self) { index in
                        HStack {
                            TextField("Player \(index + 1) Name", text: $tempPlayerNames[index])
                                .textContentType(.nickname)
                            // Botón eliminar, solo si hay más de 2 jugadores
                            if tempNumberOfPlayers > 2 {
                                Button(action: {
                                    tempPlayerNames.remove(at: index)
                                    tempNumberOfPlayers -= 1
                                }) {
                                    Image(systemName: "minus")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    // Botón agregar, solo si hay menos de 4 jugadores
                    if tempNumberOfPlayers < 4 {
                        Button(action: {
                            let nextNumber = tempNumberOfPlayers + 1
                            let language = localizationManager.currentLanguage
                            let suggestedName = language == "es" ? "Jugador \(nextNumber)" : "Player \(nextNumber)"
                            tempPlayerNames.insert(suggestedName, at: tempPlayerNames.count)
                            tempNumberOfPlayers += 1
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text(localizationManager.currentLanguage == "es" ? "Agregar jugador" : "Add player")
                            }
                        }
                        .buttonStyle(BorderlessButtonStyle())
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
            // No .onAppear needed here as init handles state setup
        }
    }
}
