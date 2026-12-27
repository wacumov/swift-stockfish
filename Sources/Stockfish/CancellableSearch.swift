import CStockfish
import Synchronization

/// The engine behind its C interface. It is used from one queue at a time,
/// except for `sf_stop`, which any thread may call.
final class SendableEngine: @unchecked Sendable {
    let pointer: OpaquePointer

    init(networks: [String], threads: Int, hashMegabytes: Int) {
        pointer = sf_create(networks[0], networks[1], Int32(threads), Int32(hashMegabytes))
    }

    deinit {
        sf_destroy(pointer)
    }
}

/// One search that may be called off before it starts or while it runs.
final class CancellableSearch: Sendable {
    private enum State {
        case waiting, running, finished, cancelled
    }

    private let engine: SendableEngine
    private let state = Mutex(State.waiting)

    init(engine: SendableEngine) {
        self.engine = engine
    }

    func run(moves: String, limits: sf_limits) throws -> sf_result {
        let mayStart = state.withLock { state in
            guard state == .waiting else {
                return false
            }
            state = .running
            return true
        }
        guard mayStart else {
            throw CancellationError()
        }

        let result = sf_search(engine.pointer, moves, limits)
        let wasCancelled = state.withLock { state in
            defer { state = .finished }
            return state == .cancelled
        }
        if wasCancelled {
            throw CancellationError()
        }
        return result
    }

    func cancel() {
        state.withLock { state in
            if state == .running {
                sf_stop(engine.pointer)
            }
            if state != .finished {
                state = .cancelled
            }
        }
    }
}
