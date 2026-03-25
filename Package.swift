// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PasteClone",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "PasteClone",
            path: "Sources/PasteClone"
        ),
    ]
)
