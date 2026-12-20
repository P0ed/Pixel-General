public extension TACState {

	init(
		map: consuming BattleMap<Terrain>,
		players: [Player],
		cities: [(XY, Country)],
		units: [Unit],
		homes: [Country: XY] = [:],
		navalCenters: [Team: XY] = [:]
	) {
		self.map = map
		self.players = .init(head: players, tail: .none)
		self.units = .init(head: units, tail: .empty)
		position = .init(repeating: .zero)
		vision = .init(repeating: .empty)
		cargo = .init(repeating: .none)
		unitsMap = .init(zero: .none)
		control = .init(zero: .none)
		indexSettlements()
		let cities = cities.filter { xy, _ in self.map[xy] == .city }
		cities.forEach { xy, c in control[xy] = c }
		assignControl()
		deployStartingUnits(homes: homes)

		let tileCount = self.map.count
		let placements: [[XY]] = players.map { player in
			guard homes[player.country] == nil else { return [] }
			let cityXYs = cities
				.filter { _, c in c == player.country }
				.map { xy, _ in xy }
			let squares = (cityXYs.isEmpty ? [.zero] : cityXYs).map(\.s49)
			var out: [XY] = []
			for i in 0..<49 {
				for square in squares {
					if out.count == tileCount { return out }
					out.append(square[i])
				}
			}
			return out
		}
		var allocatedUnits = [0, 0, 0, 0] as PlayerStorage<Int>

		for i in self.units.indices where self.units[i].alive {
			let u = self.units[i]
			guard homes[u.country] == nil, let player = players.firstIndex(where: { p in p.country == u.country })
			else { continue }
			if u.isNaval, let center = navalCenters[u.country.team],
			   let xy = nearestPlacement(for: u, near: center) {
				place(i.uid, at: xy)
				continue
			}

			var k = allocatedUnits[player]
			while k < placements[player].count, !canDeploy(u, at: placements[player][k]) {
				k += 1
			}
			if k < placements[player].count {
				place(i.uid, at: placements[player][k])
				allocatedUnits[player] = k + 1
				continue
			}

			var fallback: XY?
			for xy in self.map.indices where canDeploy(u, at: xy) {
				fallback = xy
				break
			}
			guard let fallback else { fatalError() }
			place(i.uid, at: fallback)
		}

		refreshVision()
	}

	private mutating func deployStartingUnits(homes: [Country: XY]) {
		guard !homes.isEmpty else { return }
		let footprints = map.cityFootprints
		for seat in players.indices {
			let country = players[seat].country
			guard let spawn = homes[country] else { continue }
			func closerToSpawn(_ a: XY, _ b: XY) -> Bool {
				(a.manhattanDistance(to: spawn), a.y, a.x) < (b.manhattanDistance(to: spawn), b.y, b.x)
			}
			var cities = footprints.compactMap { footprint -> [XY]? in
				let owned = footprint.filter { control[$0] == country }
				return owned.isEmpty ? nil : owned.sorted(by: closerToSpawn)
			}
			cities.sort { closerToSpawn($0[0], $1[0]) }
			let home = cities.first ?? [spawn]
			let otherCities = cities.count > 1 ? Array(cities.dropFirst()) : [home]
			let roster = units.indices.filter { units[$0].alive && units[$0].country == country }
			for i in roster where !units[i][.aux] {
				deploy(i, at: home)
			}
			let auxiliaries = roster.filter { units[$0][.aux] }
			for (offset, i) in auxiliaries.enumerated() {
				deploy(i, at: otherCities[offset % otherCities.count])
			}
		}
	}

	private mutating func deploy(_ index: Int, at city: [XY]) {
		let unit = units[index]
		let xy = city.first { canDeploy(unit, at: $0) } ?? nearestPlacement(for: unit, near: city[0])
		guard let xy else { fatalError() }
		place(index.uid, at: xy)
	}

	static var empty: TACState {
		TACState(
			map: BattleMap<Terrain>(seed: Int.random(in: 0 ..< Int.max)),
			players: [Player(country: .none, alive: false)],
			cities: [],
			units: []
		)
	}

	private func canDeploy(_ u: Unit, at xy: XY) -> Bool {
		guard map.contains(xy), unitsMap[xy] == .none else { return false }
		return u.isNaval
			? map[xy].isSea
			: u.isAir || !map[xy].isSea && !map[xy].isRiver
	}

	private func nearestPlacement(for unit: Unit, near center: XY) -> XY? {
		var result: XY?
		var bestDistance = Int.max
		for xy in map.indices where canDeploy(unit, at: xy) {
			let distance = xy.manhattanDistance(to: center)
			if distance < bestDistance {
				result = xy
				bestDistance = distance
			}
		}
		return result
	}
}
