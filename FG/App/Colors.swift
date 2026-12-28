import SpriteKit
import FCOR

extension SKColor {

	fileprivate static func hex(_ rgb: UInt32) -> SKColor {
		SKColor(
			red: CGFloat((rgb >> 16) & 0xFF) / 255.0,
			green: CGFloat((rgb >> 8) & 0xFF) / 255.0,
			blue: CGFloat((rgb >> 0) & 0xFF) / 255.0,
			alpha: 1.0
		)
	}

	static var sceneBackground: SKColor { .hex(0x171C24) }
	static var menuIcon: SKColor { .hex(0xEADDB5) }
	static var menuSelection: SKColor { .hex(0x485D75) }

	static var cursor: SKColor { .hex(0xF7EF73) }
	static var selectedCursor: SKColor { .hex(0xE06050) }

	static var fieldSurface: SKColor { .hex(0xDAD8D6) }
	static var forestSurface: SKColor { .hex(0xA0C0A7) }
	static var roughSurface: SKColor { .hex(0xBFBFB7) }
	static var mountainSurface: SKColor { .hex(0xA7A79F) }
	static var waterSurface: SKColor { .hex(0x90C0F0) }

	static var lightningSpark: SKColor { .hex(0xFFF3A0) }
	static var waterOrb: SKColor { .hex(0x40E0D0) }
}

extension Team {

	var rgb: UInt32 {
		switch self {
		case .red: 0xE44532
		case .blue: 0x3882FF
		case .green: 0x249C61
		case .gold: 0xF9B322
		}
	}

	var color: SKColor { .hex(rgb) }
}

extension PlayerID {
	var color: SKColor { Team(rawValue: rawValue)?.color ?? .gray }
	var label: String { self == .none ? "Free" : "P\(rawValue + 1)" }
}
