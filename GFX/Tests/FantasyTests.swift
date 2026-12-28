import Testing
@testable import GFX

struct FantasyTests {
	@Test func footprint() {
		let canvas = Canvas.fantasy
		#expect(canvas.width == 128 && canvas.height == 128)
		#expect(canvas.baseHeight == 64 && canvas.baseTop == 64)
		#expect(canvas.anchor == (0.5, 0.25))
		#expect(canvas.project(Volume.center) == (64, 96))
		let surface = Tiles.surface(on: canvas)
		#expect(surface.occupied?.x == 0...127)
		#expect(surface.occupied?.y == 64...127)
		let grid = Tiles.grid(on: canvas)
		let cursor = Tiles.gridHighlight(on: canvas)
		#expect(cursor.occupied?.y == 65...126)
		for i in cursor.alpha.indices where cursor.alpha[i] != 0 {
			#expect(surface.alpha[i] != 0 && grid.alpha[i] == 0)
		}
	}

	@Test func roster() throws {
		var images = Set<[UInt8]>()
		let renderer = Renderer.fantasy
		#expect(Fantasy.allCases.count == 20)
		for shape in Fantasy.allCases {
			let model = shape.model
			#expect(model.solids.allSatisfy {
				$0.from.x <= $0.to.x && $0.from.y <= $0.to.y && $0.from.z <= $0.to.z &&
					$0.planes.allSatisfy { $0.d.isFinite }
			}, "\(shape)")
			for turn in Turn.allCases {
				let oriented = model.rotated(turn)
				let raster = renderer.rendered(oriented)
				let pixels = raster.bitmap
				let bounds = try #require(pixels.occupied)
				let red = raster.rgba(oriented, team: 0xE44532)
				let blue = raster.rgba(oriented, team: 0x3882FF)
				var recolored = 0, fixedColor = 0
				for i in pixels.alpha.indices where pixels.alpha[i] != 0 {
					let j = i * 4
					if red[j] > blue[j] && red[j + 2] < blue[j + 2] {
						recolored += 1
					} else if red[j] != red[j + 2] && red[j...j + 3] == blue[j...j + 3] {
						fixedColor += 1
					}
				}
				let total = pixels.alpha.count { $0 != 0 }
				#expect(recolored > total / 12 && fixedColor > total / 2, "\(shape) \(turn)")
				#expect(bounds.y.count >= 64, "\(shape) \(turn)")
				#expect(bounds.x.lowerBound > 0 && bounds.x.upperBound < pixels.width - 1, "\(shape) \(turn)")
				#expect(bounds.y.lowerBound > 0 && bounds.y.upperBound < pixels.height - 1, "\(shape) \(turn)")
				#expect(images.insert(pixels.alpha).inserted, "\(shape) \(turn)")
			}
		}
	}

	@Test func terrain() {
		let renderer = Renderer.fantasy
		let footprint = Tiles.surface(on: .fantasy)
		let towns = Tiles.Variant.allCases.map { FantasyTerrain.city(variant: $0) }
		let bridges = Axis.allCases.map { FantasyTerrain.bridge(along: $0) }
		let road = FantasyTerrain.road(Direction.allCases)
		var images = Set<[UInt8]>()
		for (index, model) in (towns + bridges + [road]).enumerated() {
			let raster = renderer.rendered(model)
			#expect(zip(raster.bitmap.alpha, footprint.alpha).allSatisfy { $0 == 0 || $1 > 0 }, "terrain \(index)")
			#expect(images.insert(raster.rgba(model, team: 0)).inserted)
		}
	}
}
