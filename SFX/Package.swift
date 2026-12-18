// swift-tools-version: 6.4

import PackageDescription

let package = Package(
	name: "SFX",
	platforms: [
		.iOS(.v27),
		.macOS(.v27),
	],
	products: [
		.library(name: "SFX", type: .dynamic, targets: ["SFX"]),
	],
	targets: [
		.target(
			name: "SFX",
			path: ".",
			exclude: ["Tests"]
		),
		.testTarget(
			name: "SFXTests",
			dependencies: ["SFX"],
			path: "Tests"
		),
	]
)
