extension Sculpture {
	mutating func saddle(_ seat: V3) {
		oval(.boot, seat, V3(6.7,6.45,1.9))
		for s: Float in [-1,1] {
			let edge = seat + V3(-5,s * 5.2,-4.5)
			layer(.team, edge, seat + V3(-3,s * 3,0.5), 4.65, 5.2, width: 0.4)
			layer(.gold, edge - V3(0,0,1.1), edge, 4.48, 4.74, width: 0.41)
			oval(.gold, edge + V3(-2,s * 1.76,2), V3(0.94,0.8,1))
		}
	}

	mutating func steed(stag: Bool) {
		let coat: Material = stag ? .matte(0xD18B49) : .matte(0x844033)
		let mane: Material = stag ? .linen : .boot
		oval(coat, V3(-1,0,14.4), V3(12.5,5.6,5.5))
		oval(coat, V3(-9,0,14.7), V3(5,5.6,5.6))
		rod(coat, V3(7,0,14), V3(13.5,0,25), 5, 3.28)
		rod(mane, V3(5,0,17), V3(11,0,26), 3.2, 2.45, flat: 0.68)
		rod(coat, V3(13,0,25), V3(21,0,21.5), 3.75, 2.33)
		oval(mane, V3(20.8,0,21.4), V3(2.42,2.38,1.98))
		rod(.boot, V3(18,0,23), V3(19.2,0,22.4), 2.91)
		rod(stag ? .jade : .steel, V3(14,0,26), V3(19,0,23.5), 3.42, 1.4)
		oval(.gold, V3(16,0,27.7), V3(1.46,1.17,1.28))
		rod(mane, V3(-12,0,17), V3(-18,0,stag ? 17 : 12), 1.8, 2.6)
		rod(mane, V3(-17.4,0,stag ? 17 : 12), V3(-22,0,stag ? 15 : 4), 2.58, 0)
		for s: Float in [-1,1] {
			for x: Float in [-9,9] {
				let hoof = V3(x - s * 3,4 * s,0)
				let knee = V3(x - (x < 0 ? 2 : 0),4 * s,7.3)
				rod(coat, V3(x,3.55 * s,15), knee, 2.8, 1.67)
				rod(coat, knee, hoof + V3(0,0,1.45), 1.65, 1.24)
				oval(stag ? .linen : .steel, knee, V3(1.95,1.94,1.56))
				layer(.ink, hoof, hoof + V3(-0.2,0,2.1), 2, 1.56)
			}
			let eye = V3(16.6,s * 2.88,24.5)
			oval(.ink, eye, V3(1.26,0.7,0.87))
			oval(.ivory, eye + V3(0.2,s * 0.54,0.2), V3(0.46,0.26,0.44))
			rod(.boot, V3(18.9,s * 2.4,22), V3(5,s * 5,21), 0.47)
			rod(coat, V3(12,2 * s,26), V3(10,4 * s,31), 1.75, 0)
			if stag {
				let fork = V3(13,s * 8,31)
				rod(.linen, V3(13,s * 2,27), fork, 1.5, 1.15)
				rod(.ivory, fork, V3(9,s * 11,35), 1.32, 0)
				rod(.ivory, fork, V3(16,s * 9,33), 1.3, 0)
				rod(.ivory, V3(13,s * 5,29.3), V3(15,s * 6,33), 1, 0)
				rod(.linen, V3(12,2 * s,21), V3(12,2 * s,14), 2.36, 0)
			} else {
				mantle(V3(9,4.2 * s,16), radius: 3.75, trim: .gold, cap: .steel)
			}
		}
		saddle(V3(-2,0,18.6))
	}
}

extension Sculpture {
	mutating func wolf() {
		let fur = Material.matte(0x9194A7), mane = Material.matte(0x4C455E)
		oval(fur, V3(-1,0,12.7), V3(12,5.47,5.03))
		rod(mane, V3(5,0,13), V3(11,0,18), 6.2, 4.65)
		oval(fur, V3(13,0,18), V3(5,4.7,4.7))
		rod(.ivory, V3(14,0,16.9), V3(21,0,16), 3.2, 1.73)
		rod(.ink, V3(16,0,16.3), V3(20,0,15.87), 2.82, 2.41, flat: 1.15)
		rod(fur, V3(14,0,18), V3(21,0,17.4), 3.2, 1.8)
		oval(.ink, V3(21.3,0,17.7), V3(1.48,1.9,1.24))
		rod(mane, V3(-10,0,13), V3(-16,0,18), 2.25, 3.63)
		rod(fur, V3(-16,0,18), V3(-20,0,16), 3.62, 2.72)
		rod(.ivory, V3(-20,0,16), V3(-24,0,17), 2.78, 0)
		for s: Float in [-1,1] {
			rod(mane, V3(12,s * 2.8,20), V3(10,s * 4.5,26), 2.28, 0)
			oval(.ink, V3(16.3,s * 3.2,19.5), V3(1.6,1,1.17))
			oval(.ember, V3(16.88,s * 3.87,19.52), V3(0.94,0.64,0.72))
			rod(.ivory, V3(18.5,s * 2.16,17), V3(19,s * 2.7,14), 0.79, 0)
			for i: Float in [0,1,2] {
				rod(.ivory, V3(12,s * 3.8,18 - i * 1.8), V3(8 + i * 1.7,s * 6,17 - i * 3), 1.84, 0)
			}
			for x: Float in [-8,8] {
				let knee = V3(x - 1,s * 4,7)
				let paw = V3(x - s * 3,s * 4,1.58)
				rod(fur, V3(x,s * 3,13), knee, 3.3, 1.68)
				rod(fur, knee, paw, 1.75, 1.49)
				oval(.linen, paw, V3(2.78,2.1,1.58))
				for t: Float in [-1,1] {
					rod(.ink, paw + V3(1,t,0), paw + V3(3.47,t,-1.23), 0.7, 0)
				}
			}
		}
		saddle(V3(-2,0,16.6))
	}
}

extension Sculpture {
	mutating func raptor() {
		let scales = Material.matte(0xBC5930), crest = Material.matte(0x97344A)
		oval(scales, V3(-1,0,13.7), V3(9.5,5.2,4.84))
		rod(scales, V3(-7,0,14), V3(-16,0,12), 3.75, 2.26)
		rod(scales, V3(-16,0,12), V3(-25,0,16), 2.31, 0)
		rod(.linen, V3(3,0,13), V3(13.45,0,20), 4.1, 2.5)
		rod(scales, V3(4,0,16), V3(11,0,22), 4, 3.3)
		oval(scales, V3(13,0,22), V3(5,3.98,3.77))
		rod(.linen, V3(14,0,20), V3(21,0,19), 2.29, 1.53)
		rod(.ink, V3(14,0,20.44), V3(21,0,20), 2.44, 1.56, flat: 1.31)
		rod(scales, V3(14,0,22), V3(21.85,0,21), 3, 1.66, flat: 1.12)
		for i: Float in [0,1,2] {
			let start = V3(14 - 2.6 * i,0,25 - i * 1.3)
			rod(crest, start, start + V3(-3.3,0,4.7 - 0.6 * i), 1.86, 0)
			let spine = V3(-11 - 3.3 * i,0,14.4)
			rod(crest, spine, spine + V3(-2,0,3.5), 1.45, 0)
		}
		for s: Float in [-1,1] {
			let eye = V3(15,s * 3.5,23)
			oval(.ink, eye, V3(1.47,0.82,1.3))
			oval(.ember, eye + V3(0,s * 0.63,0), V3(0.84,0.5,0.93))
			for i: Float in [0,1,2] {
				let tooth = V3(16.5 + i * 2,s * (2.65 - i * 0.38),20.9)
				rod(.ivory, tooth, tooth - V3(0,0,2.1), 0.65, 0)
			}
			let claw = V3(10,s * 4.9,12.5)
			rod(scales, V3(5,s * 3,16), V3(7,s * 5,12), 1.6, 1.2)
			rod(scales, V3(7,s * 5,12), claw, 1.2, 0.89)
			rod(.ivory, claw, claw + V3(1,0,-1.84), 0.86, 0)
			let knee = V3(2 - s * 3,s * 4.4,9.3), ankle = V3(-2 - s * 4,s * 4.5,4)
			let foot = V3(1 - s * 4,s * 4.5,1.3)
			rod(scales, V3(-3,s * 3,14), knee, 3.34, 2.66)
			rod(crest, knee, ankle, 2.48, 1.7)
			rod(scales, ankle, foot, 1.77, 1.45)
			oval(scales, foot, V3(2.6,2.08,1.3))
			for t: Float in [-1,1] {
				rod(.ivory, foot + V3(1,t,0), foot + V3(4,t * 1.6,-1.14), 0.87, 0)
			}
		}
		saddle(V3(-3,0,17))
	}
}
