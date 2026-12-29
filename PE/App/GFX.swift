import GFX
import CORE
import SpriteKit

@MainActor
extension CGPoint {

	static var footprint: CGPoint {
		let anchor = Canvas.fantasy.anchor
		return CGPoint(x: CGFloat(anchor.x), y: CGFloat(anchor.y))
	}
}

@MainActor
extension SKTexture {

	static let cursor = gridHighlight(color: .cursor)
	static let selection = gridHighlight(color: .selectedCursor)

	private static func gridHighlight(color: SKColor) -> SKTexture {
		let image = Tiles.gridHighlight(on: .fantasy).cgImage!.tinted(color.cgColor)!
		let texture = SKTexture(cgImage: image)
		texture.filteringMode = .nearest
		return texture
	}

	private struct Key: Hashable {
		let model: UnitModel
		let facing: Facing
		let team: Team?
	}
	private static var figures: [Key: SKTexture] = [:]

	static func figure(_ model: UnitModel, _ facing: Facing, team: Team?) -> SKTexture {
		let key = Key(model: model, facing: facing, team: team)
		if let texture = figures[key] { return texture }
		let shape = model.figure.model.rotated(facing.turn)
		let texture = SKTexture(cgImage: Renderer.fantasy.image(shape, team: team?.rgb ?? 0x808080)!)
		texture.filteringMode = .nearest
		figures[key] = texture
		return texture
	}
}

extension UnitModel {
	var figure: Fantasy {
		switch self {
		case .spearman: .spearman
		case .swordsman: .swordsman
		case .archer: .archer
		case .knight: .knight
		case .pyromancer: .pyromancer
		case .warden: .warden
		case .bladedancer: .bladedancer
		case .longbowman: .longbowman
		case .stagRider: .stagRider
		case .windcaller: .windcaller
		case .grunt: .grunt
		case .mauler: .mauler
		case .bowhunter: .bowhunter
		case .wolfRider: .wolfRider
		case .shaman: .shaman
		case .spearguard: .spearguard
		case .stalker: .stalker
		case .headhunter: .headhunter
		case .raptorRider: .raptorRider
		case .hexer: .hexer
		}
	}
}

extension Facing {
	var turn: Turn {
		switch self {
		case .east: .none
		case .north: .right
		case .west: .half
		case .south: .left
		}
	}
}
