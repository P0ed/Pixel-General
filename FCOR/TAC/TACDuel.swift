struct Duel {
	let difference: Int

	init(atk: Int, def: Int) {
		difference = min(22, max(-10, atk - def))
	}

	private static func damage(_ roll: Int, _ difference: Int) -> Int {
		if roll > max(3, 25 - difference) { return 4 }
		if roll > max(2, 20 - difference) { return 3 }
		if roll > max(1, 15 - difference) { return 2 }
		return roll > max(0, 9 - difference) ? 1 : 0
	}

	func resolve(hp: UInt8, using d20: inout D20) -> UInt8 {
		var damage = 0
		for _ in 0 ..< (Int(hp) + 2) / 3 {
			damage += Self.damage(d20(), difference)
		}
		return UInt8(damage)
	}

	private static let odds: [[[Double]]] = (-10...22).map { diff in
		var rounds: [[Double]] = [[1]]
		for _ in 1...5 {
			let previous = rounds.last!
			var next = [Double](repeating: 0, count: previous.count + 4)
			for roll in 0..<20 {
				let hit = damage(roll, diff)
				for i in previous.indices { next[i + hit] += previous[i] / 20 }
			}
			rounds.append(next)
		}
		return rounds
	}

	func distribution(hp: Int) -> [Double] {
		Self.odds[difference + 10][(hp + 2) / 3]
	}

	func expected(hp: Int, limit: Int = 20) -> Double {
		let odds = distribution(hp: hp)
		return odds.indices.reduce(0) { $0 + Double(min(limit, $1)) * odds[$1] }
	}
}
