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

// Define app colors
struct AppColors {
    static let background = Color(hex: "#F2F5F9")
    static let mainText = Color(hex: "#222222")
    static let player1BG = Color(hex: "#E0F0FF")
    static let player1Accent = Color(hex: "#4D8CFF") // Blue
    static let player2BG = Color(hex: "#FFE0E0")
    static let player2Accent = Color(hex: "#FF4D4D") // Red
    static let restartButton = Color(hex: "#3973E5")
    static let gridBorder = Color.gray.opacity(0.4)
    static let letterSelectionBG = Color.white
    static let letterSelectedBG = Color(hex: "#D0E4FF") // Light blue for selected letter
    static let letterSelectedBorder = AppColors.player1Accent
    static let letterDeselectedBorder = Color.gray
}

struct GameView: View {
    @StateObject private var gameModel = GameModel()
    @State private var selectedLetter: Cell = .o
    @State private var showNewGameAlert = false
    @State private var restartButtonPressed = false // For button animation

    // Use colors from AppColors
    private let playerAccentColors = [AppColors.player1Accent, AppColors.player2Accent]
    private let playerBGColors = [AppColors.player1BG, AppColors.player2BG]
    private let gridBorderColor = AppColors.gridBorder

    // Columns for LazyVGrid
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 1), count: GameModel.boardSize)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 20) {
                playerScoresView
                turnIndicatorView
                letterSelectionView
                gameBoardView
                Spacer() // Push button to bottom
                restartButtonView
            }

            // Game Over Overlay (Keep existing logic)
            gameOverOverlay
        }
    }

    // Check if the cell is the last placed cell
    private func isLastPlacedCell(row: Int, column: Int) -> Bool {
        guard let lastCell = gameModel.lastPlacedCell else { return false }
        return lastCell.row == row && lastCell.col == column
    }

    // MARK: - Computed View Properties

    @ViewBuilder
    private var playerScoresView: some View {
        HStack {
            PlayerScoreView(
                playerNumber: 1,
                score: gameModel.player1Score,
                isActive: gameModel.currentPlayer == 1,
                bgColor: playerBGColors[0],
                accentColor: playerAccentColors[0]
            )
            Spacer()
            Text("OSOs")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.mainText)
            Spacer()
            PlayerScoreView(
                playerNumber: 2,
                score: gameModel.player2Score,
                isActive: gameModel.currentPlayer == 2,
                bgColor: playerBGColors[1],
                accentColor: playerAccentColors[1]
            )
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private var turnIndicatorView: some View {
        Text("Player \(gameModel.currentPlayer)'s Turn")
            .font(.system(size: 18, weight: .regular, design: .rounded))
            .foregroundColor(playerAccentColors[gameModel.currentPlayer - 1])
            .animation(.easeInOut(duration: 0.3), value: gameModel.currentPlayer)
    }

    @ViewBuilder
    private var letterSelectionView: some View {
        HStack(spacing: 30) {
            Text("Select letter:")
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(AppColors.mainText.opacity(0.7))

            LetterSelectionButton(letter: .o, selectedLetter: $selectedLetter)
            LetterSelectionButton(letter: .s, selectedLetter: $selectedLetter)
        }
    }

    @ViewBuilder
    private var gameBoardView: some View {
        LazyVGrid(columns: columns, spacing: 1) {
            ForEach(0..<GameModel.boardSize * GameModel.boardSize, id: \.self) { index in
                let row = index / GameModel.boardSize
                let column = index % GameModel.boardSize
                CellView(
                    boardCell: gameModel.board[row][column],
                    isHighlighted: isLastPlacedCell(row: row, column: column),
                    playerColors: playerAccentColors,
                    borderColor: gridBorderColor,
                    onTap: {
                        let success = gameModel.placeLetter(row: row, column: column, letter: selectedLetter)
                        // Optional: Add feedback if placement fails (e.g., vibration)
                    }
                )
                .accessibilityLabel("Cell at row \(row + 1), column \(column + 1)")
            }
        }
        .aspectRatio(1, contentMode: .fit) // Maintain square aspect ratio
        .background(gridBorderColor) // Background acts as the grid lines between cells
        .overlay(
            // Draw OSO lines over the grid
            OsoLinesView(
                osoLines: gameModel.osoLines,
                playerColors: playerAccentColors,
                boardSize: GameModel.boardSize
            )
        )
        .padding(.horizontal)
        .animation(.easeInOut(duration: 0.3), value: gameModel.board) // Animate board changes
        .animation(.easeInOut(duration: 0.3), value: gameModel.osoLines) // Animate line drawing
    }

    @ViewBuilder
    private var restartButtonView: some View {
        Button(action: {
            if gameModel.isGameOver {
                gameModel.resetGame()
            } else {
                showNewGameAlert = true
            }
            // Button press animation
            withAnimation(.easeInOut(duration: 0.1)) {
                restartButtonPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.easeInOut(duration: 0.2)) {
                    restartButtonPressed = false
                }
            }
        }) {
            Text(gameModel.isGameOver ? "New Game" : "Restart Game")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .padding(.horizontal, 30)
                .padding(.vertical, 12)
                .background(AppColors.restartButton)
                .clipShape(Capsule())
                .scaleEffect(restartButtonPressed ? 0.95 : 1.0) // Scale effect on press
                .opacity(restartButtonPressed ? 0.8 : 1.0)   // Opacity effect on press
        }
        .padding(.bottom)
        .accessibilityLabel(gameModel.isGameOver ? "Start New Game" : "Restart Current Game")
        .alert("Restart Game?", isPresented: $showNewGameAlert) {
            Button("Restart", role: .destructive) { gameModel.resetGame() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Are you sure you want to restart? Progress will be lost.")
        }
    }

    @ViewBuilder
    private var gameOverOverlay: some View {
        if gameModel.isGameOver {
            GameOverView(
                winner: gameModel.winner,
                player1Score: gameModel.player1Score,
                player2Score: gameModel.player2Score,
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
    let score: Int
    let isActive: Bool
    let bgColor: Color
    let accentColor: Color

    var body: some View {
        HStack(spacing: 8) {
            // Player Color Circle
            Circle()
                .fill(accentColor)
                .frame(width: 10, height: 10)
                .shadow(color: isActive ? accentColor.opacity(0.7) : .clear, radius: 3)

            // Player Info
            VStack(alignment: .leading, spacing: 2) {
                Text("Player \(playerNumber)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.mainText.opacity(0.8))

                Text("\(score)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(accentColor)
            }
        }
        .padding(12)
        .background(bgColor)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isActive ? accentColor : Color.clear, lineWidth: 2)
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
    @State private var isPressed = false // For tap animation

    var body: some View {
        Rectangle() // Use Rectangle for background fill
            .fill(AppColors.letterSelectionBG) // Cell background
            .aspectRatio(1, contentMode: .fit)
            .overlay(
                Text(boardCell.cell.rawValue)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(boardCell.player != nil ? playerColors[boardCell.player! - 1] : Color.clear)
                    .minimumScaleFactor(0.5) // Allow text to shrink if needed
            )
            .overlay(
                // Border
                Rectangle().stroke(borderColor, lineWidth: 1)
            )
            .scaleEffect(isPressed ? 0.9 : 1.0)
            .shadow(radius: isPressed ? 4 : 0)
            .background(Color.white) // Ensure background for shadow
            .contentShape(Rectangle()) // Define hit area
            .onTapGesture {
                guard boardCell.cell == .empty else { return } // Only allow tapping empty cells
                onTap()
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                    isPressed = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    withAnimation(.spring()) {
                        isPressed = false
                    }
                }
            }
            .disabled(boardCell.cell != .empty)
    }
}

// Letter selection button
struct LetterSelectionButton: View {
    let letter: Cell
    @Binding var selectedLetter: Cell

    var body: some View {
        Button(action: { selectedLetter = letter }) {
            Text(letter.rawValue)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.mainText)
                .frame(width: 44, height: 44) // Ensure minimum hit target size
                .background(selectedLetter == letter ? AppColors.letterSelectedBG : AppColors.letterSelectionBG)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(selectedLetter == letter ? AppColors.letterSelectedBorder : AppColors.letterDeselectedBorder, lineWidth: 2)
                )
        }
        .accessibilityLabel("Select letter \(letter.rawValue)")
        .accessibilityAddTraits(selectedLetter == letter ? [.isSelected] : [])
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

                // Calculate positions based on cell size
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
                .stroke(color, lineWidth: 4)
                .shadow(color: color.opacity(0.8), radius: 5, x: 0, y: 0) // Add glow effect
            }
        }
        // Ensure lines appear above cells but below overlay like GameOverView
        .allowsHitTesting(false)
    }
}

// Game over overlay
struct GameOverView: View {
    let winner: Int
    let player1Score: Int
    let player2Score: Int
    let playerColors: [Color]
    let onNewGame: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)

            VStack(spacing: 20) {
                Text("Game Over!")
                    .font(.largeTitle)
                    .bold()
                    .foregroundColor(.white)

                if winner == 0 {
                    Text("It's a tie!")
                        .font(.title)
                        .foregroundColor(.white)
                } else {
                    Text("Player \(winner) wins!")
                        .font(.title)
                        .foregroundColor(playerColors[winner - 1])
                }

                VStack(spacing: 10) {
                    Text("Final Score")
                        .font(.headline)
                        .foregroundColor(.white)

                    HStack(spacing: 50) {
                        VStack {
                            Text("Player 1")
                                .foregroundColor(playerColors[0])
                            Text("\(player1Score)")
                                .font(.title2)
                                .bold()
                                .foregroundColor(playerColors[0])
                        }

                        VStack {
                            Text("Player 2")
                                .foregroundColor(playerColors[1])
                            Text("\(player2Score)")
                                .font(.title2)
                                .bold()
                                .foregroundColor(playerColors[1])
                        }
                    }
                }
                .padding()
                .background(Color.white.opacity(0.2))
                .cornerRadius(10)

                Button(action: onNewGame) {
                    Text("Play Again")
                        .font(.title2)
                        .bold()
                        .foregroundColor(.white)
                        .frame(width: 200, height: 60)
                        .background(Color.green)
                        .cornerRadius(15)
                        .shadow(radius: 5)
                }
                .padding(.top, 10)
            }
            .padding(40)
            .background(Color.gray.opacity(0.8))
            .cornerRadius(20)
            .shadow(radius: 10)
        }
        .ignoresSafeArea()
    }
}

#Preview {
    GameView()
}
