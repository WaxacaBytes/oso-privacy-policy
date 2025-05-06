import SwiftUI

#Preview {
    // Provide dummy data for the preview
    @State var dummySize = 8
    @State var dummyP1Name = "Player 1"
    @State var dummyP2Name = "Player 2"

    return SettingsView(
        boardSize: $dummySize,
        player1Name: $dummyP1Name,
        player2Name: $dummyP2Name,
        onSave: { print("Preview Save Tapped") }
    )
}

// --- NEW Settings View ---
struct SettingsView: View {
    @Binding var boardSize: Int
    @Binding var player1Name: String
    @Binding var player2Name: String

    var onSave: () -> Void // Callback to apply settings
    @Environment(\.dismiss) var dismiss

    // Define allowed board size range
    let boardSizeRange = 4...12

    var body: some View {
        NavigationView {
            Form {
                Section("Board Size") {
                    Stepper("\(boardSize) x \(boardSize)", value: $boardSize, in: boardSizeRange)
                }

                Section("Player Names") {
                    TextField("Player 1 Name", text: $player1Name)
                        .textContentType(.nickname) // Helps with autofill
                    TextField("Player 2 Name", text: $player2Name)
                        .textContentType(.nickname)
                }
            }
            .navigationTitle("Game Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel", role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        onSave() // Apply settings via callback
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
