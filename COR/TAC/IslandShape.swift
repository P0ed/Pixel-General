import GameplayKit

struct IslandShape {
	let land: SetXY

	init(_ drawing: String) {
		let rows = drawing.split(separator: "\n", omittingEmptySubsequences: false)
		precondition(rows.count == 16)
		var land = SetXY.empty
		for (y, row) in rows.reversed().enumerated() {
			precondition(row.count == 16)
			for (x, symbol) in row.enumerated() {
				switch symbol {
				case "L": land[XY(x, y)] = true
				case "W": break
				default: preconditionFailure("Expected L or W in island shape")
				}
			}
		}
		self.land = land
	}

	static func pick(for type: MapType, seed: Int) -> Self? {
		let shapes: [String]
		switch type {
		case .land: return nil
		case .island, .fourIslands: shapes = single
		case .twoIslands: shapes = double
		}
		var d20 = D20(seed: seed)
		return Self(shapes[Int.random(in: shapes.indices, using: &d20)])
	}

	func coastline(size: Int, seed: Int) -> SetXY {
		var d20 = D20(seed: seed)
		let noise = GKNoiseMap.meander(size: .init(repeating: Int32(size)), seed: Int32(truncatingIfNeeded: d20.next()))
		let scale = 16 / Float(size)
		var coast = SetXY.empty
		for y in 0 ..< size {
			for x in 0 ..< size {
				let xy = XY(x, y)
				let coverage = landCoverage(x: (Float(x) + 0.5) * scale - 0.5, y: (Float(y) + 0.5) * scale - 0.5)
				let relief = max(-0.35, min(0.35, noise.value(at: xy.simd) * 0.45))
				coast[xy] = coverage > 0.5 + relief
			}
		}
		return coast
	}

	private func landCoverage(x: Float, y: Float) -> Float {
		let column = Int(floor(x)), row = Int(floor(y))
		let dx = x - Float(column), dy = y - Float(row)
		func rowCoverage(_ row: Int) -> Float {
			(land[XY(column, row)] ? 1 - dx : 0) + (land[XY(column + 1, row)] ? dx : 0)
		}
		return (1 - dy) * rowCoverage(row) + dy * rowCoverage(row + 1)
	}

	static let single = [
		"""
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWLLLWW
		WWLLLWLLLWLLLLLW
		WLLLLLLLLLLLLLLW
		WWLLLLLLWWWLLLWW
		WWWLLLLLLWWWWWWW
		WWWWLLLLLLWWWWWW
		WWWLLLLLLLWWWWWW
		WWWWLLLLWWWWWWWW
		WWWLLLLLLWWWWWWW
		WWLLLLLLWWWLLLWW
		WWLLLLLWWWLLLLLW
		WLLLLLWWWWLLLLLW
		WLLLLLLLLLLLLLWW
		WWLLWWLLLLLWWWWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWLLLWWWWWWWLLWW
		WLLLLLLLLLLLLLLW
		WWLLLLLLLLLLLLLW
		WWLLLLWWWWWLLLWW
		WWWLLWWWWWWWWWWW
		WWWLLLWWWWLLLWWW
		WWWLLLWWWLLLLLWW
		WWLLLLWWWWLLLWWW
		WWLLLLLWWWWLLWWW
		WWLLLLLLLWWWWWWW
		WLLLLLLLLLLLLLWW
		WLLLLLLLLLLLLLLW
		WLLLLLWWWWLLLLLW
		WWLLLWWWWWWWLLWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWWWLLWWWWWWWWWW
		WWWLLLLLWWWLLLWW
		WWWLLLLLLLLLLLWW
		WWWWWLLLLLLLLWWW
		WWWLLLLLLLLLWWWW
		WWLLLLLLLLLWWWWW
		WWLLLLLWLLLLWWWW
		WWWWWWWWWLLLWWWW
		WWWLLWWWLLLLLWWW
		WWLLLLLLLLLLLLWW
		WLLLLLLLLLLLLWWW
		WLLLLLWWLLLLLLWW
		WWLLLWWWWWLLLWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWLLLWWWWWWWWWWW
		WLLLLLWWWWLLLLLW
		WLLLLLLLLLLLLLWW
		WWLLLLLLLLLLLLWW
		WWWLLLLWWLLLLLWW
		WWWLLLWWWWLLLWWW
		WWLLLLWWWWLLLLWW
		WWLLLLWWWWWLLLWW
		WWLLLWWWWLLLLLWW
		WWLLLLWWWWLLLLWW
		WLLLLLLWWWLLLLWW
		WWLLLLLLWWWLLLLW
		WWLLLWWWWWWLLLWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		""",
	]

	static let double = [
		"""
		WWWWWWWWWWWWWWWW
		WWLLLLWWWWWLLLWW
		WLLLLLLLLLLLLLLW
		WLLLLLLLLLLLLLLW
		WWLLLLLLLLLLLWWW
		WWWLLLLLLWWWWWWW
		WWWWWLLLWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWLLLLWWWW
		WWWWWLLLLLLLLWWW
		WWLLLLLLLLLLLLWW
		WLLLLLLLLLLLLLLW
		WLLLLLLLWWLLLLLW
		WWLLLWWWWWWWLLWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWLLLWWWWWWLLLWW
		WLLLLLWWWLLLLLLW
		WLLLLLLLLLLLLLLW
		WWLLLLLLLLLLLLWW
		WWWLLLLLLLLLWWWW
		WWWLLLWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWLLLWWW
		WWWWWWWLLLLLLLWW
		WWWLLLLLLLLLLLWW
		WLLLLLLLLLLLLLLW
		WLLLLLLLLWWLLLLW
		WWLLLLWWWWWWLLWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWLLLLWWWWWWLLWW
		WLLLLLLLWWLLLLLW
		WLLLLLLLLLLLLLLW
		WWWLLLLLLLLLLLLW
		WWWWWWWLLLLLLLWW
		WWWWWWWWWWLLLWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWLLLWWWWWWWWWW
		WWLLLLLLLWWWWWWW
		WWLLLLLLLLLLWWWW
		WLLLLLLLLLLLLLLW
		WLLLLLLLLLLLLLLW
		WWLLLWWWWWWLLLWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWLLWWWWWWWLLLWW
		WLLLLWWWWLLLLLLW
		WLLLLLLLWLLLLLLW
		WWLLLLLLLLLLLLWW
		WWLLLLLLLLLLLWWW
		WWWLLLWWWLLLWWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWLLLWWWLLLWWW
		WWWLLLLLLLLLLWWW
		WWLLLLLLLLLLLLLW
		WLLLLLLLLLLLLLLW
		WLLLLLWWWWLLLLLW
		WWLLLWWWWWWWLLWW
		WWWWWWWWWWWWWWWW
		""",
	]
}
