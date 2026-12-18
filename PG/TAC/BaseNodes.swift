import SpriteKit

@MainActor
struct BaseNodes {
	var menu: MenuNodes
	var status: PixelTextNode
	var icon: SKSpriteNode
}

struct Status {
	var text: String = ""
	var flag: SKTexture?
}

private enum OverlayZ {
	// The 64×64 map uses 127 depth layers, plus offsets for sprites and effects.
	static let flag: CGFloat = 256.0
	static let status = flag + 1.0
	static let menu = status + 1.0
}

extension TACScene {

	func makeBaseNodes() -> BaseNodes {
		BaseNodes(
			menu: addMenu(),
			status: addStatus(),
			icon: addIcon()
		)
	}

	func addMenu() -> MenuNodes {
		let menu = MenuNodes.make()
		menu.root.zPosition = OverlayZ.menu
		camera?.addChild(menu.root)
		return menu
	}

	func addStatus() -> PixelTextNode {
		let status = PixelTextNode()
		status.zPosition = OverlayZ.status
		camera?.addChild(status)
		return status
	}

	func addIcon() -> SKSpriteNode {
		let node = SKSpriteNode()
		node.zPosition = OverlayZ.flag
		node.size = CGSize(width: 24.0, height: 12.0)
		camera?.addChild(node)
		return node
	}
}

extension BaseNodes {

	func layout(size: CGSize) {
		let inset = 4.0 as CGFloat
		status.position = CGPoint(
			x: inset - size.width / 2.0,
			y: inset - size.height / 2.0
		)
		icon.position = CGPoint(
			x: size.width / 2.0 - 20.0,
			y: size.height / 2.0 - 12.0
		)
	}

	func updateStatus(_ data: Status) {
		status.text = data.text
		icon.texture = data.flag
	}
}
