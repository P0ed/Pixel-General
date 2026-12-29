// swift-tools-version: 6.4

import PackageDescription

let package = Package(
	name: "CORE",
	platforms: [
		.iOS(.v27),
		.macOS(.v27),
	],
	products: [
		.library(name: "CORE", type: .dynamic, targets: ["CORE"]),
	],
	targets: [
		.target(
			name: "CORE",
			path: ".",
			exclude: ["Tests"],
			swiftSettings: [
				.unsafeFlags(["-O"], .when(configuration: .debug)),
			]
		),
		.testTarget(
			name: "CORETests",
			dependencies: ["CORE"],
			path: "Tests"
		),
	]
)
