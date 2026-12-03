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

	static func pick(seed: Int) -> Self {
		var d20 = D20(seed: seed)
		return Self(drawings[Int.random(in: drawings.indices, using: &d20)])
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

	static let drawings = [
		"""
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWLLLLLWWWWWWW
		WWLLLLLLWWWWWWWW
		WWWLLLLWWWWWWWWW
		WWLLLLLLLLWWWWWW
		WWWWLLLLLLLLWWWW
		WWWWLLLLLLLLLWWW
		WWWWWLLLLLLLLWWW
		WWWWWLLLLLLLLLWW
		WWWWWWLLLLLLLLWW
		WWWWWWLLLLLLLWWW
		WWWWWWLLLLLLWWWW
		WWWWWWWLLLLWWWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWLLWLLLWLLLLWW
		WWLLLLLLLLLLLLLW
		WWLLLLLLWWWLLLLW
		WWWLLLLWWWWWLLWW
		WWLLLLLLLLWWWWWW
		WWWLLLLLLLLLWWWW
		WWWWLLLLLLLWWWWW
		WWWLLLLLLWWWWWWW
		WWLLLLLLWWWLLLWW
		WWLLLLLWWWLLLLWW
		WLLLLLLWWWWLLLWW
		WWLLLLLLLLLLLLWW
		WWWWWWLLLLLWWWWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWLLWWLWWWWWLLWW
		WLLLWLLLLLLLLLLW
		WWLLLLWLLWLLLLLW
		WWLLLLWWWWLLLLWW
		WWWLLLWWWLWWWWWW
		WWWLLLLWWLLLWWWW
		WWWWLLLWWLLLLWWW
		WWLWWLWWWWLLLWWW
		WWLLWLLWWWWLLWWW
		WWWLLLLLLWWWWWWW
		WLWWLLLLLLLLWLWW
		WLLWLLLLLLLLLLLW
		WLLLLLWLLWLLLLWW
		WWLLLWWLWWWLWWLW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWLLLLWWWLLWWW
		WWWLLLLLLWLLLLWW
		WWWWLLLLLLLLLWWW
		WWWLLLLLLLLLLWWW
		WWLLLLLLLLLLLWWW
		WWLLLLLWWWLLWWWW
		WWWWWWWWWLLLLWWW
		WWWLLWWWLLLLLWWW
		WWLLLLLLLLLLLLWW
		WWLLLLLLLLLLLWWW
		WWLLLLWWLLLLLLWW
		WWWLLWWWWWLLLWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		""",
		"""
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWLLLWWWWWWWWWW
		WWLLLLLLLLLLLLWW
		WWWWLWWWLLLLLLWW
		WWWLLLWWWLLLLLWW
		WWWLLLWWWWWLWWWW
		WWLLLLWWWWLLLLWW
		WWLLLLWWWWWLLLWW
		WWWLLWWWWLLLLLWW
		WWWWWLWWWWLLLLWW
		WWLLLLLWWWLLLLWW
		WWLLLLLLWWWWWWWW
		WWWLLLLWWWWWWWWW
		WWWWWWWWWWWWWWWW
		WWWWWWWWWWWWWWWW
		""",
	]
}
