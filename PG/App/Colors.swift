import SpriteKit
import COR

private func * (color: SKColor, alpha: CGFloat) -> SKColor {
	color.withAlphaComponent(alpha)
}

extension SKColor {

	private static func hex(_ rgb: UInt32) -> SKColor {
		SKColor(
			red: CGFloat((rgb >> 16) & 0xFF) / 255.0,
			green: CGFloat((rgb >> 8) & 0xFF) / 255.0,
			blue: CGFloat((rgb >> 0) & 0xFF) / 255.0,
			alpha: 1.0
		)
	}

	static var baseSelection: SKColor { SKColor.hex(0x7F7F7F) * 0.47 }
	static var baseCursor: SKColor { .hex(0x303030) * 0.33 }

	static var lineSelection: SKColor { .hex(0x303030) * 0.47 }
	static var lineCursor: SKColor { .hex(0x303030) * 0.82 }

	static var cursor: SKColor { .hex(0xF7EF73) }
	static var selectedCursor: SKColor { .hex(0xE06050) }

	static var fieldSurface: SKColor { .hex(0xDAD8D6) }
	static var forestSurface: SKColor { .hex(0xA0C0A7) }
	static var roughSurface: SKColor { .hex(0xBFBFB7) }
	static var mountainSurface: SKColor { .hex(0xA7A79F) }
	static var waterSurface: SKColor { .hex(0x90C0F0) }
	static var seaSurface: SKColor { .hex(0x507CA8) }
	static var fortTint: SKColor { .hex(0x5A564F) }

	static func amberGreen8(_ level: UInt8) -> SKColor {
		let cl = UInt32(min(level, 7))
		let r = 0xAF - 0x9 * cl as UInt32
		let g = 0x9F + 0xC * cl as UInt32
		let b = 0x2F - 0x5 * cl as UInt32
		return .hex(r << 16 | g << 8 | b)
	}
}

extension Team {

	var color: SKColor {
		switch self {
		case .axis: Country.nor.color
		case .allies: Country.isr.color
		case .soviet: Country.rus.color
		case .none: Country.none.color
		}
	}
}

extension Country {

	var color: SKColor { .country(self) }
}

extension SKColor {

	static func country(_ country: Country) -> SKColor {
		switch country {
		case .nor: .hex(0xA6C6DF) // white field, blue cross — pale steel
		case .ned: .hex(0xD96A24) // royal orange
		case .ger: .hex(0x4E545E) // flag black stripe — field gray
		case .hun: .hex(0x4E8047) // flag green
		case .ukr: .hex(0xE3BC3F) // flag yellow
		case .bel: .hex(0x7FA33B) // flag green, chartreuse lean
		case .rus: .hex(0x992A24) // flag red, dark soviet crimson
		case .usa: .hex(0x4A5578) // flag navy, slate
		case .isr: .hex(0x62B7D9) // flag blue on white, light azure
		case .pak: .hex(0x275E43) // flag deep green
		case .irn: .hex(0x2FA05C) // flag green, emerald
		case .ind: .hex(0xEB9C4C) // saffron
		case .none: .hex(0x808080) // neutral / unowned / sea
		}
	}
}
