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
		plate.position.y = -10
		plate.zPosition = 2.3
		plate.name = "hp"
		root.addChild(plate)
		let arrow = SKShapeNode(path: .make { path in
			path.move(to: CGPoint(x: 7, y: 0))
			path.addLine(to: CGPoint(x: -5, y: 5))
			path.addLine(to: CGPoint(x: -3, y: 0))
			path.addLine(to: CGPoint(x: -5, y: -5))
			path.closeSubpath()
		})
		arrow.fillColor = owner.color
		arrow.strokeColor = .black
		arrow.isAntialiased = false
		arrow.zPosition = 2.2
		arrow.name = "heading"
		root.addChild(arrow)
		root.orient(model, facing)
		return root
	}
}

extension SKNode {
	var body: SKSpriteNode? { childNode(withName: "body") as? SKSpriteNode }

	func orient(_ model: UnitModel, _ facing: Facing) {
		body?.texture = .figure(model, facing)
		let offset = facing.step.point * (20.0 / CGSize.tile.height)
		let heading = childNode(withName: "heading")
		heading?.position = offset
		heading?.zRotation = atan2(offset.y, offset.x)
	}

	func update(hp: UInt8) {
		(childNode(withName: "hp") as? SKSpriteNode)?.texture = .hp(hp)
	}
}
