import SpriteKit
import FCOR

extension SKColor {

	private static func hex(_ rgb: UInt32) -> SKColor {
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

	static var teamRed: SKColor { .hex(0xE44532) }
	static var teamBlue: SKColor { .hex(0x3882FF) }
	static var teamGreen: SKColor { .hex(0x249C61) }
	static var teamGold: SKColor { .hex(0xF9B322) }
}

extension Team {
	var color: SKColor {
		switch self {
		case .red: .teamRed
		case .blue: .teamBlue
		case .green: .teamGreen
		case .gold: .teamGold
		}
	}
}

extension PlayerID {
	var color: SKColor { Team(rawValue: rawValue)?.color ?? .gray }
	var label: String { self == .none ? "Free" : "P\(rawValue + 1)" }
}
