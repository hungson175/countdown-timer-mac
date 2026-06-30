// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CountdownTimer",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "CountdownTimer",
            targets: ["CountdownTimer"]
        )
    ],
    targets: [
        .executableTarget(
            name: "CountdownTimer",
            path: ".",
            sources: [
                "CountdownTimerApp.swift",
                "ContentView.swift",
                "TimerManager.swift",
                "TimeInputParser.swift",
                "TimerPersistence.swift"
            ],
            resources: [.process("Assets.xcassets")]
        )
    ]
)
