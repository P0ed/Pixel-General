extension Sculpture {
	mutating func arm(_ shoulder: V3, _ elbow: V3, _ hand: V3, sleeve: Material, cuff: Material,
		glove: Material = .boot, radius r: Float = 2
	) {
		let forearm = hand - elbow
		let wrist = elbow + forearm * 0.78
		rod(sleeve, shoulder, elbow, r * 1.18, r)
		oval(sleeve, elbow, V3(r,r,r))
		rod(cuff, elbow, wrist, r * 1.26, r * 0.88)
		rod(.gold, elbow + forearm * 0.59, wrist, r * 1.07, r)
		oval(glove, hand, V3(r * 1.12,r,r * 1.14))
		oval(glove, hand + V3(r * 0.74,0,0.65 * r), V3(r * 0.52,r * 0.55,r * 0.53))
	}

	mutating func leg(_ hip: V3, _ knee: V3, _ foot: V3, thigh: Material, shin: Material, radius r: Float) {
		let ankle = foot + V3(0,0,2.1)
		rod(thigh, hip, knee, r * 1.2, r)
		rod(shin, ankle, knee, r * 0.86, r * 1.04)
		rod(.leather, ankle + (knee - ankle) * 0.66, knee, r * 1.11, r * 1.15)
		oval(shin, knee + V3(0.65,0,0), V3(r,r * 1.15,r * 0.93))
		oval(.boot, foot + V3(1,0,1.8), V3(r * 1.47,r,1.65))
		oval(.ink, foot + V3(1,0,0.65), V3(r * 1.48,r,0.65))
	}

	mutating func belt(_ center: V3, radius r: Float, width: Float) {
		let p = center + V3(r,0,0)
		layer(.boot, center - V3(0,0,1.3), center + V3(0,0,1.3), r, r, width: width)
		block(.gold, p, V3(1.2,3.8,2.4))
		block(.ink, p + V3(0.6,0,0), V3(0.55,2,1.2))
		oval(.leather, center + V3(0,-r * width,0), V3(2,1.2,2))
	}

	mutating func mantle(_ center: V3, radius r: Float, trim: Material, cap: Material) {
		layer(.iron, center - V3(0,0,2.4), center, r * 0.94, r)
		layer(trim, center - V3(0,0,0.8), center + V3(0,0,0.35), r * 1.05, r * 1.04)
		layer(cap, center + V3(0,0,0.35), center + V3(-0.45,0,r * 0.77), r, r * 0.54)
		oval(trim, center + V3(r * 0.8,0,r * 0.36), V3(0.65,0.8,0.8))
	}

	mutating func cape(_ lining: Material, hem: Material, bottom: Float, spread: Float = 8) {
		let top = V3(-3.4,0,22.5)
		for s: Float in [1, 0, -1] {
			let end = V3(-10 + 2.4 * abs(s),s * spread * 0.69,bottom + 2.6 * abs(s))
			let neck = top + V3(0,s * 3.4,0)
			let edge = end + (neck - end) * 0.09
			layer(hem, end, edge, 2.1, 2.05, width: 1.65)
			layer(s == 0 ? lining : .team, edge, neck, 2.05, 2.4, width: 1.65)
			if s == 0 {
				let middle = (end + neck) * 0.5 - V3(2.2,0,0)
				let slope = (neck - end) * 0.24
				layer(hem, middle - slope, middle, 0, 0.68, width: 3.2)
				layer(hem, middle, middle + slope, 0.68, 0, width: 3.2)
			}
		}
	}

	mutating func shield(_ center: V3, radius r: Float, rim: Material, boss: Material) {
		let axis = V3(1,-0.22,0.05)
		rod(.boot, center - axis * 2, center, r)
		rod(rim, center, center + axis * 1.2, r, r - 0.4)
		rod(.team, center + axis, center + axis * 1.8, r - 1.3, r - 1.6)
		let hub = center + axis * 2
		for i: Float in [-1, 1] {
			rod(rim, hub, hub + V3(0,0,i * (r - 1)), 1.35, 0)
			for j: Float in [-1, 1] {
				oval(.ivory, hub + V3(i * 0.7,i * r * 0.51,j * r * 0.49), V3(0.55,0.65,0.65))
			}
		}
		oval(.iron, hub, V3(1.3,2.65,2.65))
		oval(boss, hub + axis * 0.45, V3(1.65,2.1,2.1))
	}

	mutating func spear(_ grip: V3, _ direction: V3, reach: Float, blade: Material, fins: Bool = false) {
		let d = direction.normalized
		let end = grip + d * reach, heel = grip - d * 13
		let socket = end - d * 7
		rod(.wood, heel, socket, 0.95)
		rod(.bronze, heel - d * 2, heel + d * 1.8, 0.3, 1.25)
		rod(.gold, socket - d * 2, socket, 1.25, 1.5)
		rod(.iron, socket, socket + d * 1.5, 1.25, 2.25)
		rod(blade, socket + d * 1.5, end, 2.25, 0, flat: 0.64)
		rod(.silver, socket + d, end, 1, 0)
		if fins {
			for side: Float in [-1, 1] {
				rod(.gold, socket, socket + V3(-d.z,0,d.x) * (side * 3.6) + d * 3, 1.15, 0)
			}
		}
	}

	mutating func sword(_ grip: V3, _ tip: V3, edge: Material, width: Float) {
		let d = (tip - grip).normalized, cross = V3(-d.z,0,d.x)
		let guardCenter = grip + d * 3
		rod(.boot, grip - d * 3.4, guardCenter, 0.95)
		oval(.gold, grip - d * 3.6, V3(1.3,1.3,1.3))
		rod(.gold, guardCenter - cross * 4, guardCenter + cross * 4, 1.05)
		rod(.steel, guardCenter, tip - d * 4, width, width * 0.74, flat: 0.46)
		rod(edge, tip - d * 4, tip, width * 0.74, 0, flat: 0.46)
		rod(edge, guardCenter, tip, 0.95, 0.15)
		oval(.gold, guardCenter, V3(1.6,1.7,1.6))
	}

	mutating func bow(_ grip: V3, _ draw: V3, span: Float, limb: Material, tips: Material) {
		for s: Float in [-1, 1] {
			let bend = grip + V3(0.6,0,s * span * 0.41)
			let hook = grip + V3(-3.6,0,s * span * 0.83)
			let end = grip + V3(-3,0,s * span)
			rod(.gold, grip, bend, 1, 1.38)
			rod(limb, bend, hook, 1.48, 1)
			rod(tips, hook, end, 1.32, 0.25)
			line(end, draw, tone: 66)
		}
		let arrow = grip + V3(7,0,0)
		rod(.linen, draw, arrow, 0.55)
		rod(.silver, arrow - V3(1,0,0), arrow + V3(2,0,0), 1.6, 0)
		let base = V3(-4,-1,13), mouth = V3(-7,-6,25)
		rod(.leather, base, mouth, 2.45, 3.1)
		rod(.gold, mouth - V3(0,0,1.4), mouth, 3.3)
		for i: Float in [-1, 0, 1] {
			let feather = mouth + V3(-2 + 1.8 * i,-2 - i * 0.85,4 - i)
			rod(.wood, mouth + V3(i,0,-1), feather, 0.56)
			rod(.ivory, feather - V3(-0.5,-0.6,1), feather + V3(-0.65,-0.6,2), 1, 0.6)
		}
	}
}

extension Sculpture {
	enum Element { case fire, wind, lightning, water }

	mutating func staff(_ grip: V3, element: Element) {
		let base = V3(grip.x - 3.3,grip.y + 2.7,0.5)
		let crown = grip + V3(1.65,-1.35,8.5)
		let orb = crown + V3(0,0,4.6)
		rod(.bark, base, crown, 0.9, 1.18)
		let shaft = crown - base
		for height: Float in [0, 0.36, 0.8, 0.92] {
			rod(.gold, base + shaft * height, base + shaft * (height + 0.05), 1.41, 1.52)
		}
		rod(.bronze, crown - V3(0,0,1.2), crown + V3(0,0,1), 1.55, 3.36)
		let magic: Material
		switch element {
		case .fire:
			magic = .ember
			for i: Float in [-1,0,1] {
				let flame = orb + V3(1.95 * i,0,-0.75)
				rod(.glow(0xFD4B15), flame - V3(0,0,1.5), flame + V3(1.7 * i - 1,0,5 - 2 * abs(i)), 2, 0)
			}
			rod(.glow(0xFFF793), orb + V3(1,-1,-2), orb + V3(1,-1,3), 1.5, 0)
		case .wind:
			magic = .sky
			for s: Float in [-1,1] {
				let curve = crown + V3(4.3 * s,0,4)
				rod(.gold, crown, curve, 1.2)
				rod(.ivory, curve, orb + V3(2 * s,0,4.5), 1.46, 0)
			}
		case .lightning:
			magic = .glow(0xFFE842)
			for s: Float in [-1,1] {
				let prong = crown + V3(s * 4,0,3)
				rod(.ivory, crown, prong, 1.54, 1.1)
				rod(.ivory, prong, orb + V3(4.9 * s,0,2.4), 1.26, 0)
				line(prong, orb + V3(0,0,1), tone: 255)
			}
			skull(crown - V3(0,0,2.4))
		case .water:
			magic = .glow(0x2FEAD0)
			rod(.sky, orb, orb + V3(0,0,4.8), 2.45, 0)
			for s: Float in [-1,1] {
				rod(.jade, crown, orb + V3(s * 4,0,0.8), 1.4, 0)
			}
		}
		oval(magic, orb, V3(2.5,2.5,2.65))
		oval(.glow(0xFFFFED), orb + V3(0,-1.9,1.5), V3(0.82,0.84,0.86))
		let palm = V3(10,-9,25.5)
		oval(magic, palm, V3(2,2,2))
		for s: Float in [-1,1] {
			oval(magic, palm + V3(s * 2.5,0,2.8 + s), V3(0.66,0.72,0.87))
		}
	}

	mutating func skull(_ p: V3) {
		oval(.ivory, p, V3(2,2.45,2))
		block(.linen, p + V3(0.8,0,-1.7), V3(2.35,2.8,1.7))
		for s: Float in [-1,1] {
			oval(.ink, p + V3(1.8,s,-0.16), V3(0.6,0.73,0.86))
		}
	}
}
