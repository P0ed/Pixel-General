private extension Material {
	static let orc = matte(0x84BC4B)
	static let jaw = matte(0xA6CC61)
	static let troll = matte(0x58CFCC)
	static let fin = matte(0xF36135)
}

extension Sculpture {
	mutating func orc(_ unit: Fantasy) {
		let armored = unit == .mauler || unit == .wolfRider
		let mounted = unit == .wolfRider
		let mystic = unit == .shaman
		if mounted {
			wolf()
			offset = V3(-3,0,4)
		}
		for s: Float in [-1,1] {
			let foot = mounted ? V3(2,s * 7,3) : V3(-s * 2.8,s * 5,0)
			let knee = mounted ? V3(4,s * 7,9) : V3(1 - s * 1.8,s * 5.2,7)
			leg(V3(-1,s * 3,13), knee, foot, thigh: .orc, shin: armored ? .iron : .boot, radius: 2.78)
		}
		if !mounted {
			layer(mystic ? .linen : .boot, V3(-1,0,8), V3(-1,0,13), 5.7, 4.68, width: 1.48)
			for s: Float in [-1,1] {
				layer(.team, V3(-1 + 6 * s,0,mystic ? 2 : 5), V3(-1 + 4.8 * s,0,13), 1.5, 1.2, width: 2.45)
			}
		}
		layer(armored ? .iron : .orc, V3(-1,0,12), V3(0,0,22.7), 5.2, 6.4, width: 1.34)
		oval(armored ? .steel : .orc, V3(-1,0,21.5), V3(6.7,8.8,4.62))
		belt(V3(-1,0,13), radius: 5.72, width: 1.36)
		for s: Float in [-1,1] {
			rod(.leather, V3(-6,s * 6,23), V3(-6,-s * 4,14), 1.18)
			rod(.team, V3(-6.9,s * 3,21), V3(-3,s * 5,24.8), 1.7)
			rod(.leather, V3(3,s * 7,23), V3(5,0,15), 1.18)
			let center = V3(0,s * 8.6,22)
			mantle(center, radius: armored ? 5.3 : 4.62, trim: armored ? .steel : .bronze, cap: .team)
			switch unit {
			case .grunt, .wolfRider:
				for x: Float in [-1,1] {
					let spike = center + V3(x * 1.85,s,2.4)
					rod(.ivory, spike, spike + V3(x,s * 2.8,4.6), 1.46, 0)
				}
			case .mauler:
				for x: Float in [-1,0,1] {
					oval(.gold, center + V3(x * 2.45,s * 3.8,2), V3(0.9,0.84,0.86))
				}
			case .shaman:
				for x: Float in [-1,0,1] {
					rod(.ivory, V3(-4,x * 2 + s * 3,23), V3(-10,s * 3 + x * 4,13 - x * s * 2.8), 3.5, 0)
				}
			default: break
			}
		}
		oval(.team, V3(-6.3,0,20), V3(2,3.8,3.6))
		oval(.gold, V3(-8.1,0,20), V3(0.74,1.52,1.52))
		orcHead(unit)
		let right = V3(0,-8,21), left = V3(0,8,21)
		switch unit {
		case .bowhunter:
			let grip = V3(16,-4,18.5), draw = V3(6,-4,18.5)
			arm(right, V3(8,-9,18), grip, sleeve: .orc, cuff: .leather, glove: .jaw, radius: 2.62)
			arm(left, V3(9,5,16), draw, sleeve: .orc, cuff: .leather, glove: .jaw, radius: 2.62)
			bow(grip, draw, span: 12.5, limb: .bark, tips: .ivory)
		case .shaman:
			let grip = V3(13.5,-6,17)
			arm(right, V3(6,-11,15), grip, sleeve: .orc, cuff: .team, glove: .jaw, radius: 2.65)
			arm(left, V3(5,11,16), V3(10,9,21), sleeve: .orc, cuff: .linen, glove: .jaw, radius: 2.65)
			staff(grip, element: .lightning)
		case .mauler:
			let grip = V3(10,-4,16), head = V3(14,-5,25)
			let shaft = head - grip
			arm(right, V3(5,-10,15), grip, sleeve: .orc, cuff: .iron, glove: .jaw, radius: 3)
			arm(left, V3(8,7,14), grip - shaft * 0.48, sleeve: .orc, cuff: .team, glove: .jaw, radius: 3)
			rod(.wood, grip - shaft, head, 1.43)
			rod(.iron, head - V3(0,5,0), head + V3(0,5,0), 4.8)
			for s: Float in [-1,1] {
				rod(.gold, head + V3(0,2.5 * s,0), head + V3(0,4 * s,0), 5)
				rod(.steel, head + V3(0,4 * s,0), head + V3(0,6 * s,0), 5.33, 4.6)
				rod(.iron, head + V3(0,6 * s,0), head + V3(0,6.6 * s,0), 3)
			}
			oval(.ember, head + V3(0,0,4.7), V3(1.48,1.48,0.73))
		default:
			let grip = V3(8,-8,14)
			arm(right, V3(3,-11,16), grip, sleeve: .orc, cuff: .team, glove: .jaw, radius: 2.85)
			arm(left, V3(3,10,16), mounted ? V3(9,6,16) : V3(7,10,11), sleeve: .orc, cuff: .team, glove: .jaw, radius: 2.85)
			let head = V3(13,-7,mounted ? 22 : 24)
			rod(.wood, grip - (head - grip) * 0.75, head + V3(0.6,0,1), 1.14)
			rod(.bronze, head - V3(1.5,0,2), head + V3(1,0,1.6), 1.94)
			rod(.iron, head - V3(4,0,-2), head + V3(4.5,0,-2), 1.6, 5.8, flat: 0.26)
			rod(.silver, head + V3(4.4,0,-2), head + V3(6.55,0,-3), 5.88, 6.8, flat: 0.22)
			oval(.gold, head, V3(1.6,2.4,1.6))
		}
	}

	private mutating func orcHead(_ unit: Fantasy) {
		oval(.orc, V3(4.4,0,26), V3(5.3,5.25,5.1))
		oval(.jaw, V3(7.84,0,23.5), V3(4.25,4.64,2.83))
		oval(.boot, V3(10.3,0,25), V3(2.2,3.9,0.57))
		oval(.orc, V3(10,0,26.1), V3(1.62,1.97,1.2))
		for s: Float in [-1,1] {
			rod(.orc, V3(2,s * 4,27), V3(-2,s * 8,30.5), 1.94, 0)
			oval(.gold, V3(1,s * 6,27), V3(0.89,0.8,1.28))
			oval(.ink, V3(8.9,s * 2.45,27.47), V3(1.12,1.68,1.1))
			oval(.ember, V3(9.8,s * 2.37,27.45), V3(0.52,0.8,0.6))
			rod(.orc, V3(9.6,s * 0.7,28), V3(8.3,s * 4.8,29.3), 1, 1.46)
			rod(.ivory, V3(11.16,s * 3,23.7), V3(12.4,s * 3.66,28.75), 1.17, 0)
		}
		switch unit {
		case .bowhunter:
			oval(.boot, V3(1,0,28), V3(6.3,6.3,4.45))
			layer(.team, V3(3,0,29), V3(0,0,33), 6.5, 3.6)
			rod(.team, V3(0,0,31), V3(-8.5,0,30), 3.15, 0)
		case .mauler, .wolfRider:
			layer(unit == .wolfRider ? .team : .iron, V3(4,0,29), V3(2,0,33), 5.9, 3.6)
			rod(.bronze, V3(-1,0,33), V3(10,0,29.8), 1.38)
			for s: Float in [-1,1] {
				let horn = V3(1,s * 6.5,32)
				rod(.linen, V3(3,s * 3.5,30), horn, 1.72, 1.3)
				rod(.ivory, horn, V3(3,s * 8.6,35.6), 1.4, 0)
			}
		case .shaman:
			oval(.ivory, V3(2,0,29.5), V3(6.55,5.9,4.3))
			oval(.linen, V3(7,0,31), V3(4.3,3.4,2.36))
			oval(.ink, V3(10.4,0,31), V3(1.47,2,1.3))
			for s: Float in [-1,1] {
				rod(.ivory, V3(0,s * 3.8,31), V3(-3,s * 6.8,38), 2.46, 0)
				oval(.ink, V3(6,s * 4,31.9), V3(1,0.94,0.93))
				rod(.ivory, V3(9,s * 2.75,30), V3(9,s * 3.65,27.3), 0.72, 0)
			}
		default:
			rod(.ink, V3(5,0,30), V3(1,0,34), 2.4, 1.85)
			rod(.gold, V3(2,0,33), V3(1,0,34), 2.3)
			rod(.ink, V3(1,0,34), V3(-6,0,33), 2.32, 0)
		}
	}
}

extension Sculpture {
	mutating func troll(_ unit: Fantasy) {
		let mounted = unit == .raptorRider
		let crouching = unit == .stalker
		let mystic = unit == .hexer
		if mounted {
			raptor()
			offset = V3(-4,0,3.8)
		}
		for s: Float in [-1,1] {
			let foot: V3, knee: V3
			if mounted {
				foot = V3(2,s * 6.35,4)
				knee = V3(4.5,s * 6,10.45)
			} else {
				let stride: Float = crouching || unit == .headhunter ? 6.4 : 3.4
				foot = V3(s * stride,s * 4.2,0)
				knee = V3(s * stride * 0.8 + 1.8,s * 4.7,crouching ? 6 : 8.5)
			}
			leg(V3(-1,3 * s,crouching ? 10 : 15), knee, foot, thigh: .troll, shin: .troll, radius: 2.03)
		}
		if crouching { offset.z = -5 }
		if mystic {
			layer(.plum, V3(-1,0,4), V3(-1,0,16), 6.5, 3.7, width: 1.25)
			layer(.linen, V3(-1,0,5), V3(-1,0,6.36), 6.48, 6, width: 1.25)
			cape(.plum, hem: .linen, bottom: 7)
		} else if !mounted {
			layer(.boot, V3(-1,0,11), V3(-1,0,16), 4.4, 3.25, width: 1.43)
			for s: Float in [-1,1] {
				layer(.team, V3(-1 + 5.5 * s,0,7.8), V3(-1 + 3.6 * s,0,16), 1.1, 1.4, width: 2.38)
			}
		}
		let hide: Material = mystic ? .plum : crouching ? .ink : .troll
		layer(hide, V3(-1,0,15), V3(2,0,24), 3.7, 4.55, width: 1.37)
		oval(hide, V3(1,0,23), V3(5,6.8,3.3))
		belt(V3(-0.9,0,15.3), radius: 4, width: 1.36)
		for s: Float in [-1,1] {
			let p = V3(1,s * 6.1,23.5)
			mantle(p, radius: 3.52, trim: .linen, cap: .team)
			rod(.linen, V3(5.76,0,20.5), V3(3.92,s * 5,24), 0.79)
			if unit == .spearguard || mounted {
				rod(.ivory, p + V3(0,s * 1.8,1), p + V3(-3,s * 4.5,5), 1.27, 0)
			}
		}
		if mystic || unit == .headhunter { skull(V3(5.7,0,20)) }
		layer(.team, V3(1,0,23.6), V3(2,0,26), 5.65, 5.55)
		let right = V3(1,-6,23), left = V3(1,6,23)
		switch unit {
		case .stalker:
			for s: Float in [-1,1] {
				let hand = V3(10,s * 8,16 + s * 2)
				arm(V3(1,s * 6,23), V3(5,s * 9,17), hand, sleeve: .troll, cuff: .boot, glove: .troll)
				let hook = hand + V3(8,0,0.5)
				rod(.boot, hand - V3(2,0,0), hook, 0.83)
				rod(.gold, hand + V3(2,0,-2.36), hand + V3(2,0,2.36), 0.78)
				rod(.silver, hand + V3(2.5,0,0), hook, 1.23, 1.84, flat: 0.61)
				rod(.jade, hook, hook + V3(1,0,6.5), 1.9, 0, flat: 0.57)
				rod(.team, V3(0,s * 2,24.5), V3(-12,s * 5,22 + 3 * s), 2.6, 0, flat: 0.58)
			}
		case .headhunter:
			let grip = V3(-6,-8,27)
			arm(right, V3(-4,-9,21), grip, sleeve: .troll, cuff: .leather, glove: .troll)
			arm(left, V3(7,7,21), V3(14,8,21), sleeve: .troll, cuff: .linen, glove: .troll)
			spear(grip, V3(1,0,0.14), reach: 23, blade: .silver)
			for s: Float in [-1,1] {
				let end = V3(-10,s * 5,30)
				rod(.wood, V3(-3,s,12), end, 0.83)
				rod(.ivory, end, end + V3(-2,s,5), 1.75, 0)
			}
		case .hexer:
			let grip = V3(13,-6,17)
			arm(right, V3(6,-9,17), grip, sleeve: .troll, cuff: .gold, glove: .troll)
			arm(left, V3(6,10,18), V3(10,9,21), sleeve: .troll, cuff: .gold, glove: .troll)
			staff(grip, element: .water)
		default:
			let grip = V3(9,-6,18)
			arm(right, V3(4,-9,17), grip, sleeve: .troll, cuff: .leather, glove: .troll)
			arm(left, V3(4,8,18), V3(8,6,17), sleeve: .troll, cuff: .leather, glove: .troll)
			if !mounted { shield(V3(10,7,17), radius: 6.94, rim: .wood, boss: .ivory) }
			spear(grip, mounted ? V3(0.82,0,0.58) : V3(0.53,0,0.85), reach: 17, blade: .ivory, fins: true)
		}
		trollHead(unit)
	}

	private mutating func trollHead(_ unit: Fantasy) {
		let mystic = unit == .hexer, stalker = unit == .stalker
		if stalker { offset = offset + V3(2,0,-1.7) }
		rod(.troll, V3(2,0,24), V3(6,0,29), 3)
		oval(.troll, V3(5.6,0,28.5), V3(4.42,4.27,4.47))
		oval(stalker ? .ink : .troll, V3(8.7,0,26), V3(3.54,3.85,2.57))
		if mystic {
			oval(.linen, V3(9.2,0,29.3), V3(2.2,5.5,6.3))
			rod(.ivory, V3(10.3,0,29.4), V3(11,0,21.5), 2.6, 0.3)
			oval(.sky, V3(11.25,0,32.4), V3(0.71,1.3,1.35))
		}
		for s: Float in [-1,1] {
			let ear = V3(1.7,s * 6,30)
			rod(.troll, V3(5,s * 3,28), ear, 1.67, 1.5)
			rod(.troll, ear, V3(-4,s * 8.4,33), 1.53, 0)
			oval(.gold, ear + V3(0,0,-1.4), V3(0.87,0.89,1.58))
			let eye = V3(mystic ? 11 : 9.4,s * 2.46,29)
			oval(.ink, eye, V3(0.96,1.61,1.34))
			oval(mystic ? .sky : .ember, eye + V3(0.79,0,0), V3(0.51,0.89,0.61))
			rod(.linen, V3(10.6,s * 2.92,25), V3(12.85,s * 4,27.7), 1.24, 0.95)
			rod(.ivory, V3(12.85,s * 4,27.7), V3(13.45,s * 4.5,31), 0.95, 0)
			if mystic {
				rod(.fin, V3(7,s * 3,32), V3(4,s * 9.4,37.4), 2.36, 0)
				rod(.team, V3(6,s * 3,32), V3(2,s * 5,40), 2.5, 0)
			}
		}
		if !mystic {
			rod(.troll, V3(9,0,30), V3(12.45,0,26.8), 1.57, 0.77)
			layer(.team, V3(5.36,0,30), V3(5,0,31.9), 4.94, 4.46)
		}
		let height: Float = stalker ? 34 : unit == .raptorRider ? 36 : 38
		for i: Float in [0,1,2,3] {
			let base = V3(8 - i * 2,0,31)
			let tip = V3(6 - i * (stalker ? 5 : 3.8),0,height - i * 0.82)
			rod(stalker ? .plum : .fin, base, tip, 2.23, 0.15, flat: 0.71)
		}
	}
}
