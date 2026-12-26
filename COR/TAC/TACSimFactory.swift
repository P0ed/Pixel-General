public extension TACState {

	init(new scenario: Scenario) {
		self.init(new: scenario, on: nil)
	}

	internal init(new scenario: Scenario, on authored: ScenarioMap?) {
		let players = scenario.players.filter { $0.alive }
		let countries = players.map(\.country)
		var map: Map<64, Terrain>
		let homes: [XY]
		if let authored {
			map = authored.terrain
			homes = authored.starts
		} else {
			map = Map(zero: .field)
			homes = map.generate(scenario: scenario)
		}
		let cities = Self.cities(
			countries: countries, defending: scenario.objective.defender, centers: homes, reservePorts: authored == nil, map: map
		)
		let units = scenario.startingUnits.mapInPlace { $0.reset() }

		self.init(
			map: map,
			players: players,
			cities: cities,
			units: units,
			homes: Dictionary(zip(countries, homes), uniquingKeysWith: { first, _ in first }),
			requirePassableTerrain: authored != nil
		)
		self.objective = scenario.objective
	}

	/// Assign whole city footprints by spawn distance under per-seat quotas
	/// measured in city tiles. Defending seats get double weight.
	private static func cities(
		countries: [Country],
		defending: Team?,
		centers: [XY],
		reservePorts: Bool,
		map: borrowing Map<64, Terrain>
	) -> [(XY, Country)] {
		guard !countries.isEmpty else { return [] }
		let footprints = map.cityFootprints
		let tileCount = footprints.reduce(0) { $0 + $1.count }
		let weights = countries.map { $0.team == defending ? 2 : 1 }
		let total = weights.reduce(0, +)
		var assignedWeight = 0
		var quotas = weights.map { weight in
			let previousWeight = assignedWeight
			assignedWeight += weight
			return assignedWeight * tileCount / total - previousWeight * tileCount / total
		}

		let distances = footprints.map { city in
			centers.map { center in
				city.map { $0.manhattanDistance(to: center) }.min()!
			}
		}
		var pairs: [(d: Int, p: Int, c: Int)] = []
		for c in footprints.indices {
			for p in countries.indices {
				pairs.append((distances[c][p], p, c))
			}
		}
		pairs.sort { a, b in (a.d, a.p, a.c) < (b.d, b.p, b.c) }

		var owners = [Int?](repeating: nil, count: footprints.count)
		let half = map.size / 2
		for (p, home) in centers.enumerated() {
			for c in footprints.indices where footprints[c].contains(where: { xy in
				xy == home || (reservePorts && xy.x / half == home.x / half && xy.y / half == home.y / half
					&& xy.n4.contains { map[$0] == .port })
			}) {
				owners[c] = p
				quotas[p] -= footprints[c].count
			}
		}
		for (_, p, c) in pairs where owners[c] == nil && quotas[p] >= footprints[c].count {
			owners[c] = p
			quotas[p] -= footprints[c].count
		}
		for c in footprints.indices where owners[c] == nil {
			let p = countries.indices.min { a, b in
				(-quotas[a], distances[c][a], a) < (-quotas[b], distances[c][b], b)
			}!
			owners[c] = p
			quotas[p] -= footprints[c].count
		}
		return footprints.indices.flatMap { c in
			footprints[c].map { ($0, countries[owners[c]!]) }
		}.sorted { a, b in
			(a.0.y, a.0.x) < (b.0.y, b.0.x)
		}
	}
}
