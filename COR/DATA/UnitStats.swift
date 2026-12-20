public struct UnitStats: Sendable {
	public var type: UnitType = .supply
	public var tier: UInt8 = 0
	public var mov: UInt8 = 0
	public var rng: UInt8 = 0
	public var ammo: UInt8 = 0
	public var ini: UInt8 = 0
	public var softAtk: UInt8 = 0
	public var hardAtk: UInt8 = 0
	public var airAtk: UInt8 = 0
	public var navAtk: UInt8 = 0
	public var groundDef: UInt8 = 0
	public var airDef: UInt8 = 0
	public var traits: Traits = []
	public var cost: UInt16 = 0
}

public struct Traits: OptionSet, Equatable, Sendable {
	public var rawValue: UInt16

	public init(rawValue: UInt16) {
		self.rawValue = rawValue
	}
}

public extension Traits {
	static var transport: Self 		{ .init(rawValue: 1 << 0x0) }
	static var elite: Self 			{ .init(rawValue: 1 << 0x1) }
	static var engineer: Self 		{ .init(rawValue: 1 << 0x2) }
	static var optics: Self 		{ .init(rawValue: 1 << 0x3) }
	static var radar: Self 			{ .init(rawValue: 1 << 0x4) }
	static var noRetaliation: Self 	{ .init(rawValue: 1 << 0x5) }
	static var pillage: Self 		{ .init(rawValue: 1 << 0x6) }
	static var bash: Self 			{ .init(rawValue: 1 << 0x7) }
	static var slow: Self			{ .init(rawValue: 1 << 0x8) }
}

private extension UnitStats {

	static let truck = UnitStats(
		type: .supply,
		mov: 8,
		groundDef: 3,
		airDef: 1,
		traits: .transport,
		cost: 80
	)
	static let lineInfantry = UnitStats(
		type: .inf,
		tier: 1,
		mov: 3,
		rng: 1,
		ammo: 6,
		ini: 5,
		softAtk: 8,
		hardAtk: 3,
		navAtk: 1,
		groundDef: 6,
		airDef: 5,
		cost: 120
	)
	static let engineer = UnitStats(
		type: .inf,
		tier: 2,
		mov: 3,
		rng: 1,
		ammo: 6,
		ini: 5,
		softAtk: 9,
		hardAtk: 6,
		airAtk: 2,
		navAtk: 2,
		groundDef: 7,
		airDef: 6,
		traits: .engineer,
		cost: 220
	)
	static let towedArtillery = UnitStats(
		type: .art,
		tier: 1,
		mov: 2,
		rng: 3,
		ammo: 6,
		ini: 3,
		softAtk: 11,
		hardAtk: 7,
		navAtk: 5,
		groundDef: 5,
		airDef: 4,
		cost: 150
	)
	static let fpvOperator = UnitStats(
		type: .inf,
		tier: 2,
		mov: 3,
		rng: 4,
		ammo: 4,
		ini: 5,
		softAtk: 8,
		hardAtk: 11,
		navAtk: 5,
		groundDef: 6,
		airDef: 5,
		traits: [.noRetaliation],
		cost: 249
	)
	static let towedAA = UnitStats(
		type: .aa,
		mov: 2,
		rng: 1,
		ammo: 6,
		ini: 6,
		softAtk: 7,
		hardAtk: 7,
		airAtk: 11,
		navAtk: 3,
		groundDef: 6,
		airDef: 7,
		cost: 193
	)
	static let cargo = UnitStats(
		type: .cargo,
		tier: 1,
		mov: 6,
		ini: 1,
		groundDef: 4,
		airDef: 3,
		traits: .transport,
		cost: 270
	)
	static let destroyer = UnitStats(
		type: .destroyer,
		tier: 1,
		mov: 8,
		rng: 2,
		ammo: 9,
		ini: 8,
		softAtk: 10,
		hardAtk: 10,
		airAtk: 10,
		navAtk: 12,
		groundDef: 8,
		airDef: 9,
		traits: [.radar, .optics],
		cost: 560
	)
	static let cruiser = UnitStats(
		type: .cruiser,
		tier: 1,
		mov: 7,
		rng: 4,
		ammo: 12,
		ini: 7,
		softAtk: 12,
		hardAtk: 10,
		airAtk: 6,
		navAtk: 14,
		groundDef: 10,
		airDef: 8,
		traits: [.optics],
		cost: 910
	)
}

public extension UnitStats {

	static let table = [256 of UnitStats] { i in
		switch UnitModel(rawValue: UInt8(i)) {
		case nil, .none?: .init()

		case .manKat1, .m35, .ural4320: .truck
		case .jaeger, .riflemen, .motorRifles: .lineInfantry
		case .pioneers, .combatEngineers, .sappers: .engineer
		case .alliedFPV, .sovietFPV: .fpvOperator
		case .fh70, .m198, .d20: .towedArtillery
		case .bofors, .m167, .zu23: .towedAA
		case .karelDoorman, .bobHope, .ropucha: .cargo
		case .type45, .arleighBurke, .sovremenny: .destroyer
		case .deZevenProvincien, .ticonderoga, .slava: .cruiser

		// Allies
		case .ranger: .ranger
		case .delta: .delta
		case .m2A2: .m2A2
		case .m113: .m113
		case .m48: .m48
		case .m1A1: .m1A1
		case .m1A2: .m1A2
		case .m777: .m777
		case .m109: .m109A7
		case .m147: .m147
		case .patriot: .patriot
		case .mh6: .mh6
		case .f16: .f16
		case .f35: .f35
		case .mq9: .mq9

		// Axis
		case .ksk: .ksk
		case .p1sun: .p1sun
		case .fennek: .fennek
		case .boxer: .boxer
		case .marder: .marder
		case .strf90: .strf90
		case .kf41: .kf41
		case .cv9035: .cv9035
		case .pzh: .pzh
		case .rch155: .rch155
		case .mars: .mars
		case .leo1a5: .leo1a5
		case .leo2a4: .leo2a4
		case .leo2a7, .strv122: .leo2a7
		case .kf51: .kf51
		case .nasams: .nasams
		case .lvkv90: .lvkv90
		case .skeldar: .skeldar
		case .skeldarm: .skeldarm
		case .nh90: .nh90
		case .gripen: .gripen

		// Soviet
		case .militia: .militia
		case .speznas: .speznas
		case .brdm2: .brdm2
		case .mtLb: .mtLb
		case .bmp: .bmp
		case .t55: .t55
		case .t72: .t72
		case .t90m: .t90m
		case .art105: .art105
		case .sp105: .sp105
		case .neva: .neva
		case .s300: .s300
		case .tunguska: .tunguska
		case .mi8: .mi8
		case .mi24: .mi24
		case .orlan: .orlan
		case .mig29: .mig29
		case .su57: .su57
		case .su25: .su25
		case .su27: .su27
		}
	}
}
