public enum Weapon: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case spear, sword, mace, dagger, arrow, javelin
	case fire, wind, lightning, earth, water
	case axe

	private static let modifiers: [12 of [4 of Int]] = [
		[ 0, 1,  0, -1],
		[ 1, 1,  0, -2],
		[-1, 0,  1,  2],
		[ 2, 1, -1, -3],
		[ 2, 0, -1, -3],
		[ 1, 1,  0, -1],
		[ 2, 1,  0,  0],
		[ 1, 2,  0, -1],
		[ 0, 0,  2,  2],
		[-1, 0,  1,  2],
		[ 0, 0,  0,  0],
		[ 0, 1,  1, -1],
	]

	public func modifier(against armor: Armor) -> Int {
		Self.modifiers[Int(rawValue)][Int(armor.rawValue)]
	}
}

public enum Armor: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case cloth, leather, mail, plate
}

public enum MoveType: UInt8, Sendable {
	case foot, mounted
}

public enum Facing: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case east, north, west, south

	public var clockwise: Facing { Facing(rawValue: (rawValue + 3) % 4)! }
	public var step: XY { XY.zero.n4[Int(rawValue)] }

	public func toward(_ delta: XY) -> Facing {
		if delta == .zero { return self }
		if abs(delta.x) == abs(delta.y), step.x * delta.x + step.y * delta.y > 0 { return self }
		if abs(delta.y) > abs(delta.x) { return delta.y > 0 ? .north : .south }
		return delta.x > 0 ? .east : .west
	}

	public func direction(from offset: XY, backstab: Bool = false) -> AttackDirection {
		guard offset.manhattan <= 2, abs(offset.x) <= 1, abs(offset.y) <= 1 else { return .ranged }
		let dot = step.x * offset.x + step.y * offset.y
		if dot > 0 { return .front }
		if dot < 0 && (offset.manhattan == 1 || backstab) { return .rear }
		return .side
	}

	public var short: String {
		switch self {
		case .east: "E"
		case .north: "N"
		case .west: "W"
		case .south: "S"
		}
	}
}

public enum AttackDirection: Sendable {
	case ranged, front, side, rear

	public var defense: Int {
		switch self {
		case .side: -2
		case .rear: -4
		default: 0
		}
	}
	public var retaliates: Bool { self == .side || self == .front }
	public var retaliationPenalty: Int { self == .side ? -2 : 0 }
}

public struct Traits: OptionSet, Sendable {
	public let rawValue: UInt8
	public init(rawValue: UInt8) { self.rawValue = rawValue }
	public static let shield = Self(rawValue: 1)
	public static let antiCavalry = Self(rawValue: 2)
	public static let forestWalker = Self(rawValue: 4)
	public static let backstab = Self(rawValue: 8)
	public static let scout = Self(rawValue: 16)
	public static let support = Self(rawValue: 32)
}

public enum UnitModel: UInt8, CaseIterable, BitwiseCopyable, Sendable {
	case spearman, swordsman, archer, knight, pyromancer
	case warden, bladedancer, longbowman, stagRider, windcaller
	case grunt, mauler, bowhunter, wolfRider, shaman
	case spearguard, stalker, headhunter, raptorRider, hexer

	public var race: Race {
		switch self {
		case .spearman, .swordsman, .archer, .knight, .pyromancer: .human
		case .warden, .bladedancer, .longbowman, .stagRider, .windcaller: .elf
		case .grunt, .mauler, .bowhunter, .wolfRider, .shaman: .orc
		case .spearguard, .stalker, .headhunter, .raptorRider, .hexer: .troll
		}
	}
	public var stats: UnitStats { UnitStats.table[Int(rawValue)] }
}

public struct UnitStats: Sendable {
	public var mov, rng, ini, atk, def: UInt8
	public var weapon: Weapon
	public var armor: Armor
	public var moveType: MoveType
	public var traits: Traits
	public var cost: UInt16

	public static let table: [20 of Self] = [
		.init(mov: 3, rng: 1, ini: 7, atk: 7, def: 7, weapon: .spear, armor: .mail, moveType: .foot, traits: .antiCavalry, cost: 120),
		.init(mov: 3, rng: 1, ini: 6, atk: 9, def: 8, weapon: .sword, armor: .mail, moveType: .foot, traits: .shield, cost: 160),
		.init(mov: 3, rng: 3, ini: 4, atk: 8, def: 5, weapon: .arrow, armor: .leather, moveType: .foot, traits: .support, cost: 170),
		.init(mov: 6, rng: 1, ini: 6, atk: 11, def: 10, weapon: .mace, armor: .plate, moveType: .mounted, traits: [], cost: 350),
		.init(mov: 3, rng: 3, ini: 3, atk: 11, def: 4, weapon: .fire, armor: .cloth, moveType: .foot, traits: [], cost: 280),
		.init(mov: 4, rng: 1, ini: 8, atk: 8, def: 7, weapon: .spear, armor: .mail, moveType: .foot, traits: [.antiCavalry, .forestWalker], cost: 150),
		.init(mov: 5, rng: 1, ini: 10, atk: 10, def: 6, weapon: .dagger, armor: .leather, moveType: .foot, traits: [.backstab, .forestWalker], cost: 200),
		.init(mov: 4, rng: 4, ini: 6, atk: 9, def: 5, weapon: .arrow, armor: .leather, moveType: .foot, traits: [.support, .forestWalker], cost: 230),
		.init(mov: 7, rng: 2, ini: 8, atk: 9, def: 7, weapon: .javelin, armor: .leather, moveType: .mounted, traits: [.scout, .forestWalker], cost: 300),
		.init(mov: 4, rng: 3, ini: 5, atk: 10, def: 4, weapon: .wind, armor: .cloth, moveType: .foot, traits: [], cost: 260),
		.init(mov: 3, rng: 1, ini: 6, atk: 9, def: 7, weapon: .axe, armor: .leather, moveType: .foot, traits: [], cost: 140),
		.init(mov: 3, rng: 1, ini: 4, atk: 11, def: 9, weapon: .mace, armor: .mail, moveType: .foot, traits: [], cost: 210),
		.init(mov: 3, rng: 3, ini: 5, atk: 8, def: 6, weapon: .arrow, armor: .leather, moveType: .foot, traits: .support, cost: 180),
		.init(mov: 6, rng: 1, ini: 8, atk: 10, def: 8, weapon: .axe, armor: .mail, moveType: .mounted, traits: .scout, cost: 310),
		.init(mov: 3, rng: 3, ini: 3, atk: 10, def: 5, weapon: .lightning, armor: .cloth, moveType: .foot, traits: [], cost: 270),
		.init(mov: 4, rng: 1, ini: 7, atk: 7, def: 6, weapon: .spear, armor: .leather, moveType: .foot, traits: [.antiCavalry, .shield], cost: 140),
		.init(mov: 5, rng: 1, ini: 9, atk: 9, def: 5, weapon: .dagger, armor: .leather, moveType: .foot, traits: [.backstab, .scout], cost: 180),
		.init(mov: 4, rng: 2, ini: 7, atk: 9, def: 5, weapon: .javelin, armor: .leather, moveType: .foot, traits: [.support, .forestWalker], cost: 200),
		.init(mov: 7, rng: 1, ini: 9, atk: 10, def: 7, weapon: .spear, armor: .leather, moveType: .mounted, traits: [.scout, .backstab], cost: 310),
		.init(mov: 4, rng: 3, ini: 6, atk: 11, def: 4, weapon: .water, armor: .cloth, moveType: .foot, traits: [], cost: 260),
	]
}

public struct Unit: Equatable, Sendable, BitwiseCopyable, Alive {
	public var model: UnitModel
	public var owner: PlayerID
	public var hp: UInt8 = 15
	public var mp: UInt8 = 1
	public var ap: UInt8 = 1
	public var exp: UInt8 = 0
	public var facing: Facing = .east

	public init(model: UnitModel, owner: PlayerID, level: UInt8 = 0) {
		self.model = model
		self.owner = owner
		lvl = level
	}

	static var empty: Self { modifying(Unit(model: .spearman, owner: .none)) { $0.hp = 0 } }
	public var stats: UnitStats { model.stats }
	public var mov: UInt8 { stats.mov }
	public var rng: UInt8 { stats.rng }
	public var spot: UInt8 { self[.scout] ? 3 : 2 }
	public var maxHP: UInt8 { 15 }
	public var alive: Bool { hp > 0 }
	public var canMove: Bool { alive && mp > 0 }
	public var canAttack: Bool { alive && ap > 0 }
	public var untouched: Bool { canMove && canAttack }
	public var hasActions: Bool { canMove || canAttack }
	public var facingLocked: Bool { !hasActions }
	public subscript(_ traits: Traits) -> Bool { stats.traits.contains(traits) }

	public var lvl: UInt8 {
		get { UInt8(clamping: 4 - exp.leadingZeroBitCount) }
		set { exp = newValue == 0 ? 0 : 1 << (3 + min(4, newValue)) }
	}
}
