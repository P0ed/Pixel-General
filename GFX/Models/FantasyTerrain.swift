public enum FantasyTerrain {
	public static func road(_ directions: [Direction]) -> Model {
		var paving = Roads.road(directions)
		for i in paving.solids.indices {
			paving.solids[i].material = .matte(0x8B705A)
		}
		let stones: [Material] = [.matte(0xC6AA86), .matte(0xB69975), .matte(0xD5B990)]
		var arm = Sculpture(scale: 1)
		for i in 0..<7 {
			for side: Float in [-1,1] {
				let color = stones[(i + (side < 0 ? 1 : 0)) % stones.count]
				arm.block(color, V3(4.5 + 2.87 * Float(i),side * 1.4,0.07), V3(2.56,2.52,0.14))
			}
		}
		var model = paving
		model.add(box(length: 5.4, width: 5.4, z: 0...0.14, tone: 255).painted(stones[0]))
		for direction in directions {
			let turn: Turn = switch direction {
			case .xPlus: .none
			case .xMinus: .half
			case .yPlus: .left
			case .yMinus: .right
			}
			model = model + arm.model.rotated(turn)
		}
		for i in model.solids.indices { model.solids[i].outline = .connectedDecal(inset: 0.5) }
		return model
	}

	public static func bridge(along axis: Axis) -> Model {
		let length: Float = 39.2
		var bridge = Sculpture(model: road([.xMinus,.xPlus]), scale: 1)
		let deck: Float = 1.15
		let near = Volume.center.y - Roads.width / 2
		let far = Volume.center.y + Roads.width / 2
		let inner: Float = 18
		bridge.model.add(Solid.wedge(
			from: V3(0.5, near, 0), to: V3(Volume.center.x - inner, far, deck), rising: .xPlus
		).painted(.wood))
		bridge.model.add(Solid.wedge(
			from: V3(Volume.center.x + inner, near, 0), to: V3(Volume.footprint - 0.5, far, deck), rising: .xMinus
		).painted(.wood))
		for i in -6...6 {
			let x = Float(i) * 3
			let beam: Material = i.isMultiple(of: 2) ? .wood : .matte(0xA1633B)
			bridge.block(beam, V3(x,0,0.5), V3(2.8,10,1.3))
		}
		for s: Float in [-1,1] {
			let y = s * 4.65
			bridge.block(.bark, V3(0,y,-0.5), V3(length,1.42,3.2))
			bridge.block(.wood, V3(0,y,3.27), V3(length - 2.2,1.23,1.05))
			for x: Float in [-17,-6,6,17] {
				bridge.block(.leather, V3(x,y,0.36), V3(2.44,2.44,8))
				bridge.block(.iron, V3(x,y,3.8), V3(2.76,2.76,1.48))
				bridge.block(.linen, V3(x,y,4.87), V3(2.36,2.36,0.69))
			}
		}
		return axis == .x ? bridge.model : bridge.model.rotated(.right)
	}

	public static func city(variant: Tiles.Variant) -> Model {
		var town = Sculpture(model: road(Direction.allCases), scale: 1.36)
		let slate = Material.matte(0x626383)
		let clay = Material.matte(0xC9613C)
		town.offset = V3(-10,-10,0)
		switch variant {
		case .first, .third: town.watchtower(spire: variant == .first)
		case .second: town.cottage(roof: clay)
		case .fourth: town.cottage(roof: slate)
		}
		town.offset = V3(-10.5,10.5,0)
		switch variant {
		case .first: town.cottage(roof: clay)
		case .second, .third: town.watchtower(spire: variant == .third)
		case .fourth: town.cottage(roof: slate)
		}
		town.offset = V3(10.5,-10.5,0)
		switch variant {
		case .first, .third: town.cottage(roof: clay)
		case .second: town.cottage(roof: slate)
		case .fourth: town.watchtower(spire: true)
		}
		town.scale = 1.15
		town.offset = V3(13,13,0)
		town.cottage(roof: variant == .fourth ? slate : clay)
		return town.model
	}
}

private extension Sculpture {
	mutating func watchtower(spire: Bool) {
		let stone = Material.matte(0xC5B7A1)
		block(.iron, V3(0,0,0.8), V3(9.4,9.4,1.6))
		block(stone, V3(0,0,5), V3(7.7,7.7,8.5))
		block(.boot, V3(0,0,8.5), V3(8.7,8.7,1.2))
		block(stone, V3(0,0,9.7), V3(9.45,9.45,1.46))
		for s: Float in [-1,1] {
			block(.ink, V3(4,s * 1.6,5.3), V3(0.65,1.1,2.84))
			block(.ink, V3(s * 1.6,4,5.3), V3(1.1,0.65,2.84))
			if !spire {
				for i: Float in [-3.6,0,3.6] {
					block(stone, V3(s * 3.6,i,11.4), V3(2.22,2.22,2.4))
				}
				block(stone, V3(0,s * 3.6,11.4), V3(2.22,2.22,2.4))
			}
		}
		if spire {
			layer(.matte(0x555880), V3(0,0,10.4), V3(0,0,14.4), 5.14, 0)
			oval(.gold, V3(0,0,14.4), V3(0.8,0.8,1))
		}
	}

	mutating func cottage(roof: Material) {
		block(.linen, V3(0,0,2.56), V3(10,8,5.12))
		block(.bark, V3(0,0,0.6), V3(10.42,8.42,1.2))
		block(.boot, V3(-1,4,2), V3(2.64,0.62,4))
		block(.boot, V3(5,0,2.8), V3(0.5,3.1,2.9))
		block(.ember, V3(5.3,0,2.8), V3(0.25,1.78,1.7))
		for s: Float in [-1,1] {
			block(.bark, V3(s * 4.64,3.9,2.58), V3(1,1,5.16))
		}
		let ridge = Volume.center + offset * scale
		model.add(Solid.gable(
			from: ridge + V3(-6,-5,4.8) * scale,
			to: ridge + V3(6,5,9) * scale,
			ridge: .x
		).painted(roof))
		block(.bark, V3(0,0,9), V3(12.5,1.28,1))
		block(.iron, V3(-2,1.66,8), V3(2,2,4.5))
	}
}
