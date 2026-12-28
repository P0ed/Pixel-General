import Testing
import GFX

struct FantasyTests {
	@Test func roster() throws {
		var images = Set<[UInt8]>()
		#expect(Fantasy.allCases.count == 10)
		for shape in Fantasy.allCases {
			let model = shape.model
			for turn in Turn.allCases {
				let pixels = Renderer.unit.render(model.rotated(turn))
				let bounds = try #require(pixels.occupied)
				#expect(bounds.x.lowerBound > 0 && bounds.x.upperBound < pixels.width - 1, "\(shape) \(turn)")
				#expect(bounds.y.lowerBound > 0 && bounds.y.upperBound < pixels.height - 1, "\(shape) \(turn)")
				#expect(images.insert(pixels.alpha).inserted, "\(shape) \(turn)")
			}
		}
	}
}
