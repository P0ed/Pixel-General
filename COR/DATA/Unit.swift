public struct Unit: Codable, Equatable, Sendable {
	public var model: UnitModel = .none
	public var country: Country = .default
	public var hp: UInt8 = 0
	public var mp: UInt8 = 0
	public var ap: UInt8 = 0
	public var ammo: UInt8 = 0
	public var ent: UInt8 = 0
	public var exp: UInt8 = 0
	public var skills: Skills = []
	public var bits: Bits = []
}

public struct Bits: OptionSet, Codable, Equatable, Sendable {
	public var rawValue: UInt16

	public init(rawValue: UInt16) {
		self.rawValue = rawValue
	}
}

public extension Bits {
	static var aux: Self 			{ .init(rawValue: 1 << 0) }
	static var overwatch: Self 		{ .init(rawValue: 1 << 1) }
	static var stun: Self 			{ .init(rawValue: 1 << 2) }
	static var slow: Self 			{ .init(rawValue: 1 << 3) }
}

public struct Skills: OptionSet, Codable, Equatable, Sendable {
	public var rawValue: UInt16

	public init(rawValue: UInt16) {
		self.rawValue = rawValue
	}
}

public extension Skills {
	static var leadership: Self 	{ .init(rawValue: 1 << 0x0) }
	static var recon: Self		 	{ .init(rawValue: 1 << 0x1) }
	static var crit: Self 			{ .init(rawValue: 1 << 0x2) }
	static var evasion: Self 		{ .init(rawValue: 1 << 0x3) }
	static var regen: Self 			{ .init(rawValue: 1 << 0x4) }
	static var mountaineer: Self	{ .init(rawValue: 1 << 0x5) }
	static var mhtn: Self 			{ .init(rawValue: 1 << 0x6) }
	static var diag: Self 			{ .init(rawValue: 1 << 0x7) }
}

public extension Unit {

	static var empty: Self { .init() }

	var stats: UnitStats { UnitStats.table[Int(model.rawValue)] }

	var type: UnitType { stats.type }
	var tier: UInt8 { stats.tier }
	var mov: UInt8 { stats.mov }
	var rng: UInt8 { stats.rng }
	var ini: UInt8 { stats.ini }
	var softAtk: UInt8 { stats.softAtk }
	var hardAtk: UInt8 { stats.hardAtk }
	var airAtk: UInt8 { stats.airAtk }
	var navAtk: UInt8 { stats.navAtk }
	var groundDef: UInt8 { stats.groundDef }
	var airDef: UInt8 { stats.airDef }
	var traits: Traits { stats.traits }

	var isAir: Bool { type.isAir }
	var isNaval: Bool { type.isNaval }
	var isLand: Bool { !type.isAir && !type.isNaval }
	var untouched: Bool { fullAP && fullMP }
	var hasActions: Bool { canMove || canAttack }
	var canMove: Bool { mp > 0 }
	var canAttack: Bool { ap > 0 }

	var spot: UInt8 { self[.optics] ? 3 : 2 }

	var maxHP: UInt8 { 0xF }
	var maxAP: UInt8 { rng == 0 ? 0 : 1 }
	var maxMP: UInt8 { isAir ? 2 : 1 }
	var maxAmmo: UInt8 { stats.ammo }
	var maxLvl: UInt8 { 4 }

	var alive: Bool { hp > 0 }
	var fullHP: Bool { hp == maxHP }
	var fullAP: Bool { ap == maxAP }
	var fullMP: Bool { mp == maxMP }
	var fullAmmo: Bool { ammo == maxAmmo }

	var isAA: Bool { type.isAA }
	var isArt: Bool { type.isArt }

	var isArmor: Bool {
		switch type {
		case .lightWheel, .lightTrack, .heavyTrack: true;
		default: false
		}
	}

	var canAttackAfterMove: Bool {
		switch type {
		case .art, .aa, .wheelAA: false
		default: true
		}
	}

	var transportable: Bool {
		switch type {
		case .inf, .art, .aa: true
		default: false
		}
	}

	var entDef: UInt8 {
		ent / 4
	}

	var entRate: UInt8 {
		let rate: UInt8 = switch type {
		case .supply, .inf: 4 + lvl
		case .art, .aa, .wheelArt, .wheelAA, .lightWheel, .lightTrack: 3 + lvl
		case .heavyTrack, .trackAA, .trackArt: 2 + lvl
		case .heli, .fighter, .cas, .cargo, .destroyer, .cruiser: 0
		}
		return rate + (self[.engineer] ? 2 : 0)
	}

	var entDamage: UInt8 {
		self[.engineer] ? 8 : 4
	}

	subscript(_ bs: Bits) -> Bool {
		get { !bits.intersection(bs).isEmpty }
		set { newValue ? bits.formUnion(bs) : bits.subtract(bs) }
	}

	subscript(_ ts: Traits) -> Bool {
		!traits.intersection(ts).isEmpty
	}

	subscript(_ ss: Skills) -> Bool {
		get { !skills.intersection(ss).isEmpty }
		set { newValue ? skills.formUnion(ss) : skills.subtract(ss) }
	}

	private static func minimumExp(for lvl: UInt8) -> UInt8 {
		lvl == 0 ? 0 : 1 << (3 + lvl)
	}

	var lvl: UInt8 {
		get { UInt8(clamping: Int(maxLvl) - exp.leadingZeroBitCount) }
		set { exp = Self.minimumExp(for: min(newValue, maxLvl)) }
	}

	var subLvl: UInt8 {
		let lvl = lvl
		guard lvl < maxLvl else { return 0 }
		let start = Self.minimumExp(for: lvl)
		let span = Self.minimumExp(for: lvl + 1) - start
		return UInt8(UInt16(exp - start) * 10 / UInt16(span))
	}

	func atk(_ dst: Unit) -> UInt8 {
		switch dst.type.targetType {
		case .soft: softAtk > 0 ? softAtk + lvl : 0
		case .hard: hardAtk > 0 ? hardAtk + lvl : 0
		case .air: airAtk > 0 ? airAtk + lvl : 0
		case .naval: navAtk > 0 ? navAtk + lvl : 0
		}
	}

	func def(_ src: Unit) -> UInt8 {
		(src.isAir ? airDef : groundDef) + lvl
	}

	var value: UInt16 {
		(typeValue + traitValue + statsValue) * UInt16(4 + lvl) / 5
	}

	private var typeValue: UInt16 {
		switch type.moveType {
		case .leg: 1
		case .wheel: 22
		case .track: 47
		case .air: 68
		case .naval: 100
		}
	}

	private var traitValue: UInt16 {
		UInt16(traits.rawValue.nonzeroBitCount) * 22
		+ UInt16(skills.rawValue.nonzeroBitCount) * 22
		+ (isAA ? 47 : 0)
		+ (isArt ? 33 : 0)
		+ (isArmor ? 22 : 0)
	}

	private var statsValue: UInt16 {
		UInt16(softAtk) * 4
		+ UInt16(hardAtk) * 5
		+ UInt16(airAtk) * 6
		+ UInt16(navAtk) * 6
		+ UInt16(groundDef) * 4
		+ UInt16(airDef) * 4
		+ UInt16(ini) * 4
		+ UInt16(mov) * 6
		+ UInt16(rng * rng) * 4
	}

	var aux: Self {
		modifying(self) { u in u[.aux] = true }
	}

	var veteran: Self { lvl(2) }

	func lvl(_ lvl: UInt8) -> Self {
		modifying(self) { u in u.lvl = lvl }
	}

	func upgraded(to model: UnitModel) -> Self {
		modifying(self) { u in
			u.model = model
			u.reset()
		}
	}

	func upgradeCost(to model: UnitModel) -> UInt16 {
		UnitStats.table[Int(model.rawValue)].cost
	}
}

extension Unit {

	mutating func reset() {
		hp = maxHP
		ap = maxAP
		mp = maxMP
		ammo = maxAmmo
		ent = 0
		armOverwatch()
	}

	mutating func armOverwatch() {
		self[.overwatch] = isAA && canMove
	}

	@discardableResult
	mutating func heal(_ amount: UInt8) -> UInt8 {
		hp.increment(
			by: amount,
			cap: maxHP
		)
	}

	mutating func promote(using d20: inout D20) {
		let all = [8 of Skills].init { i in Skills(rawValue: 1 << i) }
		let cnt = skills.rawValue.nonzeroBitCount

		if Int(lvl) * 2 > cnt, d20(.min, 2) > 9 + cnt * 3 - Int(lvl) * 2,
		   let rnd = all.compactMap({ $0 }).randomElement(using: &d20)
		{
			skills.insert(rnd)
		}
	}
}

@frozen public enum UnitType: UInt8, Hashable, Sendable {
	case supply, inf,
		 art, wheelArt, trackArt,
		 aa, wheelAA, trackAA,
		 lightWheel, lightTrack, heavyTrack,
		 heli, fighter, cas,
		 cargo, destroyer, cruiser
}

@frozen public enum MoveType: UInt8, Hashable, Sendable {
	case leg, wheel, track, air, naval
}

@frozen public enum TargetType: UInt8, Hashable, Sendable {
	case soft, hard, air, naval
}

public extension UnitType {

	var moveType: MoveType {
		switch self {
		case .inf, .art, .aa: .leg
		case .supply, .wheelArt, .wheelAA, .lightWheel: .wheel
		case .trackArt, .trackAA, .lightTrack, .heavyTrack: .track
		case .heli, .fighter, .cas: .air
		case .cargo, .destroyer, .cruiser: .naval
		}
	}

	var targetType: TargetType {
		switch self {
		case .inf, .supply, .art, .aa, .wheelAA, .wheelArt: .soft
		case .trackArt, .trackAA, .lightWheel, .lightTrack, .heavyTrack: .hard
		case .heli, .fighter, .cas: .air
		case .cargo, .destroyer, .cruiser: .naval
		}
	}

	var isArt: Bool {
		switch self {
		case .art, .wheelArt, .trackArt, .cruiser: true;
		default: false
		}
	}

	var isAA: Bool {
		switch self {
		case .aa, .wheelAA, .trackAA, .fighter, .destroyer: true;
		default: false
		}
	}

	var isAir: Bool {
		switch self {
		case .heli, .fighter, .cas: true
		default: false
		}
	}

	var isNaval: Bool {
		switch self {
		case .cargo, .destroyer, .cruiser: true
		default: false
		}
	}
}

@frozen public enum UnitModel: UInt8, Codable, Hashable {
	case none = 0
	case m35 = 1, riflemen = 2, ranger = 3, combatEngineers = 4, delta = 5, alliedFPV = 6,
		 m2A2 = 7, m113 = 8, m48 = 9, m1A1 = 10, m1A2 = 11, m198 = 12, m777 = 13, m109 = 14, m147 = 15,
		 m167 = 16, patriot = 17, mh6 = 18, f16 = 19, f35 = 20, mq9 = 21,
		 bobHope = 22, arleighBurke = 23, ticonderoga = 24
	case manKat1 = 25, jaeger = 26, pioneers = 27, ksk = 28, p1sun = 29,
		 fennek = 30, boxer = 31, marder = 32, cv9035 = 33, strf90 = 34, kf41 = 35,
		 fh70 = 36, pzh = 37, rch155 = 38, mars = 39,
		 leo1a5 = 40, leo2a4 = 41, leo2a7 = 42, strv122 = 43, kf51 = 44,
		 bofors = 45, nasams = 46, lvkv90 = 47,
		 skeldar = 48, skeldarm = 49, nh90 = 50, gripen = 51,
		 karelDoorman = 52, type45 = 53, deZevenProvincien = 54
	case ural4320 = 55, militia = 56, motorRifles = 57, sappers = 58, speznas = 59, sovietFPV = 60,
		 brdm2 = 61, mtLb = 62, bmp = 63, t55 = 64, t72 = 65, t90m = 66, art105 = 67, d20 = 68, sp105 = 69,
		 zu23 = 70, neva = 71, s300 = 72, tunguska = 73,
		 mi8 = 74, mi24 = 75, orlan = 76, mig29 = 77, su57 = 78, su25 = 79, su27 = 80,
		 ropucha = 81, sovremenny = 82, slava = 83
}
