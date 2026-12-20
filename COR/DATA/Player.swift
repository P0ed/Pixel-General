public struct Player: Codable {
	public var country: Country
	public var type: PlayerType
	public var prestige: UInt16
	public var baseLevel: UInt8
	public var incomeMultiplier: UInt8
	public var alive: Bool

	public init(
		country: Country = .default,
		type: PlayerType = .human,
		prestige: UInt16 = .rich,
		baseLevel: UInt8 = 0,
		incomeMultiplier: UInt8 = 8,
		alive: Bool = true
	) {
		self.country = country
		self.type = type
		self.prestige = prestige
		self.baseLevel = baseLevel
		self.incomeMultiplier = incomeMultiplier
		self.alive = alive
	}
}

@frozen public enum PlayerType: UInt8, Codable, Sendable {
	case human = 0
	case ai = 2
}

@frozen public enum Country: UInt8, Codable, Hashable, CaseIterable, Sendable {
	case none = 0
	case ned = 1, nor = 2, ger = 3, ukr = 4
	case rus = 5, irn = 6, bel = 7, hun = 8, ind = 9
	case usa = 10, isr = 11, pak = 12
}

@frozen public enum Team: UInt8, Codable, Hashable, CaseIterable, Sendable {
	case none = 0, axis = 1, allies = 2, soviet = 3
}

public extension Country {

	static var `default`: Self { .ned }

	var team: Team {
		switch self {
		case .none: .none
		case .ned, .ukr, .ger, .nor: .axis
		case .ind, .irn, .rus, .bel, .hun: .soviet
		case .isr, .pak, .usa: .allies
		}
	}

	static var playable: [Country] { allCases.filter { $0 != .none } }
}

extension Player {
	static var none: Self { .init(alive: false) }
}

public extension UInt16 {
	static var poor: Self { 910 }
	static var rich: Self { 910 * 3 }
}
