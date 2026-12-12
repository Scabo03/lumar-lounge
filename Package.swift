// swift-tools-version: 6.0
import PackageDescription

// LumarKit groups the four "pure logic" layers of Lumar Lounge as separate
// Swift modules. SwiftPM enforces the dependency direction at compile time:
//
//     UI ──▶ GameWorld ──▶ GameEngine
//     │                        ▲
//     └──▶ Audio               │
//                              (Audio is cross-cutting, knows nothing of games)
//
// A module can only `import` another module that is declared as its dependency
// below. Importing in the wrong direction (e.g. GameWorld importing UI) simply
// fails to build, so the architectural rule is mechanically guaranteed.
let package = Package(
    name: "LumarKit",
    platforms: [
        // iOS 18 is the minimum since D-115.
        .iOS(.v18),
        // macOS is declared so the pure, portable layers (and their unit
        // tests) can be built and run on the host with `swift test`. The
        // shipping app is still iOS; macOS 15 is the release that matches
        // iOS 18, so the same APIs are available on both (D-115).
        .macOS(.v15)
    ],
    products: [
        .library(name: "GameEngine", targets: ["GameEngine"]),
        .library(name: "GameWorld", targets: ["GameWorld"]),
        .library(name: "Audio", targets: ["Audio"]),
        .library(name: "UI", targets: ["UI"]),
    ],
    targets: [
        // Pure rules engine. Foundation only, no Apple UI/Audio frameworks.
        // (Each module keeps a README.md, excluded so SwiftPM ignores it.)
        .target(
            name: "GameEngine",
            path: "GameEngine",
            exclude: ["README.md"]
        ),
        // The world around the tables: player, chips, NPCs, progression.
        // May use GameEngine, never UI nor Audio.
        .target(
            name: "GameWorld",
            dependencies: ["GameEngine"],
            path: "GameWorld",
            exclude: ["README.md"]
        ),
        // Cross-cutting sound & haptics. Generic, game-agnostic.
        .target(
            name: "Audio",
            path: "Audio",
            exclude: ["README.md"]
        ),
        // All SwiftUI views. May use everything below it in the graph.
        .target(
            name: "UI",
            dependencies: ["GameWorld", "GameEngine", "Audio"],
            path: "UI",
            exclude: ["README.md"]
        ),
        // Host-side judge of diagnostic traces for the end-to-end bench (D-114).
        // A development tool, outside the app's module graph: nothing above imports
        // it, and it imports nothing above. Foundation only.
        .target(
            name: "TraceCheck",
            path: "Tools/TraceCheck"
        ),
        .executableTarget(
            name: "trace-check",
            dependencies: ["TraceCheck"],
            path: "Tools/trace-check"
        ),
        .testTarget(
            name: "TraceCheckTests",
            dependencies: ["TraceCheck"],
            path: "Tests/TraceCheckTests"
        ),
        // Unit tests for the pure rules engine.
        .testTarget(
            name: "GameEngineTests",
            dependencies: ["GameEngine"],
            path: "Tests/GameEngineTests"
        ),
        // Unit tests for the world layer (session driver).
        .testTarget(
            name: "GameWorldTests",
            dependencies: ["GameWorld", "GameEngine"],
            path: "Tests/GameWorldTests"
        ),
        // Unit tests for the UI layer's pure logic (reducer, announcer text).
        .testTarget(
            name: "UITests",
            dependencies: ["UI", "GameWorld", "GameEngine", "Audio"],
            path: "Tests/UITests"
        ),
        // Unit tests for the audio layer (catalog, engine, VoiceOver policy).
        .testTarget(
            name: "AudioTests",
            dependencies: ["Audio"],
            path: "Tests/AudioTests"
        ),
    ],
    swiftLanguageModes: [.v6]
)
