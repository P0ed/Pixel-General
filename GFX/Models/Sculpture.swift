extension Material {
	static let ink = matte(0x282033)
	static let boot = matte(0x503039)
	static let leather = matte(0x8B4830)
	static let bark = matte(0x693128)
	static let wood = matte(0xC4783C)
	static let linen = matte(0xF9D8A0)
	static let ivory = matte(0xFFF2CF)
	static let iron = metal(0x59607B)
	static let steel = metal(0x95AECE)
	static let silver = metal(0xDDF2FF)
	static let bronze = metal(0xC57533)
	static let gold = metal(0xFFCA55)
	static let jade = metal(0x3CBA92)
	static let pine = matte(0x1C6457)
	static let plum = matte(0x603575)
	static let moss = matte(0x88BC4C)
	static let sky = glow(0x40F4FF)
	static let ember = glow(0xFF9A1E)
}

extension Solid {
	func painted(_ material: Material) -> Solid {
		var solid = self
		solid.material = material
		return solid
	}
}

struct Sculpture {
	var model = Model([])
	var offset = V3.zero
	var scale: Float = 1.5

	private func point(_ p: V3) -> V3 {
		Volume.center + (p + offset) * scale
	}

	mutating func block(_ paint: Material, _ center: V3, _ size: V3) {
		let p = point(center), r = size * (scale / 2)
		model.add(Solid.box(from: p - r, to: p + r).painted(paint))
	}

	mutating func oval(_ paint: Material, _ center: V3, _ radii: V3) {
		let p = point(center), r = radii * scale
		var solid = Solid.box(from: p - r, to: p + r)
		for a: Float in [-1, 1] {
			for b: Float in [-1, 1] {
				let x = a / r.x, y = b / r.y, z = b / r.z
				for n in [V3(x,y,0), V3(x,0,z), V3(0,a / r.y,z)] {
					solid.planes.append(Plane(normal: n, offset: n.dot(p) + 1.414214))
				}
				for c: Float in [-1, 1] {
					let n = V3(x,y,c / r.z)
					solid.planes.append(Plane(normal: n, offset: n.dot(p) + 1.732051))
				}
			}
		}
		model.add(solid.painted(paint))
	}

	mutating func layer(_ paint: Material, _ base: V3, _ top: V3, _ lower: Float, _ upper: Float, width: Float = 1) {
		loft(paint, base, top, lower, upper, V3(0,0,1), V3(1,0,0), V3(0,width,0))
	}

	mutating func rod(_ paint: Material, _ start: V3, _ end: V3, _ radius: Float, _ tip: Float? = nil, flat: Float = 1) {
		let axis = (end - start).normalized
		let u = abs(axis.y) > 0.999 ? V3(1,0,0) : V3(axis.z,0,-axis.x).normalized
		let v = V3(axis.y * u.z, axis.z * u.x - axis.x * u.z, -axis.y * u.x)
		loft(paint, start, end, radius, tip ?? radius, axis, u, v * flat)
	}

	private mutating func loft(_ paint: Material, _ start: V3, _ end: V3, _ lower: Float, _ upper: Float,
		_ axis: V3, _ u: V3, _ v: V3
	) {
		let a = point(start), b = point(end)
		let span = b - a
		let r = lower * scale, t = upper * scale
		let extent = V3(abs(u.x) + abs(v.x), abs(u.y) + abs(v.y), abs(u.z) + abs(v.z))
		var planes = [Plane(normal: -axis, through: a), Plane(normal: axis, through: b)]
		let x = u * (1 / u.dot(u)), y = v * (1 / v.dot(v))
		let d: Float = 0.707107
		for n in [x, -x, y, -y, (x+y)*d, (x-y)*d, (y-x)*d, (-x-y)*d] {
			let side = n + axis * ((r - t - n.dot(span)) / axis.dot(span))
			planes.append(Plane(normal: side, offset: side.dot(a) + r))
		}
		let min = (a - extent * r).min(b - extent * t)
		let max = (a + extent * r).max(b + extent * t)
		model.add(Solid(planes: planes, from: min, to: max).painted(paint))
	}

	mutating func line(_ start: V3, _ end: V3, tone: UInt8) {
		model.lines.append(Line(from: point(start), to: point(end), tone: tone))
	}
}
