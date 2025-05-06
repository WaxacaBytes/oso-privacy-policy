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
        static let numberOfPlayers = "gameNumberOfPlayers"
        static let boardSize = "gameBoardSize"
        // Use dynamic keys for player names based on index
        static func playerName(index: Int) -> String { "gamePlayerName_\(index)" }
    }

    // Default values
    private static let defaultNumberOfPlayers = 2
    private static let defaultBoardSize = 5
    private static let defaultPlayerNames = ["Player 1", "Player 2", "Player 3", "Player 4"]

    // --- Published Properties --- //

    @Published var numberOfPlayers: Int
    @Published var boardSize: Int
    // Use arrays for names and scores
    @Published var playerNames: [String]
    @Published var playerScores: [Int]

    // Game board
    @Published var board: [[BoardCell]]

    // Current player (1-based index: 1, 2, 3, or 4)
    @Published var currentPlayer = 1

    // Game state
    @Published var isGameOver = false
    @Published var winners: [Int] = [] // Can have multiple winners in a tie
    @Published var lastPlacedCell: (row: Int, col: Int)? = nil
    @Published var osoLines: [OsoLineInfo] = []
    @Published private var emptyCellsCount: Int

    init() {
        let defaults = UserDefaults.standard

        // --- Load Settings --- //

        // 1. Load Number of Players
        let savedNumPlayers = defaults.integer(forKey: SettingsKeys.numberOfPlayers)
        let initialNumPlayers = (savedNumPlayers >= 2 && savedNumPlayers <= 4) ? savedNumPlayers : GameModel.defaultNumberOfPlayers
        self.numberOfPlayers = initialNumPlayers

        // 2. Load Board Size
        let savedSize = defaults.integer(forKey: SettingsKeys.boardSize)
        let initialSize = (savedSize >= 4 && savedSize <= 12) ? savedSize : GameModel.defaultBoardSize
        self.boardSize = initialSize

        // 3. Load Player Names (up to initialNumPlayers)
        var loadedNames: [String] = []
        for i in 0..<initialNumPlayers {
            let key = SettingsKeys.playerName(index: i)
            let savedName = defaults.string(forKey: key) ?? ""
            loadedNames.append(savedName.isEmpty ? GameModel.defaultPlayerNames[i] : savedName)
        }
        // Ensure the array has names for potential players 3 & 4 if defaults are needed later
        for i in initialNumPlayers..<GameModel.defaultPlayerNames.count {
            loadedNames.append(GameModel.defaultPlayerNames[i])
        }
        self.playerNames = loadedNames

        // --- Initialize State --- //

        // Initialize scores array based on loaded number of players
        self.playerScores = Array(repeating: 0, count: initialNumPlayers)

        // Initialize board and count using the local initialSize
        self.board = Array(repeating: Array(repeating: BoardCell(), count: initialSize), count: initialSize)
        self.emptyCellsCount = initialSize * initialSize

        print("GameModel Initialized: Players=\(self.numberOfPlayers), Size=\(self.boardSize), Names=\(self.playerNames.prefix(self.numberOfPlayers))")
    }

    // Apply new settings and reset the game
    // Accepts the desired number of players and the full array of potential names
    func applySettings(newNumPlayers: Int, newSize: Int, potentialNames: [String]) {
        let defaults = UserDefaults.standard
        var settingsChanged = false

        // --- Update Number of Players --- //
        if newNumPlayers != self.numberOfPlayers && (newNumPlayers >= 2 && newNumPlayers <= 4) {
            self.numberOfPlayers = newNumPlayers
            defaults.set(newNumPlayers, forKey: SettingsKeys.numberOfPlayers)
            // Adjust scores array size (will be reset anyway)
            self.playerScores = Array(repeating: 0, count: newNumPlayers)
            settingsChanged = true
            print("Saved numberOfPlayers: \(newNumPlayers)")
        }

        // --- Update Board Size --- //
        if newSize != self.boardSize && (newSize >= 4 && newSize <= 12) {
            self.boardSize = newSize
            defaults.set(newSize, forKey: SettingsKeys.boardSize)
            settingsChanged = true
            print("Saved boardSize: \(newSize)")
        }

        // --- Update Player Names --- //
        // Save names only for the *current* number of players
        for i in 0..<self.numberOfPlayers {
            // Use provided name or default if empty, ensure index is valid
            let nameToSave = (i < potentialNames.count && !potentialNames[i].isEmpty) ? potentialNames[i] : GameModel.defaultPlayerNames[i]
            // Update model state only if different
            if nameToSave != self.playerNames[i] {
                 self.playerNames[i] = nameToSave
                 settingsChanged = true
            }
            // Always save to UserDefaults to capture potential changes or defaults
            defaults.set(nameToSave, forKey: SettingsKeys.playerName(index: i))
            print("Saved player \(i+1) name: \(nameToSave)")
        }

        // --- Reset Game --- //
        if settingsChanged {
            print("Settings changed, resetting game.")
            resetGame(fullReset: true)
        } else {
             print("Settings unchanged, no reset needed.")
        }
    }

    // Reset the game
    func resetGame(fullReset: Bool = true) {
        if fullReset {
             board = Array(repeating: Array(repeating: BoardCell(), count: boardSize), count: boardSize)
             emptyCellsCount = boardSize * boardSize
             lastPlacedCell = nil
             isGameOver = false
             winners = []
             currentPlayer = 1
        }
        // Always reset scores for the current number of players
        playerScores = Array(repeating: 0, count: numberOfPlayers)
        osoLines = []
        print("Game Reset. Players: \(numberOfPlayers)")
    }

    // Place a letter on the board
    func placeLetter(row: Int, column: Int, letter: Cell) -> Bool {
        guard isValidCoordinate(row, column), board[row][column].cell == .empty, !isGameOver else {
             return false
        }

        board[row][column].cell = letter
        board[row][column].player = currentPlayer // Store 1-based index
        emptyCellsCount -= 1
        lastPlacedCell = (row, column)

        let newOsos = checkForOsos(row: row, column: column)

        if newOsos > 0 {
            // Award points to the current player (use 0-based index for array)
            playerScores[currentPlayer - 1] += newOsos
            // Same player gets another turn
        } else {
            switchPlayer()
        }

        if emptyCellsCount == 0 {
            isGameOver = true
            determineWinner()
        }

        return true
    }

    // Switch the current player
    func switchPlayer() {
        currentPlayer = (currentPlayer % numberOfPlayers) + 1
    }

    // Check for OSO formations (logic remains similar, uses currentPlayer)
    func checkForOsos(row: Int, column: Int) -> Int {
        var osoCount = 0
        let uniqueAxes = [(0, 1), (1, 0), (1, 1), (-1, 1)]
        for direction in uniqueAxes {
            osoCount += checkOsoInDirection(row: row, column: column, dRow: direction.0, dCol: direction.1)
        }
        return osoCount
    }

    // checkOsoInDirection logic remains the same, adding lines with `currentPlayer`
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
                osoLines.append(OsoLineInfo(start: (row, column), end: (row + 2 * dRow, column + 2 * dCol), player: currentPlayer))
            }
            // b) Check if it's the END of an O-S-O (<- O S O)
            if isValidCoordinate(row - dRow, column - dCol) &&
               isValidCoordinate(row - 2 * dRow, column - 2 * dCol) &&
               board[row - dRow][column - dCol].cell == .s &&
               board[row - 2 * dRow][column - 2 * dCol].cell == .o {
                osoFound += 1
                osoLines.append(OsoLineInfo(start: (row - 2 * dRow, column - 2 * dCol), end: (row, column), player: currentPlayer))
            }
        }
        return osoFound
    }

    // Helper to check coordinates are within board bounds
    private func isValidCoordinate(_ row: Int, _ column: Int) -> Bool {
        return row >= 0 && row < boardSize && column >= 0 && column < boardSize
    }

    // Determine the winner(s) based on scores
    private func determineWinner() {
        guard !playerScores.isEmpty else {
            winners = []
            return
        }
        let maxScore = playerScores.max() ?? 0
        // Find all players (1-based index) who achieved the max score
        winners = playerScores.indices.filter { playerScores[$0] == maxScore }.map { $0 + 1 }
        print("Game Over. Max Score: \(maxScore), Winners: \(winners)")
    }
}
