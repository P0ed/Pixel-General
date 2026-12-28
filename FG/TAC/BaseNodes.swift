import SpriteKit

@MainActor
struct BaseNodes {
	var menu: MenuNodes
	var status: PixelTextNode
	var icon: SKSpriteNode
	var backdrop: SKSpriteNode
}

struct Status {
	var text: String = ""
}

private enum OverlayZ {
	static let button: CGFloat = 256.0
	static let status = button + 1.0
	static let menu = status + 1.0
}

extension TACScene {

	func makeBaseNodes() -> BaseNodes {
		let backdrop = SKSpriteNode(color: SKColor.hex(0x141820).withAlphaComponent(0.85), size: .zero)
		backdrop.zPosition = OverlayZ.status - 0.5
		backdrop.anchorPoint = .zero
		camera?.addChild(backdrop)
		return BaseNodes(
			menu: addMenu(),
			status: addStatus(),
			icon: addIcon(),
			backdrop: backdrop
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
		node.zPosition = OverlayZ.button
		node.texture = .menuButton
		node.size = CGSize(width: 28, height: 28)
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
		backdrop.position = CGPoint(x: -size.width/2, y: -size.height/2)
		icon.position = CGPoint(
			x: size.width / 2.0 - 20.0,
			y: size.height / 2.0 - 20.0
		)
	}

	func updateStatus(_ data: Status) {
		status.text = data.text
		backdrop.isHidden = data.text.isEmpty
		backdrop.size = CGSize(width: status.mapSize.width + 10, height: status.mapSize.height + 8)
		icon.isHidden = !menu.root.isHidden && !menu.isHiding
	}
}

private extension SKTexture {
	@MainActor static let menuButton = SKTexture(cgImage: CGImage.draw(size: CGSize(width: 28, height: 28)) { ctx in
		ctx.setFillColor(SKColor.hex(0x262634).cgColor)
		ctx.fill(CGRect(x: 0, y: 0, width: 28, height: 28))
		ctx.setFillColor(SKColor.white.cgColor)
		for y in [7,13,19] { ctx.fill(CGRect(x: 6, y: y, width: 16, height: 2)) }
	})
}
