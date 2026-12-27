# swift-stockfish

[Stockfish](https://stockfishchess.org) 17 for Swift. For iOS, macOS and tvOS, ARM only.

## Install

```swift
.package(url: "https://github.com/wacumov/swift-stockfish.git", branch: "main")
```

## Networks

Stockfish needs two files. Get them with `make networks` and add them to your app.

## Use

```swift
import Stockfish

let engine = try await StockfishEngine(networksIn: folder)
let result = try await engine.search(after: ["e2e4", "e7e5"], limits: SearchLimits(depth: 16))
print(result.bestMove, result.score)
```

To make it weaker: `SearchLimits(time: .seconds(1), rating: 1500)`.

## License

GPL-3.0, the same as Stockfish.
