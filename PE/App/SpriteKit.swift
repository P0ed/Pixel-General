import SpriteKit
import CORE
import GFX

extension XY {

	var point: CGPoint {
		CGPoint(x: CGFloat(x + y), y: CGFloat(y - x) * 0.5) * CGSize.tile.height
	}
}

extension CGPoint {

	var length: Double { sqrt(x * x + y * y) }

	static func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
		CGPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
	}

	static func - (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
		CGPoint(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
	}

	static func * (lhs: CGPoint, rhs: CGFloat) -> CGPoint {
		CGPoint(x: lhs.x * rhs, y: lhs.y * rhs)
	}
}

extension CGSize {
	static var tile: CGSize {
		.init(width: Canvas.fantasy.width, height: Canvas.fantasy.baseHeight)
	}
	static var tile3D: CGSize {
		.init(width: Canvas.fantasy.width, height: Canvas.fantasy.height)
	}
}

extension SKAction {
	static let cameraPositionKey = "camera.position"
}
