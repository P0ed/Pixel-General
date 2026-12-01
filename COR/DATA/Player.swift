public struct Player {
	public var country: Country
	public var type: PlayerType
	public var prestige: UInt16
	public var kills: UInt16
	public var baseLevel: UInt8
	public var incomeMultiplier: UInt8
	public var alive: Bool

	public init(
		country: Country = .default,
		type: PlayerType = .human,
		prestige: UInt16 = .rich,
		kills: UInt16 = 0,
		baseLevel: UInt8 = 0,
		incomeMultiplier: UInt8 = 8,
		alive: Bool = true
	) {
		self.country = country
		self.type = type
		self.prestige = prestige
		self.kills = kills
		self.baseLevel = baseLevel
		self.incomeMultiplier = incomeMultiplier
		self.alive = alive
	}
}

@frozen public enum PlayerType: UInt8, Sendable {
	case human = 0
	case ai = 2
}

@frozen public enum Country: UInt8, Hashable, CaseIterable, Sendable {
	case none
	case ned, nor, ger, ukr
	case rus, irn, bel, hun, ind
	case usa, isr, pak
}

@frozen public enum Team: UInt8, Hashable, CaseIterable, Sendable {
	case none, axis, allies, soviet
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
