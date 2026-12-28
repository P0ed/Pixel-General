import SpriteKit

@MainActor
struct BaseNodes {
	var menu: MenuNodes
	var status: PixelTextNode
}

struct Status {
	var text: String = ""
}

private enum OverlayZ {
	static let status: CGFloat = 256.0
	static let menu = status + 1.0
}

extension TACScene {

	func makeBaseNodes() -> BaseNodes {
		BaseNodes(
			menu: addMenu(),
			status: addStatus()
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
}

extension BaseNodes {

	func layout(size: CGSize) {
		let inset = 4.0 as CGFloat
		status.position = CGPoint(
			x: inset - size.width / 2.0,
			y: inset - size.height / 2.0
		)
	}

	func updateStatus(_ data: Status) {
		status.text = data.text
	}
}
