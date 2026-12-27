import Foundation
import Stockfish
import Testing

private let networks = URL(filePath: #filePath).appending(path: "../../../Networks").standardizedFileURL

private let hasNetworks = StockfishEngine.networks.allSatisfy { name in
    FileManager.default.fileExists(atPath: networks.appending(path: name).path(percentEncoded: false))
}

@Suite("Stockfish", .enabled(if: hasNetworks, "Run `make networks` first"), .timeLimit(.minutes(1)))
struct StockfishTests {
    @Test("Finds a mate for the side to move, and against it")
    func mate() async throws {
        let engine = try await StockfishEngine(networksIn: networks)
        let mate = try await engine.search(after: ["f2f3", "e7e5", "g2g4"], limits: SearchLimits(depth: 10))
        #expect(mate.score == .mate(1))
        #expect(mate.bestMove == "d8h4")
        #expect(mate.line == ["d8h4"])

        let mated = try await engine.search(after: ["f2f3", "e7e5", "g2g4", "d8h4"], limits: SearchLimits(depth: 10))
        #expect(mated.bestMove == nil)
        #expect(mated.score == .mate(0))
    }

    @Test("A lost queen shows in the score")
    func score() async throws {
        let engine = try await StockfishEngine(networksIn: networks)
        let moves = ["e2e4", "d7d5", "a2a3", "d8d6", "e4e5", "a7a6", "e5d6"]
        let result = try await engine.search(after: moves, limits: SearchLimits(depth: 12))
        guard case let .centipawns(score) = result.score else {
            Issue.record("Expected a score, got \(result.score)")
            return
        }
        #expect(score < -300)
        #expect(result.depth >= 12)
    }

    @Test("Plays at every rating, and takes ratings out of range to the nearest", arguments: [0, 1320, 2200, 9000])
    func ratings(rating: Int) async throws {
        let engine = try await StockfishEngine(networksIn: networks)
        await engine.clear()
        let limits = SearchLimits(time: .milliseconds(50), rating: rating)
        #expect(try await engine.search(after: [], limits: limits).bestMove != nil)
    }

    @Test("A search can be called off")
    func cancel() async throws {
        let engine = try await StockfishEngine(networksIn: networks)
        let search = Task { try await engine.search(after: [], limits: SearchLimits(time: .seconds(20))) }
        try await Task.sleep(for: .milliseconds(200))
        let start = ContinuousClock.now
        search.cancel()

        await #expect(throws: CancellationError.self) { try await search.value }
        #expect(start.duration(to: .now) < .seconds(2))
    }

    @Test("A missing network is an error, not a crash")
    func missingNetwork() async {
        await #expect(throws: StockfishError.missingNetwork("nn-1111cefa1111.nnue")) {
            try await StockfishEngine(networksIn: URL(filePath: "/nowhere"))
        }
    }
}
