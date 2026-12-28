import GFX
import FCOR
import SpriteKit

@MainActor
extension CGImage {

	static let surface = Tiles.surface(on: .fantasy).cgImage!

	static let frame = Tiles.grid(on: .fantasy).cgImage!

	private static var decorations: [Decoration: CGImage] = [:]

	enum Decoration: Hashable {
		case city(Tiles.Variant)
		case road([GFX.Direction])
		case bridge(GFX.Axis)

		@MainActor var image: CGImage? {
			switch self {
			case .city(let variant): Renderer.building.on(.fantasy).image(Settlements.city(variant: variant))
			case .road(let directions): Renderer.decal.on(.fantasy).image(Roads.road(directions))
			case .bridge(let axis): Renderer.decal.on(.fantasy).image(Roads.bridge(along: axis))
			}
		}
	}

	static func decoration(_ decoration: Decoration) -> CGImage {
		if let image = decorations[decoration] { return image }
		let image = decoration.image!
		decorations[decoration] = image
		return image
	}
}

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
	}
	private static var figures: [Key: SKTexture] = [:]

	static func figure(_ model: UnitModel, _ facing: Facing) -> SKTexture {
		let key = Key(model: model, facing: facing)
		if let texture = figures[key] { return texture }
		let shape = model.figure.model.rotated(facing.turn)
		let texture = SKTexture(cgImage: Renderer.unit.on(.fantasy).image(shape)!)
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
