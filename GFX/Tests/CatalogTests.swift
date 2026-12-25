import Testing
@testable import GFX

struct CatalogTests {

	@Test(arguments: Catalog.all.map(\.name))
	func everyModelDrawsInsideItsCanvas(name: String) {
		let entry = Catalog.all.first { $0.name == name }!
		let bitmap = entry.renderer.render(entry.model)
		let occupied = bitmap.occupied

		#expect(occupied != nil, "\(name) renders nothing")
		#expect(occupied!.x.lowerBound >= 0 && occupied!.x.upperBound < bitmap.width)
		#expect(occupied!.y.lowerBound >= 0 && occupied!.y.upperBound < bitmap.height)
	}

	@Test(arguments: Units.Shape.allCases)
	func unitsStayWithinReachOfTheirTile(shape: Units.Shape) {
		for model in [shape.model, shape.model.mirrored()] {
			let occupied = Renderer.unit.render(model).occupied!

			#expect(occupied.y.upperBound <= 71, "\(shape) stays on the tile")
			// Wings and hulls run longer than a ground vehicle, as the hand-drawn ones did.
			#expect(occupied.x.count <= (shape.flies ? 72 : 66), "\(shape) is no wider than a tile in either facing")
		}
	}

	@Test func groundUnitsStandOnTheBaseDiamondAndAircraftHoverOverIt() {
		for shape in Units.Shape.allCases {
			let occupied = Renderer.unit.render(shape.model).occupied!

			if shape.flies {
				#expect(occupied.y.upperBound < 48, "\(shape) is clear of the ground")
			} else {
				#expect(occupied.y.upperBound >= 48, "\(shape) sits on the ground")
			}
		}
	}

	@Test func uavWingsExposeEqualTopAreasInBothFacings() {
		for model in [Aircraft.mq9, Aircraft.mq9.mirrored()] {
			// The main wings sit flush with the top of the fuselage.
			let wings = model.solids.indices.filter {
				model.solids[$0].tone == Aircraft.Tone.wing && model.solids[$0].to.z == Aircraft.altitude + 7.5
			}
			let raster = Renderer.unit.raster(model)
			let areas = wings.map { wing in
				raster.ids.indices.count { raster.ids[$0] == Int32(wing) && raster.faces[$0] == 0 }
			}
			#expect(areas.count == 2)
			#expect(areas.allSatisfy { $0 > 0 })
			#expect(Set(areas).count == 1, "both wings expose the same number of top-face pixels")
		}
	}

	@Test func citiesAndAirfieldsStayInsideTheTileFootprint() {
		let footprint = Renderer.tile.fill(Tiles.footprint)
		for entry in Catalog.settlements where entry.renderer.outline == .building {
			let bitmap = entry.renderer.render(entry.model)
			#expect(zip(bitmap.alpha, footprint.alpha).allSatisfy { $0 == 0 || $1 > 0 }, "\(entry.name) fits inside the tile footprint")
		}
	}

	@Test(arguments: Tiles.Variant.allCases)
	func cityHasVisibleCrossroads(variant: Tiles.Variant) {
		let city = Settlements.city(variant: variant)
		#expect(city.lines.isEmpty)
		expectVisibleRoad(city, along: .x)
		expectVisibleRoad(city, along: .y)
	}

	@Test(arguments: Turn.allCases)
	func portFacesOpenWater(turn: Turn) {
		let water = Renderer.tile.fill(Settlements.portWater.rotated(turn))
		let port = Renderer.building.render(Settlements.port.rotated(turn))
		let footprint = Renderer.tile.fill(Tiles.footprint)
		#expect(zip(port.alpha, footprint.alpha).allSatisfy { $0 == 0 || $1 > 0 })
		#expect(zip(water.alpha, footprint.alpha).allSatisfy { $0 == 0 || $1 > 0 })
		func sample(_ x: Float, _ y: Float) -> (water: UInt8, port: UInt8) {
			let p = Volume.center + turn.apply(V3(x, y, 0) - Volume.center)
			let pixel = Canvas.tile.project(p)
			let i = Int(pixel.x), j = Int(pixel.y)
			return (water[i, j].alpha, port[i, j].alpha)
		}
		for y in 7...46 {
			let channel = sample(21, Float(y))
			#expect(channel.water == 255)
			#expect(channel.port == 0)
		}
		#expect(sample(21, 1).water == 0)
		for x: Float in [12, 30] {
			let quay = sample(x, 20)
			#expect(quay.water == 0)
			#expect(quay.port == 255)
		}
		for x: Float in [19, 23, 27] {
			let mouth = sample(x, 46)
			#expect(mouth.water == 255)
			#expect(mouth.port == 0)
		}
	}

	@Test func airfieldKeepsItsDashedRunwayCenterline() {
		let airfield = Settlements.airfield
		let bitmap = Renderer.building.render(airfield)
		#expect(airfield.lines.contains { line in
			line.dash != nil && line.tone > Roads.Tone.bed && bitmap.gray.contains(line.tone)
		})
	}

	@Test func fortVariantsHaveDistinctArtwork() {
		let trenches = Tiles.Variant.allCases.map { Renderer.decal.render(Settlements.fort(variant: $0)) }
		#expect(Set(trenches.map(\.rgba)).count == trenches.count)
	}

	@Test(arguments: Tiles.Variant.allCases)
	func trenchExitsMatchLayout(variant: Tiles.Variant) {
		let exits: [Direction: Int] = switch variant {
		case .first: [.yMinus: 5, .xMinus: 5]
		case .second: [.xMinus: 6, .xPlus: 6, .yPlus: 5]
		case .third: [.yMinus: 5, .yPlus: 5]
		case .fourth: [.xMinus: 5, .xPlus: 5, .yPlus: 5]
		}
		let model = Settlements.fort(variant: variant)
		let bitmap = Renderer.decal.render(model)
		let canvas = Canvas.tile
		let side = Volume.footprint
		for direction in Direction.allCases {
			let alongX = direction.axis == .x
			var sampled: Set<Int> = []
			for y in 0 ..< canvas.height {
				for x in 0 ..< canvas.width {
					let ray = canvas.origin(x: x, y: y)
					let along = (alongX ? ray.x : ray.y) - ray.z
					let across = (alongX ? ray.y : ray.x) - ray.z
					let fromEnd = direction == .xPlus || direction == .yPlus ? side - along : along
					guard (1 ..< 3).contains(fromEnd), (0 ..< side).contains(across) else { continue }
					let cell = Int(across * 11 / side)
					let center = (Float(cell) + 0.5) * side / 11
					guard abs(across - center) < 0.6 else { continue }
					let pixel = bitmap[x, y]
					#expect(pixel.alpha == (exits[direction] == cell ? 255 : 0))
					if exits[direction] == cell { #expect(pixel.gray == 99) }
					sampled.insert(cell)
				}
			}
			#expect(sampled == Set(0..<11))
		}
	}

	private func expectVisibleRoad(_ model: Model, along axis: Axis) {
		let raster = Renderer.building.raster(model)
		let roadIDs = model.solids.indices.filter { model.solids[$0].to.z == 0 }.map { Int32($0) }
		let half = Volume.footprint / 2
		let samples = 32
		for step in 1 ..< samples {
			let offset = Volume.footprint * Float(step) / Float(samples)
			let point = axis == .x ? V3(offset, half, 0) : V3(half, offset, 0)
			let pixel = Canvas.tile.project(point)
			let id = raster.ids[raster.bitmap.index(x: Int(pixel.x), y: Int(pixel.y))]
			#expect(roadIDs.contains(id), "the road stays visible beneath the projected roofs")
		}
	}

	@Test func imagesCarryTheRenderedPixels() {
		let bitmap = Renderer.unit.render(Units.manKat1)
		let image = bitmap.cgImage

		#expect(image?.width == 96)
		#expect(image?.height == 72)
		#expect(bitmap.png != nil)
	}
}
