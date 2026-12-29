private let modelScale: Float = 0.91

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
		var figure = Sculpture(scale: 1.5 * modelScale)
		switch self {
		case .spearman, .swordsman, .archer, .knight, .pyromancer: figure.humanoid(self, elf: false)
		case .warden, .bladedancer, .longbowman, .stagRider, .windcaller: figure.humanoid(self, elf: true)
		case .grunt, .mauler, .bowhunter, .wolfRider, .shaman: figure.orc(self)
		case .spearguard, .stalker, .headhunter, .raptorRider, .hexer: figure.troll(self)
		}
		return figure.model
	}
}

private extension Sculpture {
	mutating func humanoid(_ unit: Fantasy, elf: Bool) {
		let mounted = unit == .knight || unit == .stagRider
		let caster = unit == .pyromancer || unit == .windcaller
		let mail = unit == .spearman || unit == .swordsman || unit == .knight || unit == .warden
		let fabric: Material = elf ? .pine : .matte(0x413660)
		let trim: Material = elf ? .gold : .silver
		let plate: Material = elf ? .jade : .steel
		if mounted {
			scale = 1.42 * modelScale
			steed(stag: elf)
			offset = V3(-3,0,5)
		}
		for s: Float in [-1, 1] {
			let stride: Float = unit == .bladedancer ? 5 : 2.8
			let foot = mounted ? V3(2,s * 7,3) : V3(s * stride,s * 3.8,0)
			let knee = mounted ? V3(4,s * 6.8,9) : V3(1.4 + s * 1.8,s * 3.8,8.2)
			leg(V3(0,s * 2.8,14), knee, foot, thigh: .ink, shin: mail ? plate : .boot, radius: 2.27)
		}
		if caster {
			layer(fabric, V3(-1,0,0.9), V3(0,0,14), 7.7, 4.3, width: 1.13)
			layer(.gold, V3(-1,0,1.8), V3(-1,0,3), 7.75, 7.42, width: 1.13)
			layer(.team, V3(6,0,1), V3(3.9,0,14), 1.5, 1.1, width: 2.2)
		} else if !mounted {
			layer(fabric, V3(0,0,9), V3(0,0,14), 5, 4.2, width: 1.38)
			layer(.team, V3(4,0,7), V3(3.3,0,14), 1.6, 1.4, width: 1.9)
		}
		let mantleLength: Float = mounted ? 11 : unit == .bladedancer ? 13 : caster ? 2 : 6
		cape(fabric, hem: elf ? .gold : .linen, bottom: mantleLength, spread: caster ? 9 : 7.5)
		layer(mail ? plate : fabric, V3(0,0,13), V3(0,0,22), 4.25, 5, width: 1.2)
		oval(mail ? trim : .team, V3(1,0,20), V3(4.9,6.1,3.8))
		for s: Float in [-1,1] {
			rod(.gold, V3(5.8,0,19), V3(3.9,s * 5,22), 0.62)
		}
		oval(elf ? .sky : .gold, V3(5.85,0,19), V3(0.7,1.45,1.45))
		belt(V3(0,0,14), radius: 4.66, width: 1.25)
		layer(.team, V3(0,0,22), V3(0,0,24), 5.75, 4.9)
		for s: Float in [-1, 1] {
			let center = V3(0,s * 6.8,21.8)
			mantle(center, radius: mail ? 4.25 : 3.45, trim: mail ? .gold : trim, cap: .team)
			if elf && (unit == .warden || caster) {
				rod(caster ? .ivory : .jade, center, V3(-5,s * 10,28), 2.45, 0, flat: 0.62)
			}
		}
		face(unit, elf: elf, mail: mail)
		let left = V3(0,-6.5,21), right = V3(0,6.5,21)
		let cuff: Material = mail ? plate : .leather
		switch unit {
		case .archer, .longbowman:
			let grip = V3(15,3,19.5), draw = V3(6,3,19.5)
			arm(right, V3(7,7,19), grip, sleeve: fabric, cuff: cuff)
			arm(left, V3(7,-4,18), draw, sleeve: fabric, cuff: cuff)
			bow(grip, draw, span: elf ? 15.3 : 12, limb: elf ? .jade : .wood, tips: elf ? .gold : .ivory)
		case .pyromancer, .windcaller:
			let grip = V3(13,5,17)
			arm(right, V3(6,8,16), grip, sleeve: .team, cuff: fabric)
			arm(left, V3(4,-9,17), V3(10,-9,21), sleeve: .team, cuff: fabric, glove: .linen)
			staff(grip, element: elf ? .wind : .fire)
		case .bladedancer:
			let low = V3(5,-9,14), high = V3(6,8,20)
			arm(left, V3(1,-10,17), low, sleeve: .pine, cuff: .jade)
			arm(right, V3(3,9,17), high, sleeve: .pine, cuff: .jade)
			sword(low, V3(20,-9,9), edge: .sky, width: 1.82)
			sword(high, V3(17,8,31), edge: .sky, width: 1.82)
		case .knight, .stagRider:
			arm(left, V3(3,-8,16), V3(8,-4,17), sleeve: fabric, cuff: cuff)
			let grip = V3(6,8,18)
			arm(right, V3(2,9,16), grip, sleeve: fabric, cuff: cuff)
			if elf {
				spear(grip, V3(1,0,0.2), reach: 17, blade: .jade, fins: true)
			} else {
				let head = V3(11,8,26)
				rod(.bark, V3(3.5,8,14), head, 1.14)
				oval(.iron, head, V3(4,4,4.2))
				for dir in [V3(1,0,0), V3(-1,0,0), V3(0,1,0), V3(0,-1,0), V3(0,0,1)] {
					rod(.silver, head + dir * 2, head + dir * 6.1, 1.8, 0)
				}
				rod(.gold, head - V3(0,0,0.8), head + V3(0,0,0.8), 4.35)
			}
		default:
			let hand = V3(8,6,17)
			arm(right, V3(2,8,15.7), hand, sleeve: fabric, cuff: cuff)
			arm(left, V3(2,-8,16), V3(6,-7,17), sleeve: fabric, cuff: cuff)
			if !elf {
				shield(V3(8,-7.3,17), radius: unit == .swordsman ? 8.6 : 6.5, rim: .silver, boss: .gold)
			}
			if unit == .swordsman {
				sword(hand, V3(19,6,32), edge: .silver, width: 2.5)
			} else {
				spear(hand, elf ? V3(0.58,0,1) : V3(1,0,0.55), reach: 17.4, blade: elf ? .jade : .silver, fins: elf)
			}
		}
	}

	mutating func face(_ unit: Fantasy, elf: Bool, mail: Bool) {
		let skin: Material = elf ? .matte(0xD6A0ED) : .matte(0xF5AE72)
		let hair: Material = elf ? .matte(0xFDE4A1) : .leather
		oval(skin, V3(2,0,26.4), V3(4.35,4.54,4.5))
		oval(hair, V3(-1.6,0,27.8), V3(3.4,4.6,5))
		oval(hair, V3(0,0,30), V3(4.8,4.75,2.4))
		oval(skin, V3(6.39,0,26.1), V3(0.96,1,1.23))
		for s: Float in [-1,1] {
			oval(.ink, V3(6,s * 2.28,27.14), V3(0.86,1.52,1.23))
			oval(elf ? .sky : .ivory, V3(6.81,s * 2.04,27.14), V3(0.46,0.72,0.71))
			if elf {
				rod(skin, V3(0,s * 4,27), V3(-6,s * 9.2,31.4), 1.65, 0)
				oval(.gold, V3(-1,s * 5.46,27), V3(0.72,0.72,1.23))
			}
		}
		if mail {
			layer(.iron, V3(0,0,27.8), V3(0,0,29.3), 5.75, 5.8)
			layer(elf ? .jade : .steel, V3(0,0,29), V3(-0.4,0,32.9), 5.7, 3.1)
			layer(.gold, V3(0,0,28.8), V3(0,0,29.65), 5.93, 5.54)
			for s: Float in [-1,1] {
				rod(.steel, V3(1,s * 4.3,29), V3(1.9,s * 4.5,23), 2.1, 1, flat: 0.64)
			}
			rod(.gold, V3(3,0,32.5), V3(6.6,0,26), 1.1, 0.6)
			if unit == .swordsman || unit == .knight {
				layer(.iron, V3(2,0,23.5), V3(3,0,26.8), 3.55, 3.9, width: 1.2)
				for i: Float in [-1,0,1] {
					block(.silver, V3(6.55,i * 1.7,25), V3(0.64,0.85,3.3))
				}
				rod(.gold, V3(0,0,32.4), V3(0,0,34.4), 1.75)
				rod(.team, V3(1,0,34.6), V3(-6,0,35.8), 1.8, 2.7)
				rod(.team, V3(-5.4,0,35.8), V3(-12,0,31), 2.8, 0)
			} else if elf {
				for s: Float in [-1,1] {
					rod(.gold, V3(0,s * 3.8,30), V3(-4,s * 5,37), 1.75, 0)
				}
			} else {
				rod(.team, V3(-4.5,0,31), V3(2,0,33), 1.8, 1.38)
			}
		} else if unit == .pyromancer {
			rod(.ivory, V3(4.1,0,25), V3(7,0,18), 3.4, 0, flat: 1.14)
			layer(.plum, V3(-0.94,0,28.5), V3(-1,0,29.5), 7.8, 7.2)
			layer(.team, V3(-0.3,0,29.5), V3(-2,0,35), 5.7, 3.6)
			layer(.gold, V3(-0.6,0,30.5), V3(-1.1,0,31.7), 5.6, 5.2)
			layer(.team, V3(-2,0,35), V3(-8,0,40), 3.6, 0)
			oval(.ember, V3(5,0,31), V3(1,1.64,1.52))
		} else if unit == .archer || unit == .longbowman {
			oval(elf ? .pine : .leather, V3(-1.9,0,27.5), V3(4.5,5.6,5.55))
			layer(elf ? .pine : .team, V3(0,0,28.6), V3(-3,0,33.3), 5.8, 3.55)
			rod(.team, V3(-3,0,31), V3(-10,0,29.5), 3, 0)
			rod(elf ? .ivory : .moss, V3(0,-4,30), V3(-6,-5,36), 1.5, 0, flat: 0.45)
			layer(elf ? .team : .pine, V3(2,0,23), V3(2.2,0,26.1), 4.25, 4.15)
		} else {
			layer(.team, V3(0,0,28.65), V3(0,0,30.3), 5.2, 5.1)
			oval(.gold, V3(5.25,0,29.6), V3(0.9,1.45,1.56))
			rod(hair, V3(-2,0,31), V3(-8,0,32), 2.2, 3.2)
			rod(hair, V3(-8,0,32), V3(-15,0,24), 3.3, 0)
			if unit == .windcaller {
				for s: Float in [-1,1] {
					rod(.gold, V3(2,s * 3.6,29), V3(-2,s * 5.5,37), 1.55, 0)
					rod(.ivory, V3(0,s * 5,32), V3(-6,s * 7,36), 1.5, 0)
				}
			}
		}
	}
}
