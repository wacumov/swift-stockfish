import CStockfish

/// What a search found.
public struct SearchResult: Hashable, Sendable {
    /// `nil` when there is no legal move.
    public let bestMove: String?

    public let score: Score

    /// The best play for both sides, beginning with the best move.
    public let line: [String]

    /// How many moves ahead the search looked, counted for each side.
    public let depth: Int

    init(_ result: sf_result) {
        bestMove = result.found ? Self.string(result.best_move) : nil
        score = result.is_mate ? .mate(Int(result.score)) : .centipawns(Int(result.score))
        line = Self.string(result.line).split(separator: " ").map(String.init)
        depth = Int(result.depth)
    }

    private static func string<Characters>(_ characters: Characters) -> String {
        withUnsafeBytes(of: characters) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}

/// How good a position is for the side to move.
public enum Score: Hashable, Sendable {
    /// Hundredths of a pawn. Below zero the side to move is worse.
    case centipawns(Int)

    /// The number of moves to mate. Below zero the side to move gets mated.
    case mate(Int)
}
