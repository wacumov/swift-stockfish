// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "swift-stockfish",
    platforms: [.iOS(.v18), .macOS(.v15), .tvOS(.v18)],
    products: [
        .library(name: "Stockfish", targets: ["Stockfish"]),
    ],
    targets: [
        .target(
            name: "CStockfish",
            exclude: [
                "Stockfish/src/Makefile",
                "Stockfish/src/incbin/UNLICENCE",
                "Stockfish/src/main.cpp",
            ],
            sources: ["CStockfish.cpp", "Stockfish/src"],
            cxxSettings: [
                .define("NNUE_EMBEDDING_OFF"),
                .define("NDEBUG"),
                .define("IS_64BIT"),
                .define("USE_PTHREADS"),
                .define("USE_POPCNT"),
                .define("USE_NEON", to: "8"),
                // Unoptimized it is many times weaker, in a debug build too.
                .unsafeFlags(["-O3", "-Wno-shorten-64-to-32"]),
            ]
        ),
        .target(name: "Stockfish", dependencies: ["CStockfish"]),
        .testTarget(name: "StockfishTests", dependencies: ["Stockfish"]),
    ],
    cxxLanguageStandard: .cxx17
)
