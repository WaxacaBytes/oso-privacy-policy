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

    // Player 3 (Green)
    static let player3BG = Color(hex: "#ECFDF5") // Light Green BG
    static let player3Accent = Color(hex: "#10B981") // Medium Green

    // Player 4 (Purple)
    static let player4BG = Color(hex: "#F5F3FF") // Light Purple BG
    static let player4Accent = Color(hex: "#8B5CF6") // Medium Purple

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
    @State private var showingRules = false
    @State private var showingSettings = false
    @State private var orientation = UIDevice.current.orientation

    // Define full color arrays
    private let playerAccentColors = [AppColors.player1Accent, AppColors.player2Accent, AppColors.player3Accent, AppColors.player4Accent]
    private let playerBGColors = [AppColors.player1BG, AppColors.player2BG, AppColors.player3BG, AppColors.player4BG]
    private let gridBorderColor = AppColors.gridBorder

    // --- NUEVO: Cálculo del ancho máximo para los nombres de jugadores ---
    private var maxPlayerNameWidth: CGFloat {
        let maxName = gameModel.playerNames.prefix(gameModel.numberOfPlayers).max(by: { $1.count > $0.count }) ?? ""
        // Usar la misma fuente que PlayerScoreView
        let font = UIFont.systemFont(ofSize: 15, weight: .medium)
        let attributes = [NSAttributedString.Key.font: font]
        let size = (maxName as NSString).size(withAttributes: attributes)
        // Padding visual extra (horizontal): 8 + 8 = 16
        // Máximo permitido: 90 (ajustable según diseño y pantalla)
        return min(size.width + 16, 90)
    }

    // Columns for LazyVGrid
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 1), count: gameModel.boardSize)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            // iPad specific layout
            if UIDevice.current.userInterfaceIdiom == .pad {
                if orientation.isLandscape {
                    iPadLandscapeLayout
                } else {
                    iPadPortraitLayout
                }
            } else {
                // iPhone layout (existing)
                iPhoneLayout
            }

            gameOverOverlay
        }
        .ignoresSafeArea()
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            orientation = UIDevice.current.orientation
        }
        .sheet(isPresented: $showingRules) {
            RulesView()
                .environmentObject(localizationManager)
                .environmentObject(gameModel) // Pass model if RulesView needs it
        }
        .sheet(isPresented: $showingSettings) {
             SettingsView(
                // Pass necessary bindings/objects - simplified now
                boardSize: $gameModel.boardSize, // Keep for init compatibility
                gameModel: gameModel,
                onSave: {
                    // onSave in SettingsView now calls gameModel.applySettings
                    print("Settings Saved Callback")
                }
             )
             .environmentObject(localizationManager)
        }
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
                // SettingsView init now loads state from gameModel
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.horizontal)
            }
            .accessibilityLabel(localizationManager.localizedString(forKey: "game_settings_acc"))

            Spacer()
            // Add the title back
            Text(localized: "oso_game_title", localizationManager: localizationManager)
                .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 24 : 36, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Spacer() // Keep spacers to flank the Rules button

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
        .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 20 : 45) // Further reduced top padding for iPad
        .padding(.bottom, UIDevice.current.userInterfaceIdiom == .pad ? 1 : 5) // Further reduced bottom padding for iPad
        .background(playerAccentColors[gameModel.currentPlayer - 1]) // Use current player color
        .animation(.easeInOut, value: gameModel.currentPlayer)
    }

    @ViewBuilder
    private var playersHeader: some View {
        HStack {
            // Always show Player 1
            PlayerScoreView(
                playerNumber: 1,
                playerName: gameModel.playerNames[0],
                score: gameModel.playerScores[0],
                isActive: gameModel.currentPlayer == 1,
                bgColor: playerBGColors[0],
                accentColor: playerAccentColors[0],
                nameFieldWidth: maxPlayerNameWidth,
                isCompact: false
            )
            Spacer()
            // Always show Player 2
            PlayerScoreView(
                playerNumber: 2,
                playerName: gameModel.playerNames[1],
                score: gameModel.playerScores.count > 1 ? gameModel.playerScores[1] : 0,
                isActive: gameModel.currentPlayer == 2,
                bgColor: playerBGColors[1],
                accentColor: playerAccentColors[1],
                nameFieldWidth: maxPlayerNameWidth,
                isCompact: false
            )
        }
        .padding(.horizontal)
        // Background removed, title bar shows current player color
    }

    @ViewBuilder
    private var letterSelectionView: some View {
        let currentAccentColor = playerAccentColors[gameModel.currentPlayer - 1]
        VStack(spacing: 8) {
            Text(localized: "select_letter_prompt", localizationManager: localizationManager)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(AppColors.secondaryText)
                .multilineTextAlignment(.center)
            HStack(spacing: 20) {
                LetterSelectionButton(letter: .o, selectedLetter: $selectedLetter, playerAccentColor: currentAccentColor)
                LetterSelectionButton(letter: .s, selectedLetter: $selectedLetter, playerAccentColor: currentAccentColor)
            }
        }
        .padding(.vertical, 5)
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
                    .accessibilityLabel(localizationManager.localizedString(forKey: "cell_location_acc_format", arguments: row + 1, column + 1))
                } else {
                    Rectangle().fill(Color.clear)
                }
            }
        }
        .background(gridBorderColor)
        .overlay(
            OsoLinesView(
                osoLines: gameModel.osoLines,
                playerColors: playerAccentColors,
                boardSize: gameModel.boardSize
            )
        )
        .animation(.easeInOut(duration: 0.3), value: gameModel.board)
        .animation(.easeInOut(duration: 0.3), value: gameModel.osoLines)
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.05), radius: 5, y: 3)
    }

    @ViewBuilder
    private var extraPlayersFooter: some View {
        HStack {
            // Player 3 Area
            if gameModel.numberOfPlayers > 2 {
                PlayerScoreView(
                    playerNumber: 3,
                    playerName: gameModel.playerNames[2],
                    score: gameModel.playerScores.count > 2 ? gameModel.playerScores[2] : 0,
                    isActive: gameModel.currentPlayer == 3,
                    bgColor: playerBGColors[2],
                    accentColor: playerAccentColors[2],
                    nameFieldWidth: maxPlayerNameWidth,
                    isCompact: false
                )
                .opacity(1.0)
            } else {
                 // Invisible placeholder to maintain layout balance
                 PlayerScoreView.placeholder(nameFieldWidth: maxPlayerNameWidth, isCompact: false)
                 .opacity(0)
            }

            Spacer() // Pushes P3 left and P4 right

            // Restart Button in the Center
            restartButtonView

            Spacer() // Pushes P3 left and P4 right

            // Player 4 Area
            if gameModel.numberOfPlayers > 3 {
                PlayerScoreView(
                    playerNumber: 4,
                    playerName: gameModel.playerNames[3],
                    score: gameModel.playerScores.count > 3 ? gameModel.playerScores[3] : 0,
                    isActive: gameModel.currentPlayer == 4,
                    bgColor: playerBGColors[3],
                    accentColor: playerAccentColors[3],
                    nameFieldWidth: maxPlayerNameWidth,
                    isCompact: false
                )
                 .opacity(1.0)
            } else {
                 // Invisible placeholder
                 PlayerScoreView.placeholder(nameFieldWidth: maxPlayerNameWidth, isCompact: false)
                 .opacity(0)
            }
        }
        .padding(.horizontal)
        .animation(.easeInOut, value: gameModel.numberOfPlayers)
    }

    // Restart Button (Icon Only)
    @ViewBuilder
    private var restartButtonView: some View {
        Button(action: {
             if gameModel.isGameOver {
                 gameModel.resetGame()
             } else {
                 showNewGameAlert = true
             }
             UIImpactFeedbackGenerator(style: .medium).impactOccurred()
         }) {
             Image(systemName: "arrow.clockwise")
                 .font(.system(size: 35, weight: .medium))
                 .foregroundColor(AppColors.restartButton)
         }
         .accessibilityLabel(localizationManager.localizedString(forKey: gameModel.isGameOver ? "new_game_acc" : "restart_game_acc"))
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
                winners: gameModel.winners,
                // Pass the full arrays
                playerScores: gameModel.playerScores,
                playerNames: gameModel.playerNames,
                playerColors: playerAccentColors,
                onNewGame: { gameModel.resetGame() }
            )
            .environmentObject(localizationManager) // Pass manager down
            .transition(.opacity.animation(.easeInOut(duration: 0.5)))
        }
    }

    // MARK: - iPad Specific Layout
    @ViewBuilder
    private var iPadLayout: some View {
        VStack(spacing: 15) {
            // Top row: Player 1, Letter Selection, Player 2
            HStack(spacing: 20) {
                // Player 1
                PlayerScoreView(
                    playerNumber: 1,
                    playerName: gameModel.playerNames[0],
                    score: gameModel.playerScores[0],
                    isActive: gameModel.currentPlayer == 1,
                    bgColor: playerBGColors[0],
                    accentColor: playerAccentColors[0],
                    nameFieldWidth: maxPlayerNameWidth,
                    isCompact: false
                )

                Spacer()

                // Letter Selection in the center
                iPadLetterSelectionView(selectedLetter: $selectedLetter, currentPlayer: gameModel.currentPlayer, playerAccentColors: playerAccentColors, showBackground: true, isCompact: false)

                Spacer()

                // Player 2
                PlayerScoreView(
                    playerNumber: 2,
                    playerName: gameModel.playerNames[1],
                    score: gameModel.playerScores.count > 1 ? gameModel.playerScores[1] : 0,
                    isActive: gameModel.currentPlayer == 2,
                    bgColor: playerBGColors[1],
                    accentColor: playerAccentColors[1],
                    nameFieldWidth: maxPlayerNameWidth,
                    isCompact: false
                )
            }
            .padding(.horizontal)

            // Game Board
            gameBoardView

            // Bottom row: Player 3, Restart Button, Player 4
            HStack(spacing: 20) {
                // Player 3
                if gameModel.numberOfPlayers > 2 {
                    PlayerScoreView(
                        playerNumber: 3,
                        playerName: gameModel.playerNames[2],
                        score: gameModel.playerScores.count > 2 ? gameModel.playerScores[2] : 0,
                        isActive: gameModel.currentPlayer == 3,
                        bgColor: playerBGColors[2],
                        accentColor: playerAccentColors[2],
                        nameFieldWidth: maxPlayerNameWidth,
                        isCompact: false
                    )
                    .opacity(1.0)
                } else {
                    PlayerScoreView.placeholder(nameFieldWidth: maxPlayerNameWidth, isCompact: false)
                        .opacity(0)
                }

                Spacer()

                // Restart Button
                restartButtonView

                Spacer()

                // Player 4
                if gameModel.numberOfPlayers > 3 {
                    PlayerScoreView(
                        playerNumber: 4,
                        playerName: gameModel.playerNames[3],
                        score: gameModel.playerScores.count > 3 ? gameModel.playerScores[3] : 0,
                        isActive: gameModel.currentPlayer == 4,
                        bgColor: playerBGColors[3],
                        accentColor: playerAccentColors[3],
                        nameFieldWidth: maxPlayerNameWidth,
                        isCompact: false
                    )
                    .opacity(1.0)
                } else {
                    PlayerScoreView.placeholder(nameFieldWidth: maxPlayerNameWidth, isCompact: false)
                        .opacity(0)
                }
            }
            .padding(.horizontal)
            .animation(.easeInOut, value: gameModel.numberOfPlayers)
        }
    }

    // MARK: - iPhone Layout (existing)
    @ViewBuilder
    private var iPhoneLayout: some View {
        VStack(spacing: 10) {
            titleHeader
                .padding(.bottom, 5)
            playersHeader // Only Players 1 & 2

            letterSelectionView
                .padding(.vertical, 10)

            gameBoardView

            // Footer for P3/Restart/P4
            extraPlayersFooter
                .padding(.vertical, 10) // Give it some vertical padding

            Spacer() // Pushes content up
        }
        .padding(.top) // Keep top padding for status bar area
    }

                // MARK: - iPad Portrait Layout (existing iPad layout)
    @ViewBuilder
    private var iPadPortraitLayout: some View {
        VStack(spacing: 0) {
            titleHeader
                .padding(.bottom, 2)

            // Top section: Players 1 & 2 centered between title and board
            VStack(spacing: 8) {
                // Top row: Player 1, Letter Selection, Player 2
                HStack(spacing: 15) {
                    // Player 1
                    PlayerScoreView(
                        playerNumber: 1,
                        playerName: gameModel.playerNames[0],
                        score: gameModel.playerScores[0],
                        isActive: gameModel.currentPlayer == 1,
                        bgColor: playerBGColors[0],
                        accentColor: playerAccentColors[0],
                        nameFieldWidth: maxPlayerNameWidth,
                        isCompact: false // Use larger size for iPad portrait
                    )

                    Spacer()

                    // Letter Selection in the center
                    iPadLetterSelectionView(
                        selectedLetter: $selectedLetter,
                        currentPlayer: gameModel.currentPlayer,
                        playerAccentColors: playerAccentColors,
                        showBackground: false,
                        isCompact: false // Use larger size for iPad portrait
                    )

                    Spacer()

                    // Player 2
                    PlayerScoreView(
                        playerNumber: 2,
                        playerName: gameModel.playerNames[1],
                        score: gameModel.playerScores.count > 1 ? gameModel.playerScores[1] : 0,
                        isActive: gameModel.currentPlayer == 2,
                        bgColor: playerBGColors[1],
                        accentColor: playerAccentColors[1],
                        nameFieldWidth: maxPlayerNameWidth,
                        isCompact: false // Use larger size for iPad portrait
                    )
                }
                .padding(.horizontal)
            }
            .frame(height: 120) // Fixed height for top section

            // Game Board - use flexible spacing
            Spacer(minLength: 20)

            gameBoardView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 8)

            Spacer(minLength: 20)

            // Bottom section: Players 3 & 4 centered between board and bottom
            VStack(spacing: 8) {
                // Bottom row: Player 3, Restart Button, Player 4
                HStack(spacing: 15) {
                    // Player 3
                    if gameModel.numberOfPlayers > 2 {
                        PlayerScoreView(
                            playerNumber: 3,
                            playerName: gameModel.playerNames[2],
                            score: gameModel.playerScores.count > 2 ? gameModel.playerScores[2] : 0,
                            isActive: gameModel.currentPlayer == 3,
                            bgColor: playerBGColors[2],
                            accentColor: playerAccentColors[2],
                            nameFieldWidth: maxPlayerNameWidth,
                            isCompact: false // Use larger size for iPad portrait
                        )
                        .opacity(1.0)
                    } else {
                        PlayerScoreView.placeholder(nameFieldWidth: maxPlayerNameWidth, isCompact: false)
                            .opacity(0)
                    }

                    Spacer()

                    // Restart Button
                    restartButtonView

                    Spacer()

                    // Player 4
                    if gameModel.numberOfPlayers > 3 {
                        PlayerScoreView(
                            playerNumber: 4,
                            playerName: gameModel.playerNames[3],
                            score: gameModel.playerScores.count > 3 ? gameModel.playerScores[3] : 0,
                            isActive: gameModel.currentPlayer == 4,
                            bgColor: playerBGColors[3],
                            accentColor: playerAccentColors[3],
                            nameFieldWidth: maxPlayerNameWidth,
                            isCompact: false // Use larger size for iPad portrait
                        )
                        .opacity(1.0)
                    } else {
                        PlayerScoreView.placeholder(nameFieldWidth: maxPlayerNameWidth, isCompact: false)
                            .opacity(0)
                    }
                }
                .padding(.horizontal)
                .animation(.easeInOut, value: gameModel.numberOfPlayers)
            }
            .frame(height: 120) // Fixed height for bottom section
        }
        .padding(.top) // Keep top padding for status bar area
        .padding(.bottom, 20) // Add bottom padding to give space from device edge
    }

    // MARK: - iPad Landscape Layout (new)
    @ViewBuilder
    private var iPadLandscapeLayout: some View {
        HStack(spacing: 0) {
            // Side Panel (25% width)
            VStack(spacing: 20) {
                // Header with title and current player color
                iPadLandscapeHeader

                // Letter Selection
                iPadLandscapeLetterSelection

                // Players List
                iPadLandscapePlayersList

                Spacer()

                // Restart Button
                iPadLandscapeRestartButton

                Spacer()
            }
            .frame(width: UIScreen.main.bounds.width * 0.25)
            .background(Color.white.opacity(0.95))
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.1), radius: 10, y: 5)

            // Game Board (75% width)
            VStack {
                Spacer()
                gameBoardView
                    .frame(maxWidth: UIScreen.main.bounds.width * 0.65, maxHeight: UIScreen.main.bounds.height * 0.8)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
        .padding(10) // Margin of 10 around entire view
    }

    // MARK: - iPad Landscape Components
    @ViewBuilder
    private var iPadLandscapeHeader: some View {
        VStack(spacing: 8) {
            Text(localized: "oso_game_title", localizationManager: localizationManager)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundColor(.white)

            HStack {
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))
                }
                .accessibilityLabel(localizationManager.localizedString(forKey: "game_settings_acc"))

                Spacer()

                Button {
                    showingRules = true
                } label: {
                    Image(systemName: "questionmark.circle.fill")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))
                }
                .accessibilityLabel(localizationManager.localizedString(forKey: "show_rules_acc"))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(playerAccentColors[gameModel.currentPlayer - 1])
        .cornerRadius(12)
        .animation(.easeInOut, value: gameModel.currentPlayer)
    }

        @ViewBuilder
    private var iPadLandscapeLetterSelection: some View {
        iPadLetterSelectionView(selectedLetter: $selectedLetter, currentPlayer: gameModel.currentPlayer, playerAccentColors: playerAccentColors, showBackground: false, isCompact: false)
            .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var iPadLandscapePlayersList: some View {
        VStack(spacing: 8) {
            ForEach(0..<gameModel.numberOfPlayers, id: \.self) { index in
                iPadLandscapePlayerRow(
                    playerNumber: index + 1,
                    playerName: gameModel.playerNames[index],
                    score: gameModel.playerScores[index],
                    isActive: gameModel.currentPlayer == index + 1,
                    bgColor: playerBGColors[index],
                    accentColor: playerAccentColors[index]
                )
            }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var iPadLandscapeRestartButton: some View {
        Button(action: {
             if gameModel.isGameOver {
                 gameModel.resetGame()
             } else {
                 showNewGameAlert = true
             }
             UIImpactFeedbackGenerator(style: .medium).impactOccurred()
         }) {
             Image(systemName: "arrow.clockwise")
                 .font(.system(size: 35, weight: .medium))
                 .foregroundColor(AppColors.restartButton)
         }
         .padding(.horizontal, 16)
         .alert(localizationManager.localizedString(forKey: "restart_alert_title"), isPresented: $showNewGameAlert) {
             Button(localizationManager.localizedString(forKey: "restart_alert_button"), role: .destructive) { gameModel.resetGame() }
             Button(localizationManager.localizedString(forKey: "cancel"), role: .cancel) { }
         } message: {
             Text(localized: "restart_alert_message", localizationManager: localizationManager)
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
    let nameFieldWidth: CGFloat // Added this parameter
    let isCompact: Bool // Added compact mode parameter
    @EnvironmentObject var localizationManager: LocalizationManager

    // Static placeholder view with same dimensions
    static func placeholder(nameFieldWidth: CGFloat = 90, isCompact: Bool = false) -> some View {
        HStack(spacing: isCompact ? 6 : 8) {
             Circle().fill(Color.clear).frame(width: isCompact ? 10 : 12, height: isCompact ? 10 : 12)
             VStack(alignment: .leading, spacing: isCompact ? 1 : 2) {
                 Text(" ").font(.system(size: isCompact ? 12 : 15)).lineLimit(1)
                     .frame(maxWidth: nameFieldWidth)
                 Text(" ").font(.system(size: isCompact ? 18 : 24)).lineLimit(1)
             }
         }
        .padding(.horizontal, isCompact ? 10 : 16)
        .padding(.vertical, isCompact ? 6 : 10)
        .frame(height: isCompact ? 45 : 65)
        .background(Color.clear)
        .cornerRadius(12)
    }

    var body: some View {
        HStack(spacing: isCompact ? 6 : 8) {
            Circle()
                .fill(accentColor)
                .frame(width: isCompact ? 10 : 12, height: isCompact ? 10 : 12)
                .shadow(color: isActive ? accentColor.opacity(0.6) : .clear, radius: 4, y: 1)

            VStack(alignment: .leading, spacing: isCompact ? 1 : 2) {
                Text(playerName)
                    .font(.system(size: isCompact ? 12 : 15, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: nameFieldWidth) // Apply the width

                Text("\(score)")
                    .font(.system(size: isCompact ? 18 : 24, weight: .bold, design: .rounded))
                    .foregroundColor(accentColor)
            }
        }
        .padding(.horizontal, isCompact ? 10 : 16)
        .padding(.vertical, isCompact ? 6 : 10)
        .frame(height: isCompact ? 45 : 65)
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
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        Rectangle()
            .fill(isHighlighted ? AppColors.cellHighlight : AppColors.letterSelectionBG)
            .aspectRatio(1, contentMode: .fit)
            .overlay(
                Text(boardCell.cell.rawValue)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(boardCell.player != nil && boardCell.player! > 0 && boardCell.player! <= playerColors.count ? playerColors[boardCell.player! - 1] : Color.clear)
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
                let color = (player > 0 && player <= playerColors.count) ? playerColors[player - 1] : Color.gray // Fallback color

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
    let winners: [Int]
    let playerScores: [Int]
    let playerNames: [String]
    let playerColors: [Color]
    let onNewGame: () -> Void
    @State private var playAgainPressed = false
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        ZStack {
            AppColors.background.opacity(0.8).ignoresSafeArea()
                .background(.ultraThinMaterial)

            VStack(spacing: 20) {
                Text(localized: "game_over_title", localizationManager: localizationManager)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.mainText)

                winnerTextView

                VStack(spacing: 10) {
                    Text(localized: "final_score_title", localizationManager: localizationManager)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColors.secondaryText)
                        .padding(.bottom, 5)

                    scoresGridView
                }
                .padding(15)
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
                .padding(.top, 10)
            }
            .padding(30)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var winnerTextView: some View {
        if winners.isEmpty || winners.count > 1 {
            Text(localized: "tie_message", localizationManager: localizationManager)
                .font(.system(size: 24, weight: .medium, design: .rounded))
                .foregroundColor(AppColors.secondaryText)
        } else if let winnerIndex = winners.first, winnerIndex > 0 && winnerIndex <= playerNames.count {
            let winnerName = playerNames[winnerIndex - 1]
            let winnerColor = playerColors[winnerIndex - 1]
            Text(localized: "winner_message_format", arguments: [winnerName], localizationManager: localizationManager)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(winnerColor)
        }
    }

    @ViewBuilder
    private var scoresGridView: some View {
        HStack(alignment: .top, spacing: 20) {
            ForEach(0..<playerScores.count, id: \.self) { index in
                VStack {
                    Text(playerNames[index])
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(playerColors[index])
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text("\(playerScores[index])")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(playerColors[index])
                }
            }
        }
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

// MARK: - iPad Letter Selection View
struct iPadLetterSelectionView: View {
    @Binding var selectedLetter: Cell
    let currentPlayer: Int
    let playerAccentColors: [Color]
    let showBackground: Bool
    let isCompact: Bool // Added compact mode parameter
    @EnvironmentObject var localizationManager: LocalizationManager

    private var currentAccentColor: Color {
        guard currentPlayer > 0 && currentPlayer <= playerAccentColors.count else {
            return AppColors.player1Accent
        }
        return playerAccentColors[currentPlayer - 1]
    }

    var body: some View {
        VStack(spacing: isCompact ? 4 : 12) {
            Text(localized: "select_letter_prompt", localizationManager: localizationManager)
                .font(.system(size: isCompact ? 12 : 18, weight: .medium))
                .foregroundColor(AppColors.secondaryText)
                .multilineTextAlignment(.center)

            HStack(spacing: isCompact ? 12 : 25) {
                LetterSelectionButton(letter: .o, selectedLetter: $selectedLetter, playerAccentColor: currentAccentColor)
                LetterSelectionButton(letter: .s, selectedLetter: $selectedLetter, playerAccentColor: currentAccentColor)
            }
        }
        .padding(.horizontal, isCompact ? 8 : 20)
        .padding(.vertical, isCompact ? 6 : 15)
        .background(showBackground ? Color.white.opacity(0.8) : Color.clear)
        .cornerRadius(showBackground ? 16 : 0)
        .shadow(color: showBackground ? Color.black.opacity(0.05) : Color.clear, radius: showBackground ? 8 : 0, y: showBackground ? 4 : 0)
        .animation(.easeInOut(duration: 0.3), value: currentPlayer)
    }
}

// MARK: - iPad Landscape Player Row (new)
struct iPadLandscapePlayerRow: View {
    let playerNumber: Int
    let playerName: String
    let score: Int
    let isActive: Bool
    let bgColor: Color
    let accentColor: Color
    @EnvironmentObject var localizationManager: LocalizationManager

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(accentColor)
                .frame(width: 12, height: 12)
                .shadow(color: isActive ? accentColor.opacity(0.6) : .clear, radius: 4, y: 1)

            Text(playerName)
                .font(.system(size: 18, weight: .medium, design: .rounded))
                .foregroundColor(AppColors.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer()

            Text("\(score)")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(accentColor)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(bgColor)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isActive ? accentColor : Color.clear, lineWidth: 2.5)
        )
        .animation(.easeInOut(duration: 0.3), value: isActive)
    }
}

#Preview {
    // Create a game model instance for the preview
    let previewGameModel = GameModel()
    // Optionally configure for preview (e.g., set to 3 players)
    // previewGameModel.numberOfPlayers = 3
    // previewGameModel.playerNames = ["Alice", "Bob", "Charlie", "David"]

    return GameView()
        .environmentObject(LocalizationManager.shared)
        .environmentObject(previewGameModel) // Provide model for preview
}
