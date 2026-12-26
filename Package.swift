// swift-tools-version:6.0
import PackageDescription

let package = Package(
  name: "Mochi",
  platforms: [.macOS(.v13)],
  dependencies: [.package(url: "https://github.com/migueldeicaza/SwiftTerm.git", exact: "1.21.0")],
  targets: [.executableTarget(name: "Mochi", dependencies: ["SwiftTerm"], path: "native", swiftSettings: [.swiftLanguageMode(.v5)])]
)
