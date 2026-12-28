// swift-tools-version: 6.0
import PackageDescription

// 「分流 / Fenliu」是临时名。定名以后要改的：这里的产品名和目标名、Resources/Info.plist、scripts/ 里的 APP_NAME、Strings.swift 的 appName。
let package = Package(
    name: "Fenliu",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Fenliu", targets: ["Fenliu"])],
    targets: [
        // 纯逻辑：规则、选哪个浏览器、防止来回转、存取。只用 Foundation，可单测。
        .target(name: "RouterCore"),
        // 界面和它背后的状态。系统的事（查应用、改默认浏览器）都经过 SystemSide 协议，测试和出图时换成假的。
        .target(name: "RouterUI", dependencies: ["RouterCore"]),
        // Mac 外壳：收链接事件、认来源、打开浏览器、窗口。
        .executableTarget(
            name: "Fenliu",
            dependencies: ["RouterCore", "RouterUI"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(name: "RouterCoreTests", dependencies: ["RouterCore"]),
        .testTarget(name: "RouterUITests", dependencies: ["RouterUI"]),
    ]
)
