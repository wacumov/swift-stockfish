import CStockfish
import Foundation

/// Stockfish 17, running inside the process.
///
/// It is slow to start and takes a lot of memory, so one is enough for an app.
/// Searches wait for each other.
public final class StockfishEngine: Sendable {
    public static let version = "17"

    /// The files the engine cannot work without. `make networks` downloads them.
    public static let networks = ["nn-1111cefa1111.nnue", "nn-37f18f62d772.nnue"]

    private let engine: SendableEngine
    private let queue = DispatchQueue(label: "Stockfish", qos: .userInitiated)

    /// The folder has to hold the files named in `networks`.
    public init(networksIn folder: URL, threads: Int = 2, hashMegabytes: Int = 64) async throws {
        // Stockfish ends the whole process when a network is missing.
        let paths = try Self.networks.map { name in
            let path = folder.appending(path: name).path(percentEncoded: false)
            guard FileManager.default.fileExists(atPath: path) else {
                throw StockfishError.missingNetwork(name)
            }
            return path
        }
        engine = await withCheckedContinuation { [queue] continuation in
            queue.async {
                continuation.resume(
                    returning: SendableEngine(networks: paths, threads: threads, hashMegabytes: hashMegabytes)
                )
            }
        }
    }

    /// Searches the position after these legal moves from the start position,
    /// each given by its squares, such as "e2e4" or "e7e8q".
    ///
    /// Cancelling the task ends the search and throws `CancellationError`.
    public func search(after moves: [String], limits: SearchLimits) async throws -> SearchResult {
        let search = CancellableSearch(engine: engine)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                queue.async {
                    continuation.resume(with: Result {
                        SearchResult(try search.run(moves: moves.joined(separator: " "), limits: limits.values))
                    })
                }
            }
        } onCancel: {
            search.cancel()
        }
    }

    /// Forgets what earlier searches found. Call it before a new game.
    public func clear() async {
        await withCheckedContinuation { continuation in
            queue.async { [engine] in
                sf_clear(engine.pointer)
                continuation.resume()
            }
        }
    }
}

public enum StockfishError: Error, Hashable, Sendable {
    /// The folder does not hold this file.
    case missingNetwork(String)
}
