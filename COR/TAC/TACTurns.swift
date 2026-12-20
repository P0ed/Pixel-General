extension TACState {

	public var day: Int { Int(turn) / players.count + 1 }

	public var aliveTeams: UInt8 {
		players.reduce(into: 0) { r, _, p in
			if p.alive {
				r |= 1 << p.country.team.rawValue
			}
		}
	}

	func teamAlive(_ team: Team) -> Bool {
		aliveTeams & 1 << team.rawValue != 0
	}

	mutating func endTurn(into events: inout [Event]) {
		captureCities()
		assignControl()
		updateSurvivingTeams()
		refreshVision()

		earnPrestige(income, for: playerIndex)

		let sources = supplySources(for: player.country)
		for i in units.indices where units[i].alive && units[i].country == player.country {
			units[i].armOverwatch()
			resupply(unit: i.uid, sources: sources, endOfTurn: true, into: &events)
		}

		if !nextTurn() { result = winningTeam.map(BattleResult.victory) ?? .draw }
	}

	private mutating func nextTurn() -> Bool {
		if aliveTeams.nonzeroBitCount <= 1 { return false }

		for _ in 0..<players.count {
			turn += 1
			if case let .survive(_, day: deadline) = objective, day > deadline {
				return false
			}
			if player.alive { return true }
		}
		return false
	}

	public var winner: Team? {
		if case .victory(let team) = result { return team }
		return nil
	}

	var winningTeam: Team? {
		let teams = aliveTeams
		return switch objective {
		case .none:
			teams.nonzeroBitCount == 1
			? Team(rawValue: UInt8(teams.trailingZeroBitCount))
			: nil
		case let .survive(team, day: deadline):
			if teams.nonzeroBitCount == 1 {
				Team(rawValue: UInt8(teams.trailingZeroBitCount))
			} else if !teamAlive(team) {
				nil
			} else {
				day > deadline ? team : nil
			}
		}
	}

	private var income: UInt16 {
		settlements.reduce(into: 0) { r, xy in
			r += control[xy] == country ? map[xy].income : 0
		}
		* UInt16(player.incomeMultiplier) / 8
	}

	private mutating func captureCities() {
		units.forEachAlive { i, u in
			guard u.isLand, !offMap(unit: i.uid) else { return }
			let xy = position[i]
			if map[xy] == .city, control[xy].team != u.country.team {
				control[xy] = u.country
				statistics[playerIndex(for: u.country)].cityTilesTaken += 1
			}
		}
	}

	private mutating func updateSurvivingTeams() {
		let cityTeams: UInt8 = settlements.reduce(into: 0) { mask, xy in
			if map[xy] == .city {
				mask |= 1 << control[xy].team.rawValue
			}
		}
		players.modifyEach { _, p in
			p.alive = p.alive && cityTeams & (1 << p.country.team.rawValue) != 0
		}
	}

	mutating func assignControl() {
		var visited = SetXY.empty
		var frontier = CArray<4096, XY>(tail: .zero)
		settlements.forEach { xy in
			guard map[xy] == .city else { return }
			visited[xy] = true
			frontier.add(xy)
		}
		guard !frontier.isEmpty else {
			control = .init(zero: .none)
			return
		}

		// A four-neighbor flood expands by Manhattan distance. The row-major
		// seed order gives the earlier city first claim on each equal-distance tile.
		var head = 0
		while head < frontier.count {
			let xy = frontier[head]
			let owner = control[xy]
			head += 1
			for neighbor in xy.n4 where map.contains(neighbor) && !visited[neighbor] {
				visited[neighbor] = true
				control[neighbor] = owner
				frontier.add(neighbor)
			}
		}
	}
}

extension Terrain {

	var income: UInt16 {
		switch self {
		case .city: 24
		case .airfield: 4
		case .port: 16
		default: 0
		}
	}
}
