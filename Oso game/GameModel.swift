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
    static let boardSize = 8

    // Game board - stores BoardCell objects
    @Published var board: [[BoardCell]] = Array(repeating: Array(repeating: BoardCell(), count: boardSize), count: boardSize)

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
    private var emptyCellsCount = boardSize * boardSize

    // Place a letter on the board
    func placeLetter(row: Int, column: Int, letter: Cell) -> Bool {
        // Check if the cell is empty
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

        // All 8 directions to check
        let directions = [
            (-1, -1), (-1, 0), (-1, 1),  // Top-left, Top, Top-right
            (0, -1),           (0, 1),   // Left, Right
            (1, -1),  (1, 0),  (1, 1)    // Bottom-left, Bottom, Bottom-right
        ]

        for direction in directions {
            osoCount += checkOsoInDirection(row: row, column: column, dRow: direction.0, dCol: direction.1)
        }

        return osoCount
    }

    // Check for OSO in a specific direction
    private func checkOsoInDirection(row: Int, column: Int, dRow: Int, dCol: Int) -> Int {
        // The placed letter could be 'O' (first or last) or 'S' (middle) in OSO
        let placedLetter = board[row][column].cell
        var osoFound = 0

        // Check if the placed letter is 'O' and might be the first letter of OSO
        if placedLetter == .o {
            // Forward direction
            if isValidCoordinate(row + dRow, column + dCol) &&
               isValidCoordinate(row + 2 * dRow, column + 2 * dCol) &&
               board[row + dRow][column + dCol].cell == .s &&
               board[row + 2 * dRow][column + 2 * dCol].cell == .o {
                osoFound += 1
                osoLines.append(OsoLineInfo(start: (row, column), end: (row + 2 * dRow, column + 2 * dCol), player: currentPlayer))
            }
            // Backward direction
            if isValidCoordinate(row - dRow, column - dCol) &&
               isValidCoordinate(row - 2 * dRow, column - 2 * dCol) &&
               board[row - dRow][column - dCol].cell == .s &&
               board[row - 2 * dRow][column - 2 * dCol].cell == .o {
                osoFound += 1
                osoLines.append(OsoLineInfo(start: (row, column), end: (row - 2 * dRow, column - 2 * dCol), player: currentPlayer))
            }
        }

        // Check if the placed letter is 'S' and might be the middle letter of OSO
        if placedLetter == .s {
            if isValidCoordinate(row - dRow, column - dCol) &&
               isValidCoordinate(row + dRow, column + dCol) &&
               board[row - dRow][column - dCol].cell == .o &&
               board[row + dRow][column + dCol].cell == .o {
                osoFound += 1
                osoLines.append(OsoLineInfo(start: (row - dRow, column - dCol), end: (row + dRow, column + dCol), player: currentPlayer))
            }
        }

        return osoFound
    }

    // Helper to check if coordinates are within board bounds
    private func isValidCoordinate(_ row: Int, _ column: Int) -> Bool {
        return row >= 0 && row < GameModel.boardSize && column >= 0 && column < GameModel.boardSize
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

    // Reset the game
    func resetGame() {
        board = Array(repeating: Array(repeating: BoardCell(), count: GameModel.boardSize), count: GameModel.boardSize)
        player1Score = 0
        player2Score = 0
        currentPlayer = 1
        isGameOver = false
        winner = 0
        emptyCellsCount = GameModel.boardSize * GameModel.boardSize
        lastPlacedCell = nil
        osoLines = []
    }
}
