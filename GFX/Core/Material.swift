enum Material: Sendable {
	case matte(UInt32)
	case metal(UInt32)
	case glow(UInt32)
	case team

	func color(team: UInt32, light: Float) -> V3 {
		let hex: UInt32
		let brightness: Float
		let glint: Float
		switch self {
		case .matte(let color):
			hex = color
			brightness = light
			glint = 0
		case .metal(let color):
			hex = color
			brightness = max(0, light * 1.24 - 0.18)
			glint = max(0, light - 0.83) * 295
		case .glow(let color):
			hex = color
			brightness = 0.8 + light * 0.2
			glint = max(0, light - 0.7) * 180
		case .team:
			hex = team
			brightness = light * 1.13
			glint = max(0, light - 0.87) * 170
		}
		let pigment = V3(Float(hex >> 16 & 255), Float(hex >> 8 & 255), Float(hex & 255))
		let shadow = V3(17, 15, 34)
		return shadow + (pigment - shadow) * brightness + V3(glint, glint, glint)
	}
}

extension Renderer.Raster {
	func rgba(_ model: Model, team: UInt32) -> [UInt8] {
		var bytes = bitmap.rgba
		guard model.solids.contains(where: { $0.material != nil }) else { return bytes }
		for i in ids.indices where ids[i] >= 0 {
			guard let material = model.solids[Int(ids[i])].material else { continue }
			var light = Float(bitmap.gray[i]) / 255
			if !outlined[i] {
				let x = i % bitmap.width, y = i / bitmap.width
				if y >= 3 && depths[i - 3 * bitmap.width] > depths[i] + 1.5 { light *= 0.76 }
				if x >= 2 && depths[i - 2] > depths[i] + 1.5 { light *= 0.84 }
			}
			let color = material.color(team: team, light: light)
			bytes[i * 4] = UInt8(clamping: Int(color.x))
			bytes[i * 4 + 1] = UInt8(clamping: Int(color.y))
			bytes[i * 4 + 2] = UInt8(clamping: Int(color.z))
		}
		return bytes
	}
}
