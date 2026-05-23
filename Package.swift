// swift-tools-version: 5.7

import PackageDescription

let package = Package(
    name: "menubar-timers",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .library(name: "TimersCore", targets: ["TimersCore"]),
        .executable(name: "MenuBarTimersApp", targets: ["MenuBarTimersApp"]),
    ],
    targets: [
        .target(
            name: "TimersCore"
        ),
        .executableTarget(
            name: "MenuBarTimersApp",
            dependencies: ["TimersCore"]
        ),
        .testTarget(
            name: "TimersCoreTests",
            dependencies: ["TimersCore"]
        ),
        .testTarget(
            name: "MenuBarTimersAppTests",
            dependencies: ["MenuBarTimersApp"]
        ),
    ]
)
