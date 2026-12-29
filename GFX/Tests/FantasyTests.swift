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

	@Test(arguments: 0...2)
	func elevation(_ level: Int) {
		let canvas = Canvas.fantasy
		let slab = Tiles.base(elevation: level)
		let top = Volume.center + V3(0,0,slab.bounds.to.z)
		#expect(canvas.project(top) == (64, Float(96 - 8 * level)))
		let renderer = Renderer.tile.on(canvas)
		let fill = renderer.fill(slab)
		let grid = renderer.edges(slab)
		#expect(fill.occupied?.y == (64 - 8 * level)...127)
		#expect(grid.occupied?.y == fill.occupied?.y)
		#expect(zip(grid.alpha, fill.alpha).allSatisfy { $0 <= $1 })
	}

	@Test func roadsStayInsideFootprint() {
		let footprint = Tiles.surface(on: .fantasy)
		for mask in 1...15 {
			let directions = Direction.allCases.filter { mask & (1 << $0.rawValue) != 0 }
			let road = Renderer.fantasy.render(FantasyTerrain.road(directions))
			#expect(zip(road.alpha, footprint.alpha).allSatisfy { $0 <= $1 })
		}
	}

	@Test func cities() throws {
		let road = FantasyTerrain.road(Direction.allCases)
		let pavement = Renderer.fantasy.render(road)
		var images = Set<[UInt8]>()
		for variant in Tiles.Variant.allCases {
			let model = FantasyTerrain.city(variant: variant)
			let raster = Renderer.fantasy.rendered(model)
			try checkArtwork(raster.bitmap)
			#expect(images.insert(raster.rgba(model, team: 0)).inserted)
			let bounds = try #require(raster.bitmap.occupied)
			#expect(bounds.y.lowerBound < Canvas.fantasy.baseTop)
			#expect(zip(pavement.alpha, raster.bitmap.alpha).allSatisfy { $0 <= $1 })
			for y in 94...97 {
				for x in 61...66 {
					let id = raster.ids[raster.bitmap.index(x: x, y: y)]
					#expect(road.solids.indices.contains(Int(id)), "Visible crossroads in \(variant)")
				}
			}
		}
	}

	@Test(arguments: Axis.allCases)
	func bridges(_ axis: Axis) throws {
		let model = FantasyTerrain.bridge(along: axis)
		let raster = Renderer.fantasy.rendered(model)
		try checkArtwork(raster.bitmap, insideFootprint: true)
		let bounds = model.bounds
		#expect(bounds.from.x >= 0 && bounds.from.y >= 0)
		#expect(bounds.to.x <= Volume.footprint && bounds.to.y <= Volume.footprint)
		let center = Volume.center
		func point(_ along: Float, _ across: Float, _ z: Float) -> V3 {
			center + (axis == .x ? V3(along, across, z) : V3(across, along, z))
		}
		let deck: Float = 1.15
		for offset: Float in [-18,-12,0,12,18] {
			for side: Float in [-2,0,2] {
				let floor = point(offset, side, deck)
				#expect(model.solids.contains { $0.contains(floor) })
				#expect(!model.solids.contains { $0.contains(floor + V3(0,0,0.1)) })
			}
		}
		for sign: Float in [-1,1] {
			for side: Float in [-2,0,2] {
				#expect(model.solids.contains { $0.contains(point(sign * 22, side, 0.2)) })
				#expect(model.solids.contains { $0.contains(point(sign * 23, side, 0.05)) })
			}
		}
	}

	@Test(arguments: Axis.allCases)
	func bridgeJoinsRoadTilesExactly(axis: Axis) {
		let directions: [Direction] = axis == .x ? [.xMinus, .xPlus] : [.yPlus, .yMinus]
		let roadModel = FantasyTerrain.road(directions)
		let bridgeModel = FantasyTerrain.bridge(along: axis)
		let road = Renderer.fantasy.render(roadModel)
		let substrate = Renderer.fantasy.render(Model(Array(bridgeModel.solids.prefix(roadModel.solids.count))))
		#expect(road.alpha == substrate.alpha)
		#expect(road.gray == substrate.gray)

		let expected = joined([road, road, road], along: axis)
		let roadJoin = joined([road, substrate, road], along: axis)
		#expect(roadJoin.alpha == expected.alpha)
		#expect(roadJoin.gray == expected.gray)
		let actual = joined([road, Renderer.fantasy.render(bridgeModel), road], along: axis)
		for i in expected.alpha.indices where expected.alpha[i] > 0 {
			#expect(actual.alpha[i] == 255, "the road–bridge joins must not expose holes")
		}
	}

	private func joined(_ tiles: [Bitmap], along axis: Axis) -> Bitmap {
		let canvas = Canvas.fantasy
		var result = Bitmap(width: canvas.width * 2, height: canvas.height + canvas.baseHeight)
		for (index, tile) in tiles.enumerated() {
			let originX = (axis == .x ? index : 2 - index) * canvas.width / 2
			let originY = index * canvas.baseHeight / 2
			for y in 0..<tile.height {
				for x in 0..<tile.width where tile[x, y].alpha > 0 {
					result[originX + x, originY + y] = tile[x, y]
				}
			}
		}
		return result
	}

	private func checkArtwork(_ pixels: Bitmap, insideFootprint: Bool = false) throws {
		let bounds = try #require(pixels.occupied)
		#expect(bounds.x.lowerBound > 0 && bounds.x.upperBound < pixels.width - 1)
		#expect(bounds.y.lowerBound > 0 && bounds.y.upperBound < pixels.height - 1)
		let footprint = Tiles.surface(on: .fantasy)
		if insideFootprint {
			#expect(zip(pixels.alpha, footprint.alpha).allSatisfy { $0 <= $1 })
		} else {
			#expect(zip(pixels.alpha, footprint.alpha).contains { $0 > $1 })
		}
	}
}
