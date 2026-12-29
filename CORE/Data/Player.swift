public enum PlayerID: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case one, two, three, four, none
}

public enum Team: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case red, blue, green, gold
}

public enum PlayerType: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case human, ai
}

public enum Race: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case human, elf, orc, troll

	public var models: [UnitModel] {
		UnitModel.allCases.filter { $0.race == self }
	}
}

public struct Player: Equatable, Sendable, BitwiseCopyable {
	public let id: PlayerID
	public var race: Race
	public var team: Team
	public var type: PlayerType
	public var prestige: UInt16
	public var baseLevel: UInt8
	public var incomeMultiplier: UInt8
	public var alive: Bool

	public init(
		id: PlayerID, race: Race, team: Team? = nil, type: PlayerType = .ai,
		prestige: UInt16 = 910, baseLevel: UInt8 = 0, incomeMultiplier: UInt8 = 8, alive: Bool = true
	) {
		self.id = id
		self.race = race
		self.team = team ?? Team(rawValue: id.rawValue) ?? .red
		self.type = type
		self.prestige = prestige
		self.baseLevel = baseLevel
		self.incomeMultiplier = incomeMultiplier
		self.alive = alive
	}

	static let none = Player(id: .none, race: .human, alive: false)
}
