import SpriteKit
import FCOR
import GFX

typealias Unit = FCOR.Unit

extension Unit {
	@MainActor func sprite(team: Team?) -> SKNode {
		let root = SKNode()
		let body = SKSpriteNode.figure(model, facing, team: team)
		body.name = "body"
		body.zPosition = 0.2
		root.addChild(body)
		let plate = SKSpriteNode(texture: .hp(hp))
		plate.position.y = -21
		plate.zPosition = 2.3
		plate.name = "hp"
		root.addChild(plate)
		return root
	}
}

extension SKSpriteNode {
	private static let shadow: SKTexture = {
		var bitmap = Bitmap(width: 64, height: 28)
		for y in 0..<bitmap.height {
			for x in 0..<bitmap.width {
				let dx = (Float(x) - 31.5) / 32
				let dy = (Float(y) - 13.5) / 14
				let falloff = max(0, 1 - dx * dx - dy * dy)
				bitmap[x,y] = (0, UInt8(falloff * 95))
			}
		}
		let texture = SKTexture(cgImage: bitmap.cgImage!)
		texture.filteringMode = .nearest
		return texture
	}()

	static func figure(_ model: UnitModel, _ facing: Facing, team: Team?) -> SKSpriteNode {
		let body = SKSpriteNode(texture: .figure(model, facing, team: team))
		body.anchorPoint = .footprint
		let ground = SKSpriteNode(texture: shadow)
		ground.zPosition = -0.1
		if model.stats.moveType == .mounted { ground.setScale(1.25) }
		body.addChild(ground)
		return body
	}
}

extension SKNode {
	var body: SKSpriteNode? { childNode(withName: "body") as? SKSpriteNode }

	func orient(_ model: UnitModel, _ facing: Facing, team: Team?) {
		body?.texture = .figure(model, facing, team: team)
	}

	func update(hp: UInt8) {
		(childNode(withName: "hp") as? SKSpriteNode)?.texture = .hp(hp)
	}
}
