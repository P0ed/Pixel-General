import Testing
import GFX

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
		let renderer = Renderer.unit.on(.fantasy)
		#expect(Fantasy.allCases.count == 20)
		for shape in Fantasy.allCases {
			let model = shape.model
			#expect(model.solids.allSatisfy {
				$0.from.x <= $0.to.x && $0.from.y <= $0.to.y && $0.from.z <= $0.to.z
			}, "\(shape)")
			for turn in Turn.allCases {
				let pixels = renderer.render(model.rotated(turn))
				let bounds = try #require(pixels.occupied)
				#expect(bounds.x.lowerBound > 0 && bounds.x.upperBound < pixels.width - 1, "\(shape) \(turn)")
				#expect(bounds.y.lowerBound > 0 && bounds.y.upperBound < pixels.height - 1, "\(shape) \(turn)")
				#expect(images.insert(pixels.alpha).inserted, "\(shape) \(turn)")
			}
		}
	}
}
