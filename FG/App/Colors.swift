import SpriteKit
import FCOR

extension SKColor {

	static func hex(_ rgb: UInt32) -> SKColor {
		SKColor(
			red: CGFloat((rgb >> 16) & 0xFF) / 255.0,
			green: CGFloat((rgb >> 8) & 0xFF) / 255.0,
			blue: CGFloat((rgb >> 0) & 0xFF) / 255.0,
			alpha: 1.0
		)
	}

	static var selectedCursor: SKColor { .hex(0xE06050) }

	static var fieldSurface: SKColor { .hex(0xDAD8D6) }
	static var forestSurface: SKColor { .hex(0xA0C0A7) }
	static var roughSurface: SKColor { .hex(0xBFBFB7) }
	static var mountainSurface: SKColor { .hex(0xA7A79F) }
	static var waterSurface: SKColor { .hex(0x90C0F0) }
}

extension Team {
	var color: SKColor {
		switch self {
		case .red: .hex(0xE44532)
		case .blue: .hex(0x3882FF)
		case .green: .hex(0x249C61)
		case .gold: .hex(0xF9B322)
		}
	}
}

extension PlayerID {
	var color: SKColor { Team(rawValue: rawValue)?.color ?? .gray }
	var label: String { self == .none ? "Free" : "P\(rawValue + 1)" }
}
