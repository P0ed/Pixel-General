private func limb(from start: V3, to end: V3, radius: Float, tone: UInt8) -> Solid {
	let axis = (end - start).normalized
	let across = V3(axis.z, 0, -axis.x).normalized
	let around = V3(axis.y * across.z, axis.z * across.x - axis.x * across.z, -axis.y * across.x)
	var planes = [Plane(normal: -axis, through: start), Plane(normal: axis, through: end)]
	for normal in [across, -across, around, -around] {
		planes.append(Plane(normal: normal, offset: normal.dot(start) + radius))
	}
	for a: Float in [-1, 1] {
		for b: Float in [-1, 1] {
			let normal = across * a + around * b
			planes.append(Plane(normal: normal, offset: normal.dot(start) + radius * 1.4142136))
		}
	}
	let margin = V3(abs(across.x) + abs(around.x), abs(across.y) + abs(around.y), abs(across.z) + abs(around.z)) * radius
	return Solid(planes: planes, from: start.min(end) - margin, to: start.max(end) + margin, tone: tone)
}

private func along(_ a: V3, _ b: V3, _ f: Float) -> V3 {
	a + (b - a) * f
}

enum Orcs {

	static var grunt: Model {
		legs() + upper(armor: 108, pauldron: 88, spikes: true)
			+ arm(shoulder: at(1, 6.4, 22), elbow: at(4.5, 7.8, 17), hand: at(8, 7.5, 13))
			+ arm(shoulder: at(1, -6.4, 22), elbow: at(3.5, -7.5, 16), hand: at(5.5, -7.2, 11))
			+ head() + axe
	}

	static var mauler: Model {
		var studs: [Solid] = []
		for side: Float in [-1, 1] {
			for i: Float in [0, 1, 2] {
				studs.append(cylinder(at: at(-0.5 + i * 1.5, side * 7, 24.9), radius: 0.7, length: 0.9, axis: .z, tone: 245))
			}
		}
		return legs() + upper(armor: 195, pauldron: 95, spikes: false)
			+ Model([armour(length: 9, width: 13.5, z: 9...14, x: -0.5, front: 1.5, rear: 1.5, side: 2, corner: 2, tone: 185)])
			+ Model(studs)
			+ arm(shoulder: at(1, 6.4, 22), elbow: at(5, 6.5, 17), hand: at(10, 3.75, 15.5))
			+ arm(shoulder: at(1, -6.4, 22), elbow: at(5, -2.5, 16), hand: at(8, 2.9, 12.6))
			+ head() + maul
	}

	static var bowhunter: Model {
		legs() + upper(armor: 115, pauldron: 95, spikes: false)
			+ arm(shoulder: at(1, 6.4, 22), elbow: at(6, 5.5, 19.5), hand: at(11, 4.5, 17.5))
			+ arm(shoulder: at(1, -6.4, 22), elbow: at(5, -6, 18), hand: at(5.5, -6.5, 15.5))
			+ head() + hood + bow + quiver
	}

	static var wolfRider: Model {
		var legParts: [Solid] = []
		for side: Float in [-1, 1] {
			legParts.append(limb(from: at(-1, side * 2.5, 17), to: at(3, side * 5.5, 14), radius: 2.4, tone: 195))
			legParts.append(limb(from: at(3, side * 5.5, 14), to: at(2, side * 6, 9), radius: 2, tone: 195))
			legParts.append(box(length: 3.5, width: 3, z: 8.4...9.6, x: 3, y: side * 6, tone: 72))
		}
		return wolf + Model(legParts)
			+ upper(armor: 195, pauldron: 110, spikes: false).translated(by: V3(-2, 0, 4))
			+ arm(shoulder: at(-1, 6.4, 26), elbow: at(2.5, 7.8, 21), hand: at(5.9, 7.5, 17))
			+ arm(shoulder: at(-1, -6.4, 26), elbow: at(1.5, -7.5, 20), hand: at(3.5, -7.2, 15))
			+ head().translated(by: V3(-2, 0, 4)) + riderAxe
	}

	static var shaman: Model {
		legs() + furs
			+ arm(shoulder: at(1, 6.4, 22), elbow: at(5, 7.5, 18), hand: at(8.5, 6.8, 14))
			+ arm(shoulder: at(1, -6.4, 22), elbow: at(4, -7.5, 19), hand: at(6.5, -7, 23))
			+ head() + headdress + staff
	}

	private static func legs(skin: UInt8 = 195) -> Model {
		var parts: [Solid] = []
		for side: Float in [-1, 1] {
			parts.append(box(length: 7, width: 4.4, z: 0...3.2, x: 1.2, y: side * 4.8, tone: 72))
			parts.append(limb(from: at(0.8, side * 4.8, 2.8), to: at(-0.8, side * 4.3, 13.5), radius: 2.8, tone: skin))
			parts.append(box(length: 2.8, width: 4.8, z: 7...9, x: 0.5, y: side * 4.6, tone: 96))
		}
		return Model(parts)
	}

	private static func upper(armor: UInt8, pauldron: UInt8, spikes: Bool) -> Model {
		var parts: [Solid] = [
			box(length: 8, width: 12, z: 11.5...14.5, x: -0.5, tone: 58),
			box(length: 1.4, width: 2.8, z: 12.2...14, x: 3.6, tone: 225),
			armour(length: 9, width: 13, z: 13.5...22.5, x: 0.8, front: 2, rear: 1.2, side: 2, corner: 2.5, tone: armor),
			box(length: 5, width: 9.5, z: 21...24.5, x: -3, tone: 138),
		]
		for side: Float in [-1, 1] {
			parts.append(armour(length: 6, width: 5.4, z: 20...24.5, x: 0.8, y: side * 7, front: 1.2, rear: 1, side: 1.2, corner: 1.5, tone: pauldron))
			if spikes {
				parts.append(Solid.pyramid(from: at(-0.5, side * 7 - 1.2, 24.5), to: at(2.2, side * 7 + 1.2, 28), tone: 235))
			}
		}
		return Model(parts)
	}

	private static func arm(shoulder: V3, elbow: V3, hand: V3, sleeve: UInt8 = 96, skin: UInt8 = 195) -> Model {
		Model([
			limb(from: shoulder, to: elbow, radius: 2.3, tone: skin),
			limb(from: elbow, to: hand, radius: 3.1, tone: skin),
			limb(from: elbow, to: along(elbow, hand, 0.45), radius: 3.5, tone: sleeve),
			cylinder(at: hand, radius: 2.5, length: 3.4, axis: .z, tone: 185),
		])
	}

	private static func head(skin: UInt8 = 195, dark: UInt8 = 150, tusk: UInt8 = 252) -> Model {
		var parts: [Solid] = [
			box(length: 4, width: 5.4, z: 22...24.5, x: 3, tone: dark),
			armour(length: 7, width: 8, z: 24...30, x: 4.8, front: 1.2, rear: 1, side: 1.2, corner: 1.8, tone: skin),
			box(length: 1.8, width: 7.4, z: 27.6...29.2, x: 7.8, tone: dark),
			box(length: 2, width: 2.6, z: 25...26.4, x: 8.4, tone: dark),
			box(length: 5.4, width: 6.8, z: 23.2...25.6, x: 7, tone: dark),
		]
		for side: Float in [-1, 1] {
			parts.append(box(length: 1, width: 1.6, z: 26.3...27.3, x: 8.15, y: side * 1.5, tone: 235))
			parts.append(barrel(from: at(9, side * 2.8, 24.8), to: at(9.8, side * 3.2, 27.6), caliber: 1.6, tone: tusk))
			parts.append(wedge(length: 3.4, width: 1.8, z: 26...28.8, x: 1.2, y: side * 4.6, rising: .xMinus, tone: skin))
		}
		return Model(parts)
	}

	private static var axe: Model {
		Model([
			barrel(from: at(4.5, 7.5, 5.5), to: at(12, 7.5, 21.5), caliber: 1.8, tone: 85),
			box(length: 6.5, width: 1.6, z: 16...23, x: 13.2, y: 7.5, tone: 238),
			box(length: 1.2, width: 1.8, z: 16...23, x: 16.8, y: 7.5, tone: 252),
			box(length: 2.5, width: 1.4, z: 18.5...21.5, x: 9, y: 7.5, tone: 225),
		], lines: [
			Line(from: at(-2.5, -6, 21.5), to: at(4.5, 6, 14.5), tone: 55, width: 2),
		])
	}

	private static var riderAxe: Model {
		Model([
			barrel(from: at(2.5, 7.5, 9.5), to: at(9.5, 7.5, 25), caliber: 1.8, tone: 85),
			box(length: 5, width: 1.6, z: 20.5...26.5, x: 10.8, y: 7.5, tone: 238),
			box(length: 1.2, width: 1.8, z: 20.5...26.5, x: 13.7, y: 7.5, tone: 252),
			box(length: 2.2, width: 1.4, z: 22.5...25.5, x: 7.4, y: 7.5, tone: 225),
		])
	}

	private static var maul: Model {
		Model([
			limb(from: at(4.5, 1.5, 7.5), to: at(15.5, 6, 23.5), radius: 1.1, tone: 85),
			cylinder(at: at(15.5, 6, 23.5), radius: 3.8, length: 9, axis: .y, tone: 165),
			cylinder(at: at(15.5, 1.1, 23.5), radius: 4, length: 1.2, axis: .y, tone: 240),
			cylinder(at: at(15.5, 10.9, 23.5), radius: 4, length: 1.2, axis: .y, tone: 240),
			cylinder(at: at(15.5, 6, 23.5), radius: 3.9, length: 2, axis: .y, tone: 90),
		])
	}

	private static var hood: Model {
		Model([
			armour(length: 7.5, width: 9, z: 26.5...30.5, x: 2.8, front: 2.5, rear: 0.5, side: 1.5, corner: 2, tone: 88),
			wedge(length: 3.5, width: 4, z: 27...31, x: -0.5, rising: .xMinus, tone: 88),
		])
	}

	private static var bow: Model {
		Model([
			barrel(from: at(11.5, 4.5, 17.5), to: at(13.5, 4.5, 22.5), caliber: 1.7, tone: 95),
			barrel(from: at(13.5, 4.5, 22.5), to: at(10.5, 4.5, 26), caliber: 1.4, tone: 95),
			barrel(from: at(11.5, 4.5, 17.5), to: at(13.5, 4.5, 12.5), caliber: 1.7, tone: 95),
			barrel(from: at(13.5, 4.5, 12.5), to: at(10.5, 4.5, 9), caliber: 1.4, tone: 95),
			box(length: 1.6, width: 1.2, z: 17...18, x: 20.3, y: 4.5, tone: 250),
		], lines: [
			Line(from: at(10.5, 4.5, 26), to: at(10.5, 4.5, 9), tone: 210),
			Line(from: at(11, 4.5, 17.5), to: at(20, 4.5, 17.5), tone: 235),
		])
	}

	private static var quiver: Model {
		Model([
			barrel(from: at(-3.5, -4.5, 13), to: at(-6.5, -5.5, 23), caliber: 3.2, tone: 85),
			barrel(from: at(-6.5, -5.5, 23), to: at(-8, -6.5, 27.5), caliber: 1, tone: 220),
			barrel(from: at(-6.5, -5.5, 23), to: at(-6, -4, 28), caliber: 1, tone: 220),
			barrel(from: at(-6.5, -5.5, 23), to: at(-4.5, -6, 27), caliber: 1, tone: 220),
			box(length: 1.4, width: 1.4, z: 27.3...28.5, x: -8, y: -6.5, tone: 235),
			box(length: 1.4, width: 1.4, z: 27.8...29, x: -6, y: -4, tone: 235),
		])
	}

	private static var wolf: Model {
		var parts: [Solid] = [
			armour(length: 19, width: 9, z: 8.5...15.5, x: -1, front: 2, rear: 2, side: 1.5, corner: 2.5, tone: 125),
			barrel(from: at(7.5, 0, 14), to: at(11, 0, 17.5), caliber: 5.5, tone: 125),
			armour(length: 5, width: 5.5, z: 16...20.5, x: 12.5, front: 1, rear: 1, side: 1, corner: 1.2, tone: 130),
			barrel(from: at(14, 0, 18), to: at(18.5, 0, 17), caliber: 3.2, tone: 140),
			box(length: 1.4, width: 2.6, z: 16.2...17.6, x: 19, tone: 45),
			box(length: 4, width: 3.4, z: 15.8...17, x: 16, tone: 110),
			barrel(from: at(-9.5, 0, 13.5), to: at(-14.5, 0, 17.5), caliber: 4.8, tone: 125),
			barrel(from: at(-14.5, 0, 17.5), to: at(-17.5, 0, 15.5), caliber: 3.8, tone: 110),
			barrel(from: at(-17.5, 0, 15.5), to: at(-19, 0, 16.5), caliber: 2.2, tone: 230),
			box(length: 6, width: 10, z: 15...16.5, x: -1.5, tone: 85),
		]
		for side: Float in [-1, 1] {
			parts.append(Solid.pyramid(from: at(10.3, side * 2.2 - 1.2, 19.5), to: at(13.3, side * 2.2 + 1.2, 24.7), tone: 165))
			parts.append(box(length: 1, width: 1.2, z: 18.6...19.4, x: 14.9, y: side * 2, tone: 235))
			parts.append(box(length: 1, width: 0.9, z: 15.2...16.4, x: 17.5, y: side * 1.2, tone: 250))
			parts.append(limb(from: at(6.5, side * 3.6, 12), to: at(7.5, side * 3.8, 2.5), radius: 2.2, tone: 125))
			parts.append(box(length: 4.5, width: 3.4, z: 0...2.4, x: 8.5, y: side * 3.8, tone: 95))
			parts.append(limb(from: at(-7, side * 3.6, 12.5), to: at(-8.5, side * 3.8, 2.5), radius: 2.4, tone: 125))
			parts.append(box(length: 4.5, width: 3.4, z: 0...2.4, x: -7, y: side * 3.8, tone: 95))
			parts.append(cylinder(at: at(-6.5, side * 3.2, 11.5), radius: 3, length: 2.5, axis: .y, tone: 125))
			for t: Float in [-0.9, 0.9] {
				parts.append(box(length: 1, width: 0.9, z: 0...1, x: 10.6, y: side * 3.8 + t, tone: 220))
				parts.append(box(length: 1, width: 0.9, z: 0...1, x: -5.4, y: side * 3.8 + t, tone: 220))
			}
		}
		return Model(parts)
	}

	private static var furs: Model {
		Model([
			armour(length: 10, width: 14, z: 8...12.5, x: -0.5, front: 2, rear: 2, side: 2.5, corner: 2.5, tone: 105),
			armour(length: 9, width: 12.5, z: 11...15.5, x: -0.5, front: 1.5, rear: 1.5, side: 2, corner: 2, tone: 140),
			armour(length: 8, width: 11, z: 13...21, x: 0.8, front: 1.5, rear: 1, side: 1.5, corner: 2, tone: 120),
			armour(length: 9, width: 15, z: 19...23.5, front: 2, rear: 2, side: 2.5, corner: 3, tone: 175),
			box(length: 8, width: 12, z: 11.5...14.5, x: -0.5, tone: 58),
			box(length: 1.4, width: 2.8, z: 12.2...14, x: 3.6, tone: 225),
		])
	}

	private static var headdress: Model {
		Model([
			box(length: 4, width: 7.5, z: 29.5...30.8, x: 2.5, tone: 70),
			wedge(length: 3, width: 2.2, z: 30...36.5, x: 1.2, rising: .xMinus, tone: 248),
			wedge(length: 2.6, width: 1.8, z: 30...34, x: 0.8, y: 2.6, rising: .xMinus, tone: 210),
			wedge(length: 2.6, width: 1.8, z: 30...34, x: 0.8, y: -2.6, rising: .xMinus, tone: 210),
		])
	}

	private static var staff: Model {
		Model([
			barrel(from: at(8.5, 6.8, 1), to: at(8.5, 6.8, 26.5), caliber: 2, tone: 80),
			cylinder(at: at(8.5, 6.8, 14), radius: 2.6, length: 2.5, axis: .z, tone: 200),
			barrel(from: at(8.5, 6.8, 25.5), to: at(5.5, 6.8, 30.5), caliber: 1.7, tone: 215),
			barrel(from: at(8.5, 6.8, 25.5), to: at(11.5, 6.8, 30.5), caliber: 1.7, tone: 215),
			box(length: 2.2, width: 2.6, z: 22.5...24.5, x: 8.5, y: 6.8, tone: 240),
			box(length: 0.6, width: 0.8, z: 23.4...24, x: 10.7, y: 7.5, tone: 40),
			box(length: 0.6, width: 0.8, z: 23.4...24, x: 10.7, y: 6.1, tone: 40),
		], lines: [
			Line(from: at(5.5, 6.8, 30.5), to: at(8.5, 6.8, 28), tone: 255),
			Line(from: at(8.5, 6.8, 28), to: at(11.5, 6.8, 30.5), tone: 255),
		])
	}
}

enum Trolls {

	static var spearguard: Model {
		var shield: [Solid] = [
			cylinder(at: at(6.5, -6, 20), radius: 5.5, length: 1.8, axis: .x, tone: 200),
			cylinder(at: at(6.3, -6, 20), radius: 6, length: 1.2, axis: .x, tone: 250),
			cylinder(at: at(7.7, -6, 20), radius: 2, length: 2.2, axis: .x, tone: 55),
		]
		for (dy, dz): (Float, Float) in [(2.475, 2.475), (-2.475, 2.475), (2.475, -2.475), (-2.475, -2.475)] {
			shield.append(cylinder(at: at(7.5, -6 + dy, 20 + dz), radius: 0.6, length: 0.8, axis: .x, tone: 255))
		}
		return legs() + upper()
			+ arm(shoulder: at(2.5, 4.2, 25), elbow: at(5.5, 5.5, 22.5), hand: at(7, 5.5, 19.4))
			+ arm(shoulder: at(2.5, -4.2, 25), elbow: at(5, -6, 22.5), hand: at(6.5, -6, 20))
			+ head() + spear + Model(shield)
	}

	static var stalker: Model {
		var headParts: [Solid] = [
			limb(from: at(5, 0, 19), to: at(7.5, 0, 21.5), radius: 1.6, tone: 150),
			armour(length: 5, width: 5.5, z: 20.5...24.5, x: 8.5, front: 1, rear: 1, side: 1, corner: 1.3, tone: 150),
			box(length: 1.2, width: 5, z: 23.4...24.2, x: 10.6, tone: 115),
			box(length: 0.8, width: 4.4, z: 22.6...23.4, x: 10.8, tone: 235),
			box(length: 4, width: 4.6, z: 19.8...21.6, x: 10, tone: 115),
			wedge(length: 6, width: 1.3, z: 24...27.5, x: 7, rising: .xPlus, tone: 190),
		]
		var daggers: [Solid] = []
		for side: Float in [-1, 1] {
			headParts.append(barrel(from: at(11, side * 1.7, 20.6), to: at(11.8, side * 2, 24), caliber: 1.3, tone: 245))
			headParts.append(limb(from: at(7, side * 2.6, 23.5), to: at(1.5, side * 4.5, 25.5), radius: 1.1, tone: 150))
			daggers.append(box(length: 2.2, width: 1.4, z: 11.4...12.6, x: 10, y: side * 3.5, tone: 55))
			daggers.append(barrel(from: at(11, side * 3.5, 12), to: at(17.5, side * 3.5, 14), caliber: 2.1, tone: 240))
			daggers.append(barrel(from: at(17.5, side * 3.5, 14), to: at(16.5, side * 3.5, 18), caliber: 1.7, tone: 248))
		}
		return Model([
			box(length: 5.5, width: 3.2, z: 0...2.4, x: 5.5, y: 3.4, tone: 65),
			limb(from: at(5, 3.4, 2), to: at(2.5, 3.2, 10), radius: 1.7, tone: 150),
			limb(from: at(2.5, 3.2, 10), to: at(-1, 3, 12.5), radius: 1.9, tone: 150),
			box(length: 5.5, width: 3.2, z: 0...2.4, x: -6, y: -3.4, tone: 65),
			limb(from: at(-5.5, -3.4, 2), to: at(-2.5, -3.2, 8.5), radius: 1.7, tone: 150),
			limb(from: at(-2.5, -3.2, 8.5), to: at(-1, -3, 12.5), radius: 1.9, tone: 150),
			box(length: 5, width: 7.5, z: 11...13.5, x: -1, tone: 60),
			limb(from: at(-1, 0, 12.5), to: at(5, 0, 19), radius: 3, tone: 150),
			armour(length: 6, width: 8, z: 14...19.5, x: 2.5, front: 2, rear: 1, side: 1.5, corner: 1.8, tone: 90),
		]) + Model(headParts)
			+ arm(shoulder: at(4.5, 3.8, 18.5), elbow: at(7.5, 4.5, 15.5), hand: at(10, 3.5, 12), skin: 150, wrap: 70, handTone: 140)
			+ arm(shoulder: at(4.5, -3.8, 18.5), elbow: at(7.5, -4.5, 15.5), hand: at(10, -3.5, 12), skin: 150, wrap: 70, handTone: 140)
			+ Model(daggers)
	}

	static var headhunter: Model {
		let body = Model([
			box(length: 6, width: 3.2, z: 0...2.4, x: 5, y: 3.4, tone: 70),
			limb(from: at(4.5, 3.4, 2), to: at(2, 3.2, 9.5), radius: 1.7, tone: 178),
			limb(from: at(2, 3.2, 9.5), to: at(-0.5, 3, 16.5), radius: 2, tone: 178),
			box(length: 6, width: 3.2, z: 0...2.4, x: -7, y: -3.4, tone: 70),
			limb(from: at(-6.5, -3.4, 2), to: at(-3.5, -3.2, 8), radius: 1.7, tone: 178),
			limb(from: at(-3.5, -3.2, 8), to: at(-0.5, -3, 16.5), radius: 2, tone: 178),
			box(length: 5.5, width: 8, z: 15...17.5, x: -0.5, tone: 72),
			armour(length: 7, width: 9, z: 17...25.5, x: 1.5, front: 2.5, rear: 1, side: 1.5, corner: 2, tone: 178),
		], lines: [
			Line(from: at(-1, -4, 24.5), to: at(4.5, 4, 18), tone: 70, width: 2),
		])
		return body
			+ arm(shoulder: at(2, 4.2, 24.5), elbow: at(-1.5, 6, 23.5), hand: at(-4, 6, 25.7))
			+ arm(shoulder: at(2, -4.2, 24.5), elbow: at(6, -5, 22.5), hand: at(10, -5, 21))
			+ head().translated(by: V3(-0.5, 0, -0.5)) + javelin + backGear.translated(by: V3(1.4, 0, 0))
	}

	static var raptorRider: Model {
		var legParts: [Solid] = []
		for side: Float in [-1, 1] {
			legParts.append(limb(from: at(-1, side * 2.5, 18.5), to: at(2.5, side * 5, 15.5), radius: 1.9, tone: 178))
			legParts.append(limb(from: at(2.5, side * 5, 15.5), to: at(1.5, side * 5.5, 10.5), radius: 1.6, tone: 178))
			legParts.append(box(length: 3.5, width: 2.6, z: 9.6...10.8, x: 2.5, y: side * 5.5, tone: 70))
		}
		let torso = Model([
			box(length: 5, width: 7.5, z: 17...19.5, x: -1, tone: 75),
			armour(length: 6.5, width: 8.5, z: 19...26, x: 0.5, front: 2, rear: 1, side: 1.5, corner: 1.8, tone: 178),
		], lines: [
			Line(from: at(-1.5, -3.5, 25), to: at(3.5, 3.5, 19.5), tone: 70, width: 2),
		])
		return raptor + Model(legParts) + torso
			+ arm(shoulder: at(1, 4, 25), elbow: at(4, 5.5, 23), hand: at(6, 5.5, 20.8))
			+ arm(shoulder: at(1, -4, 25), elbow: at(3.5, -5.5, 22), hand: at(5, -5, 19.5))
			+ head().translated(by: V3(-2.5, 0, -0.5)) + riderSpear
	}

	static var hexer: Model {
		var legParts: [Solid] = []
		for side: Float in [-1, 1] {
			legParts.append(limb(from: at(0.5, side * 3.2, 2.4), to: at(0, side * 3, 9), radius: 1.7, tone: 178))
			legParts.append(box(length: 5.5, width: 3.2, z: 0...2.4, x: 1, y: side * 3.2, tone: 70))
		}
		var headParts: [Solid] = [
			limb(from: at(3, 0, 25.5), to: at(5.5, 0, 28.5), radius: 1.8, tone: 178),
			armour(length: 5.5, width: 6, z: 27.5...32, x: 6.5, front: 1, rear: 1, side: 1, corner: 1.4, tone: 178),
			box(length: 4.5, width: 5, z: 26.8...28.8, x: 8.2, tone: 115),
			wedge(length: 5, width: 7.5, z: 30...34, x: 4.5, rising: .xMinus, tone: 85),
			armour(length: 2.5, width: 6.5, z: 28.5...32.5, x: 9.3, side: 1, corner: 1.2, tone: 232),
			wedge(length: 2.5, width: 1.4, z: 31.5...34, x: 8.5, y: 2.8, rising: .xMinus, tone: 240),
			wedge(length: 2.5, width: 1.4, z: 31.5...34, x: 8.5, y: -2.8, rising: .xMinus, tone: 240),
		]
		for side: Float in [-1, 1] {
			headParts.append(barrel(from: at(10.2, side * 2.3, 27), to: at(11, side * 2.6, 29), caliber: 1.3, tone: 248))
			headParts.append(limb(from: at(5.5, side * 2.7, 30), to: at(1.5, side * 4.5, 31.5), radius: 1.45, tone: 178))
			headParts.append(limb(from: at(1.5, side * 4.5, 31.5), to: at(-2, side * 5.2, 34.8), radius: 0.85, tone: 178))
		}
		var staffParts: [Solid] = [
			barrel(from: at(9, 5.5, 0.5), to: at(9, 5.5, 28), caliber: 2, tone: 95),
			cylinder(at: at(9, 5.5, 17), radius: 2.4, length: 3, axis: .z, tone: 70),
			barrel(from: at(9, 5.5, 27), to: at(7, 5.5, 31), caliber: 1.4, tone: 200),
			barrel(from: at(9, 5.5, 27), to: at(11, 5.5, 31), caliber: 1.4, tone: 200),
			cylinder(at: at(9, 5.5, 32), radius: 2.2, length: 2.4, axis: .z, tone: 235),
			Solid.pyramid(from: at(7.7, 4.2, 33), to: at(10.3, 6.8, 35.8), tone: 250),
		]
		for z: Float in [6, 12, 18, 24] {
			staffParts.append(cylinder(at: at(9, 5.5, z), radius: 2.5, length: 1.2, axis: .z, tone: 215))
		}
		return Model(legParts) + robe
			+ arm(shoulder: at(2, 4, 24.5), elbow: at(5.5, 5.5, 21), hand: at(9, 5.5, 17))
			+ arm(shoulder: at(2, -4, 24.5), elbow: at(4.5, -5.5, 22), hand: at(6, -6, 25.5))
			+ Model(headParts, lines: [
				Line(from: at(10.65, -1.8, 30.6), to: at(10.65, 1.8, 30.6), tone: 45),
				Line(from: at(10.65, -1.5, 29.2), to: at(10.65, 0, 29.8), tone: 45),
				Line(from: at(10.65, 0, 29.8), to: at(10.65, 1.5, 29.2), tone: 45),
				Line(from: at(10.65, 0, 31), to: at(10.65, 0, 32), tone: 45),
			]) + Model(staffParts)
	}

	private static func legs(skin: UInt8 = 178) -> Model {
		var parts: [Solid] = []
		for side: Float in [-1, 1] {
			parts.append(box(length: 6, width: 3.4, z: 0...2.6, x: 1, y: side * 3.6, tone: 70))
			parts.append(limb(from: at(0.5, side * 3.6, 2.4), to: at(-0.5, side * 3.2, 9), radius: 1.9, tone: skin))
			parts.append(limb(from: at(-0.5, side * 3.2, 9), to: at(0.5, side * 3, 17), radius: 2.1, tone: skin))
			parts.append(box(length: 2.4, width: 4, z: 8...9.8, x: -0.4, y: side * 3.3, tone: 80))
		}
		return Model(parts)
	}

	private static func upper(skin: UInt8 = 178) -> Model {
		Model([
			box(length: 5.5, width: 8, z: 15.5...18, tone: 75),
			box(length: 1, width: 2, z: 16.2...17.4, x: 2.9, tone: 190),
			armour(length: 7, width: 9, z: 17.5...26, x: 1.8, front: 2.5, rear: 1, side: 1.5, corner: 2, tone: skin),
			box(length: 3, width: 6, z: 24...26.5, x: -1.5, tone: 95),
			box(length: 3, width: 3, z: 24.5...26, x: 2, y: 4.4, tone: 80),
			box(length: 3, width: 3, z: 24.5...26, x: 2, y: -4.4, tone: 80),
		], lines: [
			Line(from: at(-1, -4, 25), to: at(4.5, 4, 18.5), tone: 70, width: 2),
		])
	}

	private static func arm(shoulder: V3, elbow: V3, hand: V3, skin: UInt8 = 178, wrap: UInt8 = 80, handTone: UInt8 = 150) -> Model {
		Model([
			limb(from: shoulder, to: elbow, radius: 1.7, tone: skin),
			limb(from: elbow, to: hand, radius: 1.9, tone: skin),
			limb(from: elbow, to: along(elbow, hand, 0.5), radius: 2.2, tone: wrap),
			cylinder(at: hand, radius: 1.9, length: 3, axis: .z, tone: handTone),
		])
	}

	private static func head(skin: UInt8 = 178, dark: UInt8 = 115, tusk: UInt8 = 250, crest: UInt8 = 242) -> Model {
		var parts: [Solid] = [
			limb(from: at(3, 0, 25.5), to: at(5.5, 0, 28.5), radius: 1.8, tone: skin),
			armour(length: 5.5, width: 6, z: 27.5...32, x: 6.5, front: 1, rear: 1, side: 1, corner: 1.4, tone: skin),
			box(length: 1.4, width: 5.6, z: 30.4...31.4, x: 9, tone: dark),
			box(length: 4.5, width: 5, z: 26.8...28.8, x: 8.2, tone: dark),
			wedge(length: 9, width: 1.5, z: 31...37.5, x: 4.5, rising: .xPlus, tone: crest),
		]
		for side: Float in [-1, 1] {
			parts.append(box(length: 0.8, width: 1.5, z: 29.3...30.1, x: 9.25, y: side * 1.4, tone: 235))
			parts.append(barrel(from: at(9.6, side * 2.4, 27.6), to: at(10.6, side * 2.9, 31.6), caliber: 1.5, tone: tusk))
			parts.append(limb(from: at(5.5, side * 2.7, 30), to: at(1.5, side * 4.5, 31.5), radius: 1.45, tone: skin))
			parts.append(limb(from: at(1.5, side * 4.5, 31.5), to: at(-2, side * 5.2, 34.8), radius: 0.85, tone: skin))
		}
		return Model(parts)
	}

	private static var spear: Model {
		Model([
			barrel(from: at(-4, 5.5, 0.5), to: at(12, 5.5, 28), caliber: 1.7, tone: 95),
			barrel(from: at(12, 5.5, 28), to: at(14.5, 5.5, 31), caliber: 2.6, tone: 240),
			Solid.pyramid(from: at(13.6, 4.8, 30.4), to: at(15.4, 6.2, 32.8), tone: 250),
		])
	}

	private static var javelin: Model {
		Model([
			barrel(from: at(-8.5, 6, 24.5), to: at(11, 6, 29.5), caliber: 1.5, tone: 100),
			barrel(from: at(11, 6, 29.5), to: at(13.5, 6, 30.3), caliber: 2.4, tone: 245),
			Solid.pyramid(from: at(12.8, 5.3, 29.9), to: at(14.6, 6.7, 31.5), tone: 252),
		])
	}

	private static var backGear: Model {
		Model([
			barrel(from: at(-4, 2.5, 13), to: at(-7, 3.5, 27), caliber: 1.3, tone: 90),
			barrel(from: at(-4, -1.5, 13), to: at(-7.5, -2.5, 26), caliber: 1.3, tone: 90),
			barrel(from: at(-7, 3.5, 27), to: at(-7.8, 3.8, 29.5), caliber: 1.8, tone: 240),
			barrel(from: at(-7.5, -2.5, 26), to: at(-8.3, -2.8, 28.5), caliber: 1.8, tone: 240),
			box(length: 2, width: 2.2, z: 13.5...15.5, x: 2.5, y: 4.2, tone: 235),
			box(length: 0.5, width: 0.6, z: 14.3...14.9, x: 3.6, y: 4.75, tone: 40),
			box(length: 0.5, width: 0.6, z: 14.3...14.9, x: 3.6, y: 3.65, tone: 40),
		])
	}

	private static var raptor: Model {
		var parts: [Solid] = [
			armour(length: 14, width: 7.5, z: 11...17, front: 2, rear: 1.5, side: 1.5, corner: 2, tone: 118),
			box(length: 10, width: 6, z: 10.5...12, x: 0.5, tone: 145),
			limb(from: at(5.5, 0, 15.5), to: at(7.5, 0, 19), radius: 2.8, tone: 118),
			limb(from: at(7.5, 0, 19), to: at(9, 0, 21.5), radius: 2.3, tone: 118),
			armour(length: 4.5, width: 4.8, z: 20.5...24, x: 10.5, front: 1, rear: 1, side: 1, corner: 1.2, tone: 122),
			box(length: 1.2, width: 4.6, z: 23...23.8, x: 12.4, tone: 95),
			barrel(from: at(12.5, 0, 21.8), to: at(15, 0, 21.4), caliber: 3.4, tone: 125),
			barrel(from: at(15, 0, 21.4), to: at(17.2, 0, 21.2), caliber: 2.4, tone: 120),
			box(length: 1, width: 2, z: 20.6...21.8, x: 17.6, tone: 90),
			box(length: 4.5, width: 3, z: 19.8...20.9, x: 14.5, tone: 110),
			barrel(from: at(-6.5, 0, 14.5), to: at(-13, 0, 12.5), caliber: 3, tone: 118),
			barrel(from: at(-13, 0, 12.5), to: at(-19, 0, 14), caliber: 2.2, tone: 112),
			barrel(from: at(-19, 0, 14), to: at(-23.5, 0, 12), caliber: 1.4, tone: 105),
			box(length: 5, width: 8.5, z: 16.5...18, x: -1, tone: 75),
		]
		var lines: [Line] = []
		for side: Float in [-1, 1] {
			parts.append(box(length: 0.9, width: 1.1, z: 22.2...23, x: 12.6, y: side * 1.6, tone: 240))
			for i: Float in [0, 1, 2] {
				parts.append(box(length: 0.9, width: 0.7, z: 20.2...21, x: 13 + i * 1.4, y: side * 1.5, tone: 248))
			}
			parts.append(limb(from: at(5, side * 3, 14), to: at(7.5, side * 3.4, 11.5), radius: 1.2, tone: 118))
			parts.append(box(length: 1.6, width: 1.4, z: 10.8...11.8, x: 8.2, y: side * 3.4, tone: 110))
			lines.append(Line(from: at(8.8, side * 3.4, 11), to: at(9.8, side * 3.4, 10.4), tone: 245))
			parts.append(limb(from: at(-2.5, side * 3, 14.5), to: at(1.5, side * 3.4, 9.5), radius: 2.4, tone: 118))
			parts.append(limb(from: at(1.5, side * 3.4, 9.5), to: at(-1.5, side * 3.4, 4), radius: 1.8, tone: 112))
			parts.append(limb(from: at(-1.5, side * 3.4, 4), to: at(2.5, side * 3.4, 1), radius: 1.5, tone: 105))
			parts.append(box(length: 3.5, width: 2.6, z: 0...1.4, x: 3.5, y: side * 3.4, tone: 100))
			for t: Float in [-0.7, 0.7] {
				parts.append(box(length: 1.2, width: 0.8, z: 0...0.9, x: 5.4, y: side * 3.4 + t, tone: 245))
			}
		}
		return Model(parts, lines: lines)
	}

	private static var riderSpear: Model {
		Model([
			barrel(from: at(-1, 5.5, 8), to: at(11, 5.5, 30), caliber: 1.6, tone: 95),
			barrel(from: at(11, 5.5, 30), to: at(13.5, 5.5, 32), caliber: 2.4, tone: 240),
			Solid.pyramid(from: at(12.8, 4.8, 31.5), to: at(14.4, 6.2, 33.4), tone: 250),
		])
	}

	private static var robe: Model {
		Model([
			armour(length: 8, width: 12, z: 8...15, front: 2.5, rear: 2.5, side: 3, corner: 2.5, tone: 150),
			armour(length: 7, width: 10, z: 13...18, front: 2, rear: 2, side: 2.5, corner: 2, tone: 120),
			box(length: 6, width: 9, z: 16.5...18.5, tone: 65),
			box(length: 1.2, width: 2.2, z: 17...18.2, x: 3.2, tone: 210),
			armour(length: 6.5, width: 8.5, z: 18...25.5, x: 1.5, front: 2, rear: 1, side: 1.5, corner: 1.8, tone: 135),
			box(length: 1.5, width: 2.5, z: 21...23, x: 4.6, tone: 220),
		])
	}
}
