// Manages game state and logic
class GameModel: ObservableObject {
    static let boardSize = 8

    // Game board
    @Published var board: [[Cell]] = Array(repeating: Array(repeating: .empty, count: boardSize), count: boardSize)

    // Player scores
    @Published var player1Score = 0
    @Published var player2Score = 0

    // Current player (1 or 2)
    @Published var currentPlayer = 1

    // Game state
    @Published var isGameOver = false
    @Published var winner = 0 // 0 = tie, 1 = player1, 2 = player2
    @Published var lastPlacedCell: (row: Int, col: Int)? = nil

    // Store OSO line coordinates for drawing
    @Published var osoLines: [((Int, Int), (Int, Int))] = []

    // Track empty cells count to determine when game is over
    private var emptyCellsCount = boardSize * boardSize

    // Place a letter on the board
    func placeLetter(row: Int, column: Int, letter: Cell) -> Bool {
// ... existing code ...
    }

    // Reset the game
    func resetGame() {
        board = Array(repeating: Array(repeating: .empty, count: GameModel.boardSize), count: GameModel.boardSize)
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
