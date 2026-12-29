extension TACState {
	public var aliveTeams: UInt8 {
		players.reduce(into: 0) { mask, _, p in
			if p.alive { mask |= 1 << p.team.rawValue }
		}
	}

	public var winner: Team? {
		let teams = aliveTeams
		return teams.nonzeroBitCount == 1 ? Team(rawValue: UInt8(teams.trailingZeroBitCount)) : nil
	}

	public var income: UInt16 {
		let tiles = settlements.reduce(into: 0) { n, xy in
			if control[xy] == player.id { n += 1 }
		}
		return UInt16(clamping: tiles * 24 * Int(player.incomeMultiplier) / 8)
	}

	mutating func endTurn(into events: inout [Event]) {
		let index = playerIndex
		var changed = false
		for i in units.indices where units[i].alive && units[i].owner == player.id {
			let xy = position[i]
			if settlements[xy], team(control[xy]) != player.team {
				control[xy] = player.id
				statistics[index].cityTilesTaken += 1
				changed = true
			}
		}
		if changed { assignControl() }
		let cityTeams = settlements.reduce(into: UInt8(0)) { mask, xy in
			if let t = team(control[xy]) { mask |= 1 << t.rawValue }
		}
		players.modifyEach { _, p in p.alive = p.alive && cityTeams & (1 << p.team.rawValue) != 0 }
		for i in units.indices where units[i].alive && !players[playerIndex(for: units[i].owner)].alive {
			unitsMap[position[i]] = .none
			units[i].hp = 0
			statistics[playerIndex(for: units[i].owner)].unitsLost += 1
			events.append(.update(i.uid))
		}
		refreshVision()
		earnPrestige(income, for: index)
		guard aliveTeams.nonzeroBitCount > 1 else {
			isFinished = true
			events.append(.end)
			return
		}
		repeat { turn += 1 } while !player.alive
		for i in units.indices where units[i].alive && units[i].owner == player.id {
			units[i].mp = 1
			units[i].ap = 1
			units[i].facingLocked = false
		}
	}

	mutating func assignControl() {
		var visited = SetXY.empty
		var frontier = CArray<1024, XY>(tail: .zero)
		settlements.forEach { xy in
			guard map[xy] == .city else { return }
			visited[xy] = true
			frontier.add(xy)
		}
		guard !frontier.isEmpty else {
			control = .init(zero: .none)
			return
		}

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
