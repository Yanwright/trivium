// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Trivium",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Trivium", targets: ["Trivium"])],
    targets: [
        // 纯逻辑：规则、选哪个浏览器、防止来回转、存取。只用 Foundation，可单测。
        .target(name: "RouterCore"),
        // 界面和它背后的状态。系统的事（查应用、改默认浏览器）都经过 SystemSide 协议，测试和出图时换成假的。
        .target(name: "RouterUI", dependencies: ["RouterCore"]),
        // Mac 外壳：收链接事件、认来源、打开浏览器、窗口。
        .executableTarget(
            name: "Trivium",
            dependencies: ["RouterCore", "RouterUI"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(name: "RouterCoreTests", dependencies: ["RouterCore"]),
        .testTarget(name: "RouterUITests", dependencies: ["RouterUI"]),
    ]
)
