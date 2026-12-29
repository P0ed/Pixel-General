public extension TACState {

	init(new scenario: Scenario) {
		precondition(scenario.valid)
		let players = scenario.players.filter { $0.alive }
		let seats = players.map(\.id)
		var map = BattleMap<Terrain>(zero: .field)
		let homes = map.generate(scenario: scenario)
		let cities = Self.cities(
			seats: seats, centers: homes, map: map
		)
		let units = scenario.startingUnits

		self.init(
			map: map,
			players: players,
			cities: cities,
			units: units,
			homes: Dictionary(zip(seats, homes), uniquingKeysWith: { first, _ in first })
		)
		d20 = D20(seed: scenario.seed)
	}

	private static func cities(
		seats: [PlayerID],
		centers: [XY],
		map: borrowing BattleMap<Terrain>
	) -> [(XY, PlayerID)] {
		guard !seats.isEmpty else { return [] }
		let footprints = map.cityFootprints
		let tileCount = footprints.reduce(0) { $0 + $1.count }
		var quotas = seats.indices.map { ($0 + 1) * tileCount / seats.count - $0 * tileCount / seats.count }

		let distances = footprints.map { city in
			centers.map { center in
				city.map { $0.manhattanDistance(to: center) }.min()!
			}
		}
		var pairs: [(d: Int, p: Int, c: Int)] = []
		for c in footprints.indices {
			for p in seats.indices {
				pairs.append((distances[c][p], p, c))
			}
		}
		pairs.sort { a, b in (a.d, a.p, a.c) < (b.d, b.p, b.c) }

		var owners = [Int?](repeating: nil, count: footprints.count)
		for (p, home) in centers.enumerated() {
			if let c = footprints.firstIndex(where: { $0.contains(home) }) {
				owners[c] = p
				quotas[p] -= footprints[c].count
			}
		}
		for (_, p, c) in pairs where owners[c] == nil && quotas[p] >= footprints[c].count {
			owners[c] = p
			quotas[p] -= footprints[c].count
		}
		for c in footprints.indices where owners[c] == nil {
			let p = seats.indices.min { a, b in
				(-quotas[a], distances[c][a], a) < (-quotas[b], distances[c][b], b)
			}!
			owners[c] = p
			quotas[p] -= footprints[c].count
		}
		return footprints.indices.flatMap { c in
			footprints[c].map { ($0, seats[owners[c]!]) }
		}.sorted { a, b in
			(a.0.y, a.0.x) < (b.0.y, b.0.x)
		}
	}
}
