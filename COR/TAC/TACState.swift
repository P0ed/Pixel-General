public typealias BattleMap<Element> = Map<64, Element>
public typealias PlayerStorage<Element> = InlineArray<4, Element>
public typealias UnitStorage<Element> = InlineArray<192, Element>
public typealias PlayerList = CArray<4, Player>
public typealias UnitList = CArray<192, UID>

public struct TACState: ~Copyable {
	let coastCache = AI.CoastCache()
	public internal(set) var map: BattleMap<Terrain>
	public internal(set) var control: BattleMap<Country>
	public internal(set) var unitsMap: BattleMap<UID>
	public internal(set) var settlements: SetXY = .empty

	public internal(set) var players: PlayerList
	public internal(set) var statistics: PlayerStorage<Statistics> = .init(repeating: .init())
	public internal(set) var vision: PlayerStorage<SetXY>

	public internal(set) var units: UnitPool
	public internal(set) var position: UnitStorage<XY>
	public internal(set) var cargo: UnitStorage<UID>

	public internal(set) var turn: UInt32 = 0
	public internal(set) var d20: D20 = D20()

	public internal(set) var objective: Objective = .none
	public internal(set) var result: BattleResult?
	public var isFinished: Bool { result != nil || players[0].country == .none }
}

public struct Statistics: Codable, Equatable, BitwiseCopyable {
	public internal(set) var unitsBuilt: UInt32 = 0
	public internal(set) var unitsKilled: UInt32 = 0
	public internal(set) var unitsLost: UInt32 = 0
	public internal(set) var cityTilesTaken: UInt32 = 0
	public internal(set) var prestigeEarned: UInt32 = 0
	public internal(set) var prestigeSpent: UInt32 = 0
}

extension TACState {

	func playerIndex(for country: Country) -> Int {
		players.firstMap { i, p in p.country == country ? i : nil }!
	}

	mutating func earnPrestige(_ amount: UInt16, for index: Int) {
		let earned = players[index].prestige.increment(by: amount)
		statistics[index].prestigeEarned += UInt32(earned)
	}

	mutating func spendPrestige(_ amount: UInt16) {
		let spent = player.prestige.decrement(by: amount)
		statistics[playerIndex].prestigeSpent += UInt32(spent)
	}
}

@frozen public enum Objective: Codable, Equatable, BitwiseCopyable {
	case none
	case survive(Team, day: UInt16)

	private enum CodingKeys: String, CodingKey { case none = "none", survive = "survive" }

	public var defender: Team? {
		if case .survive(let team, _) = self { team } else { nil }
	}
}

public extension TACState {
	var playerIndex: Int {
		Int(turn) % players.count
	}

	internal(set) var player: Player {
		_read { yield players[playerIndex] }
		_modify { yield &players[playerIndex] }
	}

	var country: Country {
		player.country
	}
}
