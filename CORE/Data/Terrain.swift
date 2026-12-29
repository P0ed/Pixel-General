public enum Terrain: UInt8, Hashable, CaseIterable, Sendable {
	case river, bridgeWE, bridgeSN
	case field, forest, hill, mountain, city
	case roadTE, roadTN, roadTW, roadTS
	case roadNW, roadNE, roadWE, roadSN, roadSW, roadSE, roadX

	public var isBridgable: Bool { self == .field || self == .forest || self == .city || isRoad }
	public var isSettlement: Bool { self == .city }
	public var isRoad: Bool { rawValue >= Self.roadTE.rawValue }
	public var hasRoad: Bool { isRoad || isBridge || self == .city }
	public var isBridge: Bool { self == .bridgeWE || self == .bridgeSN }
	public var isRiver: Bool { self == .river }

	public func moveCost(_ unit: Unit) -> UInt8 {
		let mounted = unit.stats.moveType == .mounted
		return switch self {
		case .forest: unit[.forestWalker] ? 1 : mounted ? 3 : 2
		case .hill: 2
		case .mountain: mounted ? 16 : 3
		case .river: mounted ? 5 : 3
		default: 1
		}
	}

	public var defense: Int {
		switch self {
		case .field: 0
		case .forest: 2
		case .hill: 1
		case .mountain, .city: 3
		case .river, .bridgeWE, .bridgeSN: -2
		default: -1
		}
	}
}
