//
//  GameView.swift
//  Oso game
//
//  Created by David Pacheco on 4/24/25.
//

import SwiftUI

// Extension to initialize Color from hex string
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

// Define app colors - Updated for a friendlier theme
struct AppColors {
    static let background = Color(hex: "#F9FAFB") // Very light gray
    static let mainText = Color(hex: "#374151") // Dark Gray
    static let secondaryText = Color(hex: "#6B7280") // Medium Gray

    // Player 1 (Blue)
    static let player1BG = Color(hex: "#E0F2FE") // Lighter Blue BG
    static let player1Accent = Color(hex: "#3B82F6") // Brighter Blue

    // Player 2 (Orange/Coral)
    static let player2BG = Color(hex: "#FFF7ED") // Light Orange BG
    static let player2Accent = Color(hex: "#F97316") // Bright Orange

    // Buttons
    static let restartButton = Color(hex: "#2563EB") // Stronger Blue for Restart
    static let restartButtonShadow = Color.blue.opacity(0.4)
    static let letterSelectionBG = Color.white
    static let letterSelectedBG = Color(hex: "#DBEAFE") // Light Blue for Selected 'O'/'S'
    static let letterSelectedBorder = AppColors.player1Accent
    static let letterDeselectedBorder = Color(hex: "#D1D5DB") // Lighter Gray border

    // Grid
    static let gridBorder = Color(hex: "#E5E7EB") // Light Gray grid lines
    static let cellHighlight = Color.yellow.opacity(0.3)
    static let lineGlow = Color.white.opacity(0.7)
}

struct GameView: View {
    @StateObject private var gameModel = GameModel()
    @EnvironmentObject var localizationManager: LocalizationManager
    @State private var selectedLetter: Cell = .o
    @State private var showNewGameAlert = false
    @State private var restartButtonPressed = false
    @State private var showingRules = false
    @State private var showingSettings = false

    // Temporary state for settings modal
    @State private var tempBoardSize: Int = 8
    @State private var tempPlayer1Name: String = "Player 1"
    @State private var tempPlayer2Name: String = "Player 2"

    // Use colors from AppColors
    private let playerAccentColors = [AppColors.player1Accent, AppColors.player2Accent]
    private let playerBGColors = [AppColors.player1BG, AppColors.player2BG]
    private let gridBorderColor = AppColors.gridBorder

    // Columns for LazyVGrid
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 1), count: gameModel.boardSize)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing:20) {
                titleHeader
                playersHeader

                letterSelectionView
                gameBoardView
                Spacer()
            }
            .padding(.top)
            .padding(.top, 20)

            restartButtonView
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 60)

            gameOverOverlay
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showingRules) {
            RulesView()
        }
        .sheet(isPresented: $showingSettings) {
             // Present Settings View
             SettingsView(
                boardSize: $tempBoardSize,
                player1Name: $tempPlayer1Name,
                player2Name: $tempPlayer2Name,
                onSave: {
                    // Apply the temporary settings to the actual game model
                    gameModel.applySettings(
                        newSize: tempBoardSize,
                        p1Name: tempPlayer1Name,
                        p2Name: tempPlayer2Name
                    )
                }
             )
             .environmentObject(localizationManager) // Pass to SettingsView sheet
        }
    }

    // Helper to sync temporary settings state with game model
    private func syncTempSettings() {
        tempBoardSize = gameModel.boardSize
        tempPlayer1Name = gameModel.player1Name
        tempPlayer2Name = gameModel.player2Name
    }

    // Check if the cell is the last placed cell
    private func isLastPlacedCell(row: Int, column: Int) -> Bool {
        guard let lastCell = gameModel.lastPlacedCell else { return false }
        return lastCell.row == row && lastCell.col == column
    }

    // MARK: - Computed View Properties

    @ViewBuilder
    private var titleHeader: some View {
        HStack {
            // Settings Button (Leading)
            Button {
                syncTempSettings() // Load current settings into temp state
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill") // Settings icon
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.horizontal)
            }
            .accessibilityLabel(localizationManager.localizedString(forKey: "game_settings_acc"))

            Spacer()
            Text(localized: "oso_game_title", localizationManager: localizationManager)
                .font(.system(size: 36, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Spacer()

            // Rules Button (Trailing)
            Button {
                showingRules = true
            } label: {
                Image(systemName: "questionmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.horizontal)
            }
            .accessibilityLabel(localizationManager.localizedString(forKey: "show_rules_acc"))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(AppColors.player1Accent)
    }

    @ViewBuilder
    private var playersHeader: some View {
         HStack {
            PlayerScoreView(
                playerNumber: 1,
                playerName: gameModel.player1Name,
                score: gameModel.player1Score,
                isActive: gameModel.currentPlayer == 1,
                bgColor: playerBGColors[0],
                accentColor: playerAccentColors[0]
            )
            Spacer()
            // Use the player's actual name
            let currentPlayerName = gameModel.currentPlayer == 1 ? gameModel.player1Name : gameModel.player2Name
            // Use the manager for the formatted string
            Text(localized: "players_turn_format", arguments: [currentPlayerName], localizationManager: localizationManager)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundColor(playerAccentColors[gameModel.currentPlayer - 1])
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer()
            PlayerScoreView(
                playerNumber: 2,
                playerName: gameModel.player2Name,
                score: gameModel.player2Score,
                isActive: gameModel.currentPlayer == 2,
                bgColor: playerBGColors[1],
                accentColor: playerAccentColors[1]
            )
        }
        .padding()
        .background(playerBGColors[gameModel.currentPlayer - 1])
        .cornerRadius(12)
        .padding(.horizontal)
        .animation(.easeInOut(duration: 0.4), value: gameModel.currentPlayer)
    }

    @ViewBuilder
    private var letterSelectionView: some View {
        let currentAccentColor = playerAccentColors[gameModel.currentPlayer - 1]
        HStack(spacing: 20) {
            Text(localized: "select_letter_prompt", localizationManager: localizationManager)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(AppColors.secondaryText)

            LetterSelectionButton(letter: .o, selectedLetter: $selectedLetter, playerAccentColor: currentAccentColor)
            LetterSelectionButton(letter: .s, selectedLetter: $selectedLetter, playerAccentColor: currentAccentColor)
        }
        .padding(.top, 5)
    }

    @ViewBuilder
    private var gameBoardView: some View {
        LazyVGrid(columns: columns, spacing: 1) {
            ForEach(0..<gameModel.boardSize * gameModel.boardSize, id: \.self) { index in
                let row = index / gameModel.boardSize
                let column = index % gameModel.boardSize
                if row < gameModel.board.count && column < gameModel.board[row].count {
                    CellView(
                        boardCell: gameModel.board[row][column],
                        isHighlighted: isLastPlacedCell(row: row, column: column),
                        playerColors: playerAccentColors,
                        borderColor: gridBorderColor,
                        onTap: {
                            let success = gameModel.placeLetter(row: row, column: column, letter: selectedLetter)
                            if success { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                        }
                    )
                    // Use the manager for the formatted accessibility label
                    .accessibilityLabel(localizationManager.localizedString(forKey: "cell_location_acc_format", arguments: row + 1, column + 1))
                } else {
                    Rectangle().fill(Color.clear)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .background(gridBorderColor)
        .overlay(
            OsoLinesView(
                osoLines: gameModel.osoLines,
                playerColors: playerAccentColors,
                boardSize: gameModel.boardSize
            )
        )
        .padding(.horizontal)
        .animation(.easeInOut(duration: 0.3), value: gameModel.board)
        .animation(.easeInOut(duration: 0.3), value: gameModel.osoLines)
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.05), radius: 5, y: 3)
    }

    @ViewBuilder
    private var restartButtonView: some View {
        Button(action: {
            if gameModel.isGameOver {
                gameModel.resetGame()
            } else {
                showNewGameAlert = true
            }
            withAnimation(.easeInOut(duration: 0.1)) { restartButtonPressed = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.easeInOut(duration: 0.2)) { restartButtonPressed = false }
            }
            // Haptic feedback for button press
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }) {
            Text(localized: gameModel.isGameOver ? "new_game_button" : "restart_game_button", localizationManager: localizationManager)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 40)
                .padding(.vertical, 15)
                .background(AppColors.restartButton)
                .clipShape(Capsule())
                .shadow(color: AppColors.restartButtonShadow, radius: restartButtonPressed ? 3 : 8, y: restartButtonPressed ? 2 : 4)
                .scaleEffect(restartButtonPressed ? 0.96 : 1.0)
                .opacity(restartButtonPressed ? 0.9 : 1.0)
        }
        // Use the manager for accessibility label
        .accessibilityLabel(localizationManager.localizedString(forKey: gameModel.isGameOver ? "new_game_acc" : "restart_game_acc"))
        // Use the manager for alert content
        .alert(localizationManager.localizedString(forKey: "restart_alert_title"), isPresented: $showNewGameAlert) {
            Button(localizationManager.localizedString(forKey: "restart_alert_button"), role: .destructive) { gameModel.resetGame() }
            Button(localizationManager.localizedString(forKey: "cancel"), role: .cancel) { }
        } message: {
            Text(localized: "restart_alert_message", localizationManager: localizationManager)
        }
    }

    @ViewBuilder
    private var gameOverOverlay: some View {
        if gameModel.isGameOver {
            GameOverView(
                winner: gameModel.winner,
                player1Score: gameModel.player1Score,
                player2Score: gameModel.player2Score,
                player1Name: gameModel.player1Name,
                player2Name: gameModel.player2Name,
                playerColors: playerAccentColors,
                onNewGame: { gameModel.resetGame() }
            )
            .transition(.opacity.animation(.easeInOut(duration: 0.5)))
        }
    }
}

// MARK: - Supporting Views

// Player score view
struct PlayerScoreView: View {
    let playerNumber: Int
    let playerName: String
    let score: Int
    let isActive: Bool
    let bgColor: Color
    let accentColor: Color
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(accentColor)
                .frame(width: 12, height: 12)
                .shadow(color: isActive ? accentColor.opacity(0.6) : .clear, radius: 4, y: 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(playerName)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text("\(score)")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(accentColor)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(bgColor)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isActive ? accentColor : Color.clear, lineWidth: 2.5)
        )
        .animation(.easeInOut(duration: 0.3), value: isActive)
    }
}

// Cell view for each grid position
struct CellView: View {
    let boardCell: BoardCell
    let isHighlighted: Bool
    let playerColors: [Color]
    let borderColor: Color
    let onTap: () -> Void
    @State private var isPressed = false

    var body: some View {
        Rectangle()
            .fill(isHighlighted ? AppColors.cellHighlight : AppColors.letterSelectionBG)
            .aspectRatio(1, contentMode: .fit)
            .overlay(
                Text(boardCell.cell.rawValue)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(boardCell.player != nil ? playerColors[boardCell.player! - 1] : Color.clear)
                    .minimumScaleFactor(0.5)
            )
            .overlay(
                Rectangle().stroke(borderColor, lineWidth: 1)
            )
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .shadow(color: Color.black.opacity(isPressed ? 0.15 : 0), radius: isPressed ? 5 : 0, y: isPressed ? 3 : 0)
            .background(AppColors.letterSelectionBG)
            .contentShape(Rectangle())
            .onTapGesture {
                guard boardCell.cell == .empty else { return }
                onTap()
                // Tap animation
                withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) { isPressed = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    withAnimation(.spring()) { isPressed = false }
                }
            }
            .disabled(boardCell.cell != .empty)
            .animation(.easeInOut(duration: 0.2), value: boardCell)
    }
}

// Letter selection button
struct LetterSelectionButton: View {
    let letter: Cell
    @Binding var selectedLetter: Cell
    let playerAccentColor: Color
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        let isSelected = selectedLetter == letter

        Button(action: { selectedLetter = letter }) {
            Text(letter.rawValue)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(playerAccentColor)
                .frame(width: 50, height: 50)
                .background(isSelected ? playerAccentColor.opacity(0.15) : AppColors.letterSelectionBG)
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? playerAccentColor : AppColors.letterDeselectedBorder, lineWidth: 2.5)
                )
                .shadow(color: isSelected ? playerAccentColor.opacity(0.3) : Color.black.opacity(0.08), radius: 5, y: 2)
        }
        // Use the manager for accessibility label
        .accessibilityLabel(localizationManager.localizedString(forKey: letter == .o ? "select_letter_o_acc" : "select_letter_s_acc"))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}

// View to draw lines through completed OSO words
struct OsoLinesView: View {
    let osoLines: [OsoLineInfo]
    let playerColors: [Color]
    let boardSize: Int

    var body: some View {
        GeometryReader { geometry in
            ForEach(0..<osoLines.count, id: \.self) { index in
                let lineInfo = osoLines[index]
                let start = lineInfo.start
                let end = lineInfo.end
                let player = lineInfo.player
                let color = playerColors[player - 1]

                // Calculations remain the same
                let cellWidth = geometry.size.width / CGFloat(boardSize)
                let cellHeight = geometry.size.height / CGFloat(boardSize)
                let startX = (CGFloat(start.col) + 0.5) * cellWidth
                let startY = (CGFloat(start.row) + 0.5) * cellHeight
                let endX = (CGFloat(end.col) + 0.5) * cellWidth
                let endY = (CGFloat(end.row) + 0.5) * cellHeight

                Path { path in
                    path.move(to: CGPoint(x: startX, y: startY))
                    path.addLine(to: CGPoint(x: endX, y: endY))
                }
                .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .shadow(color: AppColors.lineGlow, radius: 8)
                .shadow(color: color.opacity(0.5), radius: 5)
            }
        }
        .allowsHitTesting(false)
    }
}

// Game over overlay
struct GameOverView: View {
    let winner: Int
    let player1Score: Int
    let player2Score: Int
    let player1Name: String
    let player2Name: String
    let playerColors: [Color]
    let onNewGame: () -> Void
    @State private var playAgainPressed = false
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        ZStack {
            AppColors.background.opacity(0.8).ignoresSafeArea()
                .background(.ultraThinMaterial)

            VStack(spacing: 25) {
                Text(localized: "game_over_title", localizationManager: localizationManager)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.mainText)

                if winner == 0 {
                    Text(localized: "tie_message", localizationManager: localizationManager)
                        .font(.system(size: 24, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.secondaryText)
                } else {
                    let winnerName = winner == 1 ? player1Name : player2Name
                    Text(localized: "winner_message_format", arguments: [winnerName], localizationManager: localizationManager)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(playerColors[winner - 1])
                }

                VStack(spacing: 15) {
                    Text(localized: "final_score_title", localizationManager: localizationManager)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColors.secondaryText)
                        .padding(.bottom, 5)

                    HStack(spacing: 60) {
                        VStack {
                            Text(player1Name)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(playerColors[0])
                            Text("\(player1Score)")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundColor(playerColors[0])
                        }
                        VStack {
                            Text(player2Name)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(playerColors[1])
                            Text("\(player2Score)")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundColor(playerColors[1])
                        }
                    }
                }
                .padding(20)
                .background(Color.white.opacity(0.7))
                .cornerRadius(15)
                .shadow(color: Color.black.opacity(0.05), radius: 8, y: 4)

                Button(action: {
                    onNewGame()
                    withAnimation(.easeInOut(duration: 0.1)) { playAgainPressed = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        withAnimation(.easeInOut(duration: 0.2)) { playAgainPressed = false }
                    }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }) {
                    Text(localized: "play_again_button", localizationManager: localizationManager)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 15)
                        .background(AppColors.restartButton)
                        .clipShape(Capsule())
                        .shadow(color: AppColors.restartButtonShadow, radius: playAgainPressed ? 3 : 8, y: playAgainPressed ? 2 : 4)
                        .scaleEffect(playAgainPressed ? 0.96 : 1.0)
                        .opacity(playAgainPressed ? 0.9 : 1.0)
                }
                .padding(.top, 15)
            }
            .padding(40)
        }
        .ignoresSafeArea()
    }
}

// --- Create a new View for the rules ---
struct RulesView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    Text(localized: "rules_heading_how_to_play", localizationManager: localizationManager)
                        .font(.system(.title, design: .rounded)).bold()
                        .padding(.bottom)

                    Text(localized: "rules_heading_objective", localizationManager: localizationManager)
                        .font(.system(.headline, design: .rounded))
                    Text(localized: "rules_objective_text", localizationManager: localizationManager)

                    Text(localized: "rules_heading_gameplay", localizationManager: localizationManager)
                        .font(.system(.headline, design: .rounded))
                    Text(localized: "rules_gameplay_1", localizationManager: localizationManager)
                    Text(localized: "rules_gameplay_2", localizationManager: localizationManager)

                    Text(localized: "rules_heading_scoring", localizationManager: localizationManager)
                        .font(.system(.headline, design: .rounded))
                    Text(localized: "rules_scoring_1", localizationManager: localizationManager)
                    Text(localized: "rules_scoring_2", localizationManager: localizationManager)
                    Text(localized: "rules_scoring_3", localizationManager: localizationManager)

                    Text(localized: "rules_heading_game_end", localizationManager: localizationManager)
                        .font(.system(.headline, design: .rounded))
                    Text(localized: "rules_game_end_text", localizationManager: localizationManager)

                }
                .padding()
            }
            .navigationTitle(Text(localized: "rules_title", localizationManager: localizationManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { dismiss() }) {
                        Text(localized: "done", localizationManager: localizationManager)
                    }
                }
            }
        }
    }
}

#Preview {
    GameView()
        .environmentObject(LocalizationManager.shared) // Provide for preview
}
