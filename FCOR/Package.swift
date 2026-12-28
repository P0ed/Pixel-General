// swift-tools-version: 6.4

import PackageDescription

let package = Package(
	name: "FCOR",
	platforms: [
		.iOS(.v27),
		.macOS(.v27),
	],
	products: [
		.library(name: "FCOR", type: .dynamic, targets: ["FCOR"]),
	],
	targets: [
		.target(
			name: "FCOR",
			path: ".",
			exclude: ["Tests"],
			swiftSettings: [
				.unsafeFlags(["-O"], .when(configuration: .debug)),
			]
		),
		.testTarget(
			name: "FCORTests",
			dependencies: ["FCOR"],
			path: "Tests"
		),
	]
)
