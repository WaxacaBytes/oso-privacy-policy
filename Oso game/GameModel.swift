//
//  GameModel.swift
//  Oso game
//
//  Created by David Pacheco on 4/24/25.
//

import Foundation
import SwiftUI

// Represents cell content
enum Cell: String {
    case empty = ""
    case o = "O"
    case s = "S"
}

// Represents a cell on the board, including its content and the player who placed it
struct BoardCell: Equatable {
    var cell: Cell = .empty
    var player: Int? = nil // 1 or 2, nil if empty
}

// Represents the information needed to draw an OSO line
struct OsoLineInfo: Equatable {
    let start: (row: Int, col: Int)
    let end: (row: Int, col: Int)
    let player: Int

    // Explicitly define the equality check
    static func == (lhs: OsoLineInfo, rhs: OsoLineInfo) -> Bool {
        return lhs.start.row == rhs.start.row &&
               lhs.start.col == rhs.start.col &&
               lhs.end.row == rhs.end.row &&
               lhs.end.col == rhs.end.col &&
               lhs.player == rhs.player
    }
}

// Manages game state and logic
class GameModel: ObservableObject {
    // UserDefaults keys
    private enum SettingsKeys {
        static let boardSize = "gameBoardSize"
        static let player1Name = "gamePlayer1Name"
        static let player2Name = "gamePlayer2Name"
    }

    // Default values
    private static let defaultBoardSize = 5
    private static let defaultPlayer1Name = "Player 1"
    private static let defaultPlayer2Name = "Player 2"

    // Configurable Settings - Initialized from UserDefaults in init
    @Published var boardSize: Int
    @Published var player1Name: String
    @Published var player2Name: String

    // Game board - stores BoardCell objects
    // Needs to be reinitialized when boardSize changes
    @Published var board: [[BoardCell]]

    // Player scores
    @Published var player1Score = 0
    @Published var player2Score = 0

    // Current player (1 or 2)
    @Published var currentPlayer = 1

    // Game state
    @Published var isGameOver = false
    @Published var winner = 0 // 0 = tie, 1 = player1, 2 = player2
    @Published var lastPlacedCell: (row: Int, col: Int)? = nil

    // Store OSO line coordinates and the player who completed it
    @Published var osoLines: [OsoLineInfo] = []

    // Track empty cells count to determine when game is over
    // Needs to be reinitialized when boardSize changes
    @Published private var emptyCellsCount: Int

    init() {
        let defaults = UserDefaults.standard

        // 1. Load size into a local constant first
        let savedSize = defaults.integer(forKey: SettingsKeys.boardSize)
        let initialSize = (savedSize >= 4 && savedSize <= 12) ? savedSize : GameModel.defaultBoardSize

        // 2. Initialize all stored properties BEFORE accessing self
        self.boardSize = initialSize

        let savedP1Name = defaults.string(forKey: SettingsKeys.player1Name) ?? ""
        self.player1Name = savedP1Name.isEmpty ? GameModel.defaultPlayer1Name : savedP1Name

        let savedP2Name = defaults.string(forKey: SettingsKeys.player2Name) ?? ""
        self.player2Name = savedP2Name.isEmpty ? GameModel.defaultPlayer2Name : savedP2Name

        // Initialize board and count using the local initialSize
        self.board = Array(repeating: Array(repeating: BoardCell(), count: initialSize), count: initialSize)
        self.emptyCellsCount = initialSize * initialSize

        // Now it's safe to access self if needed for further setup
        print("GameModel Initialized: Size=\(self.boardSize), P1=\(self.player1Name), P2=\(self.player2Name)")
    }

    // Apply new settings and reset the game
    func applySettings(newSize: Int, p1Name: String, p2Name: String) {
        let defaults = UserDefaults.standard
        var settingsChanged = false

        // Validate and update size
        if newSize != self.boardSize && (newSize >= 4 && newSize <= 12) { // Add validation
            self.boardSize = newSize
            defaults.set(newSize, forKey: SettingsKeys.boardSize)
            settingsChanged = true
            print("Saved boardSize: \(newSize)")
        }

        // Validate and update player 1 name
        let finalP1Name = p1Name.isEmpty ? GameModel.defaultPlayer1Name : p1Name
        if finalP1Name != self.player1Name {
            self.player1Name = finalP1Name
            defaults.set(finalP1Name, forKey: SettingsKeys.player1Name)
            settingsChanged = true
            print("Saved player1Name: \(finalP1Name)")
        }

        // Validate and update player 2 name
        let finalP2Name = p2Name.isEmpty ? GameModel.defaultPlayer2Name : p2Name
        if finalP2Name != self.player2Name {
            self.player2Name = finalP2Name
            defaults.set(finalP2Name, forKey: SettingsKeys.player2Name)
            settingsChanged = true
            print("Saved player2Name: \(finalP2Name)")
        }

        // Reset the game fully ONLY if settings actually changed
        if settingsChanged {
            print("Settings changed, resetting game.")
            resetGame(fullReset: true)
        } else {
             print("Settings unchanged, no reset needed.")
        }
        // If nothing changed, do nothing
    }

    // Reset the game
    func resetGame(fullReset: Bool = true) { // Added parameter
        if fullReset {
             board = Array(repeating: Array(repeating: BoardCell(), count: boardSize), count: boardSize)
             emptyCellsCount = boardSize * boardSize
             lastPlacedCell = nil
             isGameOver = false
             winner = 0
             currentPlayer = 1 // Reset starting player?
        }
        // Always reset scores and lines
        player1Score = 0
        player2Score = 0
        osoLines = []
        // If not a full reset, maybe keep lastPlacedCell and currentPlayer?
        // Decided to always reset fully when settings are applied for now.
    }

    // Place a letter on the board
    func placeLetter(row: Int, column: Int, letter: Cell) -> Bool {
        // Bounds check is important now size is variable
        guard isValidCoordinate(row, column) else { return false }
        guard board[row][column].cell == .empty else { return false }

        // Place the letter
        board[row][column].cell = letter
        board[row][column].player = currentPlayer
        emptyCellsCount -= 1
        lastPlacedCell = (row, column)

        // Check for OSO formations and update scores
        let newOsos = checkForOsos(row: row, column: column)

        if newOsos > 0 {
            // Award points for EACH OSO formed
            if currentPlayer == 1 {
                player1Score += newOsos // Revert back to adding the count
            } else {
                player2Score += newOsos // Revert back to adding the count
            }

            // Same player gets another turn when OSO is formed
        } else {
            // Switch to other player
            switchPlayer()
        }

        // Check if game is over
        if emptyCellsCount == 0 {
            isGameOver = true
            determineWinner()
        }

        return true
    }

    // Switch the current player
    func switchPlayer() {
        currentPlayer = currentPlayer == 1 ? 2 : 1
    }

    // Check for OSO formations around the last placed letter
    func checkForOsos(row: Int, column: Int) -> Int {
        var osoCount = 0

        // Check only 4 unique directional axes to avoid double counting
        let uniqueAxes = [
            (0, 1),  // Horizontal
            (1, 0),  // Vertical
            (1, 1),  // Diagonal \
            (-1, 1) // Diagonal /
        ]

        for direction in uniqueAxes {
            osoCount += checkOsoInDirection(row: row, column: column, dRow: direction.0, dCol: direction.1)
        }

        return osoCount
    }

    // Check for OSO in a specific direction axis
    private func checkOsoInDirection(row: Int, column: Int, dRow: Int, dCol: Int) -> Int {
        let placedLetter = board[row][column].cell
        var osoFound = 0

        // 1. Check if placed letter is 'S' completing O-S-O
        if placedLetter == .s {
            if isValidCoordinate(row - dRow, column - dCol) &&
               isValidCoordinate(row + dRow, column + dCol) &&
               board[row - dRow][column - dCol].cell == .o &&
               board[row + dRow][column + dCol].cell == .o {
                osoFound += 1
                // Add line connecting the two 'O's
                osoLines.append(OsoLineInfo(start: (row - dRow, column - dCol), end: (row + dRow, column + dCol), player: currentPlayer))
            }
        }

        // 2. Check if placed letter is 'O'
        if placedLetter == .o {
            // a) Check if it's the START of an O-S-O (O S O ->)
            if isValidCoordinate(row + dRow, column + dCol) &&
               isValidCoordinate(row + 2 * dRow, column + 2 * dCol) &&
               board[row + dRow][column + dCol].cell == .s &&
               board[row + 2 * dRow][column + 2 * dCol].cell == .o {
                osoFound += 1
                // Add line from placed 'O' to the end 'O'
                osoLines.append(OsoLineInfo(start: (row, column), end: (row + 2 * dRow, column + 2 * dCol), player: currentPlayer))
            }
            // b) Check if it's the END of an O-S-O (<- O S O)
            if isValidCoordinate(row - dRow, column - dCol) &&
               isValidCoordinate(row - 2 * dRow, column - 2 * dCol) &&
               board[row - dRow][column - dCol].cell == .s &&
               board[row - 2 * dRow][column - 2 * dCol].cell == .o {
                osoFound += 1
                // Add line from the start 'O' to the placed 'O'
                osoLines.append(OsoLineInfo(start: (row - 2 * dRow, column - 2 * dCol), end: (row, column), player: currentPlayer))
            }
        }

        // Removed the redundant backward check for 'O' as the start - it was causing double counts.
        // The 4 unique axes approach handles all cases correctly now.

        return osoFound
    }

    // Helper to check if coordinates are within board bounds
    private func isValidCoordinate(_ row: Int, _ column: Int) -> Bool {
        // Use the boardSize property
        return row >= 0 && row < boardSize && column >= 0 && column < boardSize
    }

    // Determine the winner based on scores
    private func determineWinner() {
        if player1Score > player2Score {
            winner = 1
        } else if player2Score > player1Score {
            winner = 2
        } else {
            winner = 0 // Tie
        }
    }
}
