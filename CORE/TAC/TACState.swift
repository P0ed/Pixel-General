public struct TACState: ~Copyable {
	public internal(set) var map: BattleMap<Terrain>
	public internal(set) var control = BattleMap<PlayerID>(zero: .none)
	public internal(set) var unitsMap = BattleMap<UID>(zero: .none)
	public internal(set) var settlements = SetXY.empty
	public internal(set) var players: CArray<4, Player>
	public internal(set) var statistics: [4 of Statistics] = .init(repeating: .init())
	public internal(set) var vision: [4 of SetXY] = .init(repeating: .empty)
	public internal(set) var units: Speicher<192, Unit> = .init(tail: .empty)
	public internal(set) var position: [192 of XY] = .init(repeating: .zero)
	public internal(set) var turn: UInt32 = 0
	public internal(set) var d20 = D20()
	public internal(set) var isFinished = false

	public init(
		map: consuming BattleMap<Terrain>, players: [Player], cities: [(XY, PlayerID)],
		units: [Unit] = [], homes: [PlayerID: XY] = [:]
	) {
		self.map = map
		self.players = .init(head: players, tail: .none)
		for xy in self.map.indices where self.map[xy] == .city { settlements[xy] = true }
		for (xy, id) in cities where settlements[xy] { control[xy] = id }
		assignControl()
		let footprints = self.map.cityFootprints
		for p in players {
			let home = homes[p.id] ?? cities.first { $0.1 == p.id }?.0 ?? .zero
			let other = footprints.filter { control[$0[0]] == p.id && !$0.contains(home) }.sorted {
				$0[0].manhattanDistance(to: home) < $1[0].manhattanDistance(to: home)
			}
			let roster = units.filter { $0.owner == p.id }
			for (i, unit) in roster.enumerated() {
				let offset = i - roster.count / 2
				let city = offset < 0 || other.isEmpty ? [home] : other[offset % other.count]
				let xy = city.first { unitsMap[$0] == .none && settlements[$0] }
					?? nearestPlacement(for: unit, near: city[0])
				deploy(unit, at: xy)
			}
		}
		refreshVision()
	}

	public static var empty: TACState {
		var state = TACState(map: .init(zero: .field), players: [.none], cities: [])
		state.isFinished = true
		return state
	}

	private func nearestPlacement(for unit: Unit, near center: XY) -> XY {
		map.indices.filter {
			unitsMap[$0] == .none && !map[$0].isRiver && map[$0].moveCost(unit) < 16
				&& (!settlements[$0] || control[$0] == unit.owner)
		}.min { $0.manhattanDistance(to: center) < $1.manhattanDistance(to: center) }!
	}

	@discardableResult
	mutating func deploy(_ unit: Unit, at xy: XY) -> UID {
		let id = units.insert(unit).uid
		units[id].facing = Facing.east.toward(XY(16, 16) - xy)
		place(id, at: xy)
		return id
	}

	mutating func place(_ id: UID, at xy: XY) {
		if unitsMap[position[id]] == id { unitsMap[position[id]] = .none }
		unitsMap[xy] = id
		position[id] = xy
	}

	public var playerIndex: Int { Int(turn) % players.count }
	public var player: Player { players[playerIndex] }
	public var day: Int { Int(turn) / players.count + 1 }

	public func playerIndex(for id: PlayerID) -> Int {
		players.firstMap { i, p in p.id == id ? i : nil }!
	}

	public func team(_ id: PlayerID) -> Team? {
		id == .none ? nil : players[playerIndex(for: id)].team
	}

	public func offMap(unit id: UID) -> Bool {
		!units.indices.contains(id.index) || !units[id].alive || unitsMap[position[id]] != id
	}

	func canAct(_ id: UID) -> Bool {
		!isFinished && !offMap(unit: id) && units[id].owner == player.id
	}

	public func isVisible(_ id: UID) -> Bool {
		!offMap(unit: id) && vision[playerIndex][position[id]]
	}

	func spot(at pos: XY, radius: UInt8, into visible: inout SetXY) {
		visible[pos] = true
		if radius == 3 { pos.n36.forEach { visible[$0] = true } }
		else { pos.n20.forEach { visible[$0] = true } }
	}

	mutating func refreshVision() {
		var shared: [4 of SetXY] = .init(repeating: .empty)
		units.forEachAlive { i, unit in
			let t = team(unit.owner)!
			spot(at: position[i], radius: unit.spot, into: &shared[Int(t.rawValue)])
		}
		settlements.forEach { xy in
			guard let t = team(control[xy]) else { return }
			xy.s9.forEach { shared[Int(t.rawValue)][$0] = true }
		}
		for i in players.indices { vision[i] = shared[Int(players[i].team.rawValue)] }
	}

	mutating func earnPrestige(_ amount: UInt16, for index: Int) {
		let earned = players[index].prestige.increment(by: amount)
		statistics[index].prestigeEarned += UInt32(earned)
	}

	mutating func spendPrestige(_ amount: UInt16) {
		let i = playerIndex
		let spent = players[i].prestige.decrement(by: amount)
		statistics[i].prestigeSpent += UInt32(spent)
	}
}

public struct Statistics: Equatable, BitwiseCopyable {
	public internal(set) var unitsBuilt: UInt32 = 0
	public internal(set) var unitsKilled: UInt32 = 0
	public internal(set) var unitsLost: UInt32 = 0
	public internal(set) var cityTilesTaken: UInt32 = 0
	public internal(set) var prestigeEarned: UInt32 = 0
	public internal(set) var prestigeSpent: UInt32 = 0
}
