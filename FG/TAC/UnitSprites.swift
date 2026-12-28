import SpriteKit
import FCOR

typealias Unit = FCOR.Unit

extension Unit {
	@MainActor var sprite: SKNode {
		let root = SKNode()
		let body = SKSpriteNode(texture: .figure(model, facing))
		body.name = "body"
		body.anchorPoint = .footprint
		body.color = owner.color
		body.colorBlendFactor = 0.32
		body.zPosition = 0.2
		root.addChild(body)
		let plate = SKSpriteNode(texture: .hp(hp))
		plate.position.y = -12
		plate.zPosition = 2.3
		plate.name = "hp"
		root.addChild(plate)
		return root
	}
}

extension SKNode {
	var body: SKSpriteNode? { childNode(withName: "body") as? SKSpriteNode }

	func orient(_ model: UnitModel, _ facing: Facing) {
		body?.texture = .figure(model, facing)
	}

	func update(hp: UInt8) {
		(childNode(withName: "hp") as? SKSpriteNode)?.texture = .hp(hp)
	}
}
