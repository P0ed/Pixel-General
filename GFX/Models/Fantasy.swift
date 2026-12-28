public enum Fantasy: String, CaseIterable, Sendable {
	case spearman = "Spearman"
	case swordsman = "Swordsman"
	case archer = "Archer"
	case knight = "Knight"
	case pyromancer = "Pyromancer"
	case warden = "Warden"
	case bladedancer = "Bladedancer"
	case longbowman = "Longbowman"
	case stagRider = "Stag Rider"
	case windcaller = "Windcaller"
	case grunt = "Grunt"
	case mauler = "Mauler"
	case bowhunter = "Bowhunter"
	case wolfRider = "Wolf Rider"
	case shaman = "Shaman"
	case spearguard = "Spearguard"
	case stalker = "Stalker"
	case headhunter = "Headhunter"
	case raptorRider = "Raptor Rider"
	case hexer = "Hexer"

	public var model: Model {
		switch self {
		case .spearman, .swordsman, .archer, .knight, .pyromancer,
			.warden, .bladedancer, .longbowman, .stagRider, .windcaller:
			mounted ? mount + (body + head + equipment).translated(by: V3(-2, 0, 7)) : body + head + equipment
		case .grunt: Orcs.grunt
		case .mauler: Orcs.mauler
		case .bowhunter: Orcs.bowhunter
		case .wolfRider: Orcs.wolfRider
		case .shaman: Orcs.shaman
		case .spearguard: Trolls.spearguard
		case .stalker: Trolls.stalker
		case .headhunter: Trolls.headhunter
		case .raptorRider: Trolls.raptorRider
		case .hexer: Trolls.hexer
		}
	}

	private var elf: Bool {
		switch self {
		case .warden, .bladedancer, .longbowman, .stagRider, .windcaller: true
		default: false
		}
	}
	private var mounted: Bool { self == .knight || self == .stagRider }
	private var caster: Bool { self == .pyromancer || self == .windcaller }
	private var bow: Bool { self == .archer || self == .longbowman }
	private var mail: Bool { self == .spearman || self == .swordsman || self == .warden || self == .knight }

	private var body: Model {
		var parts: [Solid] = []
		let cloth: UInt8 = mail ? 203 : caster ? 236 : 148
		let reach: Float = bow ? 13 : caster ? 11 : 6
		for side: Float in [-1, 1] {
			let x: Float = mounted ? 1 : -2 * side
			let y = side * (mounted ? 6 : 3)
			parts += [
				box(length: 6, width: 3.6, z: 0...3.5, x: x + 1, y: y, tone: 75),
				barrel(from: at(x, y, 3), to: at(0, y, 14), caliber: 3.6, tone: 118),
				cylinder(at: at(0, 5*side, 21), radius: 2.8, length: 4, axis: .z, tone: mail ? 245 : cloth),
				barrel(from: at(0, 5*side, 21), to: at(2, 5*side, 16), caliber: 3.5, tone: cloth),
			]
			let hand = at(side == -1 ? reach : 6, side == -1 && (caster || bow) ? -2 : 5 * side, 18)
			parts.append(barrel(from: at(2, 5*side, 16), to: hand, caliber: 3, tone: cloth))
			parts.append(cylinder(at: hand, radius: 1.8, length: 3.4, axis: .z, tone: 226))
		}
		parts += [
			armour(length: 8, width: 10, z: 12...23, side: 0.6, corner: 1.4, tone: cloth),
			box(length: 8.5, width: 10.5, z: 13...15, tone: 66),
			box(length: 1, width: 3, z: 13...15, x: 4.5, tone: 245),
		]
		if caster {
			parts.append(armour(length: 13, width: 15, z: 1...13, front: 3, rear: 3, side: 3, corner: 2, tone: cloth))
		}
		if elf || caster || self == .knight {
			parts.append(armour(length: 9, width: 16, z: (mounted ? 10 : 4)...23,
				x: -7, rear: 7, side: 3, corner: 1, tone: self == .windcaller ? 218 : 102))
		}
		return Model(parts)
	}

	private var head: Model {
		var parts = [
			cylinder(at: at(1, 0, 26), radius: 3.8, length: 6, axis: .z, tone: 240),
			box(length: 1, width: 6, z: 26...27.5, x: 4.7, tone: 47),
		]
		if elf {
			for side: Float in [-1,1] {
				parts.append(wedge(length: 6, width: 2.5, z: 26...31, x: -1, y: side*4.6, rising: .xMinus, tone: 246))
			}
			parts.append(barrel(from: at(-3,0,29), to: at(-11,0,24), caliber: 4, tone: 230))
		}
		if mail {
			parts += [
				cylinder(at: at(0,0,28), radius: 5, length: 1.6, axis: .z, tone: 165),
				armour(length: 9, width: 9, z: 28...32, front: 2, rear: 1.5, side: 2, corner: 1.5, tone: 250),
				box(length: 1.6, width: 1.6, z: 24...29, x: 5, tone: 223),
			]
			if self == .knight || self == .swordsman {
				parts.append(barrel(from: at(0,0,32), to: at(-7,0,34), caliber: 3.5, tone: 92))
			}
		} else if self == .pyromancer {
			parts.append(cylinder(at: at(0,0,28.5), radius: 8, length: 1.5, axis: .z, tone: 125))
			parts.append(.pyramid(from: at(-6,-6,29), to: at(6,6,40), tone: 166))
		} else {
			parts.append(armour(length: 9, width: 9, z: 28...32, front: 1, side: 2, corner: 2, tone: elf ? 232 : 125))
			parts.append(box(length: 4, width: 8, z: 23...29, x: -2.5, tone: elf ? 212 : 125))
		}
		return Model(parts)
	}

	private var equipment: Model {
		if bow {
			let span: Float = elf ? 15 : 11
			let top = at(9,-2,18+span), bottom = at(9,-2,18-span)
			return Model([
				barrel(from: bottom, to: at(13,-2,14), caliber: 2, tone: 96),
				barrel(from: at(13,-2,14), to: at(13,-2,22), caliber: 2, tone: 175),
				barrel(from: at(13,-2,22), to: top, caliber: 2, tone: 96),
				barrel(from: at(-6,-4,12), to: at(-9,-4,25), caliber: 4.5, tone: 121),
				barrel(from: at(-9,-4,25), to: at(-11,-4,31), caliber: 2, tone: 232),
			], lines: [
				Line(from: top, to: bottom, tone: 67),
				Line(from: at(9,-2,18), to: at(21,-2,18), tone: 235),
			])
		}
		if caster {
			var staff = Model(barrel(from: at(11,-2,1), to: at(11,-2,31), caliber: 2, tone: 84))
			if self == .pyromancer {
				staff.add(cylinder(at: at(11,-2,31), radius: 3.5, length: 4, axis: .z, tone: 250))
				staff.add(.pyramid(from: at(8,-5,33), to: at(14,1,37), tone: 235))
			} else {
				for x: Float in [-1,1] {
					staff.add(barrel(from: at(11,-2,30), to: at(11+x*5,-2,34), caliber: 2, tone: 178))
				}
				staff.add(cylinder(at: at(11,-2,34), radius: 2, length: 4, axis: .z, tone: 255))
			}
			return staff
		}
		if self == .bladedancer {
			return Model([
				barrel(from: at(5,-5,18), to: at(14,-5,12), caliber: 2.8, tone: 245),
				barrel(from: at(6,5,18), to: at(15,5,25), caliber: 2.8, tone: 245),
				cylinder(at: at(7,5,19), radius: 2.6, length: 1.2, axis: .x, tone: 88),
				cylinder(at: at(6,-5,17), radius: 2.6, length: 1.2, axis: .x, tone: 88),
			])
		}
		var gear = Model([])
		if !elf {
			gear.add(cylinder(at: at(6,-5,17), radius: self == .swordsman ? 8 : 6, length: 2, axis: .x, tone: 203))
			gear.add(cylinder(at: at(7,-5,17), radius: 4.8, length: 1.4, axis: .x, tone: 93))
			gear.add(cylinder(at: at(8,-5,17), radius: 2.1, length: 1.5, axis: .x, tone: 252))
		}
		switch self {
		case .swordsman:
			gear.add(barrel(from: at(5,5,16), to: at(9,5,22), caliber: 2, tone: 80))
			gear.add(barrel(from: at(5,5,23), to: at(11,5,19), caliber: 2, tone: 170))
			gear.add(barrel(from: at(8,5,21), to: at(16,5,33), caliber: 3, tone: 252))
		case .knight:
			gear.add(barrel(from: at(4,5,15), to: at(10,5,26), caliber: 2, tone: 81))
			gear.add(cylinder(at: at(10,5,26), radius: 4, length: 6, axis: .z, tone: 222))
			gear.add(box(length: 10, width: 2, z: 25...27, x: 10, y: 5, tone: 159))
		default:
			let tip: Float = self == .warden ? 17 : 22
			let height: Float = self == .warden ? 32 : 23
			gear.add(barrel(from: at(12-tip,5,36-height), to: at(tip,5,height), caliber: 1.8, tone: 98))
			gear.add(barrel(from: at(tip-4,5,height-1), to: at(tip+1,5,height+1), caliber: 3.2, tone: 243))
		}
		return gear
	}

	private var mount: Model {
		let coat: UInt8 = elf ? 191 : 138
		var parts = [
			armour(length: 26, width: 11, z: 10...21, front: 2, rear: 2, side: 1, corner: 3, tone: coat),
			barrel(from: at(8,0,18), to: at(13,0,26), caliber: 7, tone: coat),
			barrel(from: at(12,0,26), to: at(20,0,22), caliber: 6, tone: coat),
			barrel(from: at(-12,0,18), to: at(-18,0,elf ? 14 : 6), caliber: 3.8, tone: 75),
			box(length: 2, width: 8, z: 24...26, x: 15, tone: 60),
		]
		for side: Float in [-1,1] {
			for x: Float in [-9,9] {
				let hoof = at(x+2*side,4*side,1)
				parts.append(barrel(from: hoof, to: at(x,4*side,14), caliber: 3.4, tone: coat))
				parts.append(cylinder(at: hoof, radius: 2, length: 2, axis: .z, tone: 54))
			}
			parts.append(wedge(length: 3, width: 2, z: 27...31, x: 12, y: 2*side, rising: .xMinus, tone: coat))
			if elf {
				parts.append(barrel(from: at(13,4*side,27), to: at(7,4*side,36), caliber: 2, tone: 239))
				parts.append(barrel(from: at(10,4*side,31), to: at(13,4*side,34), caliber: 1.7, tone: 239))
			}
		}
		return Model(parts)
	}
}
