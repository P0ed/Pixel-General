import SpriteKit
import FCOR

@MainActor
struct MenuNodes {
	var root: SKNode
	var items: [16 of MenuSlotNode]
	var text: PixelTextNode
	var title: SKNode
	var left: [4 of MenuSlotNode]
	var right: [4 of MenuSlotNode]
}

extension MenuNodes {

	static func make() -> MenuNodes {
		let image = UIImage.menu
		let root = SKSpriteNode(texture: .menu)
		root.size = menuSize

		let insets = image.capInsets
		root.centerRect = CGRect(
			x: insets.left / image.size.width,
			y: insets.bottom / image.size.height,
			width: (image.size.width - insets.left - insets.right) / image.size.width,
			height: (image.size.height - insets.top - insets.bottom) / image.size.height
		)
		root.isHidden = true

		let items = [16 of MenuSlotNode] { index in
			let frame = MenuSlotNode(texture: .clear)
			frame.size = itemSize
			frame.hit = .item(index)
			let label = PixelTextNode()
			label.anchorPoint = CGPoint(x: 0.5, y: 0)
			label.position.y = -31
			label.zPosition = 3
			frame.label = label
			frame.addChild(label)
			frame.zPosition = 1.0

			let x = CGFloat(index % 4) * itemSize.width
			let y = CGFloat(index / 4) * itemSize.height
			frame.position = CGPoint(
				x: itemSize.width / 2.0 - gridSize.width / 2.0 + x,
				y: (gridSize.height - itemSize.height + depth) / 2.0 - y
			)

			let icon = SKSpriteNode(texture: nil)
			icon.zPosition = 1.0
			frame.icon = icon
			frame.addChild(icon)
			root.addChild(frame)
			return frame
		}

		let text = PixelTextNode(maxWidth: gridSize.width - 24)
		text.anchorPoint = CGPoint(x: 0, y: 1)
		text.position = CGPoint(x: 12 - gridSize.width / 2, y: (gridSize.height + depth - text.tileSize.height) / 2)
		text.zPosition = 1.0
		root.addChild(text)

		func makeSide(slot: (Int) -> MenuAction, sign: CGFloat) -> [4 of MenuSlotNode] {
			[4 of MenuSlotNode] { index in
				let frame = MenuSlotNode(texture: .BTN_0)
				frame.size = buttonSize
				frame.hit = .button(slot(index))
				let shortcut = PixelTextNode()
				shortcut.text = (sign < 0 ? ["Q","W","E","R"] : ["A","S","D","F"])[index]
				shortcut.position = CGPoint(x: -3, y: -30)
				frame.addChild(shortcut)
				frame.zPosition = 1.0
				frame.position = CGPoint(
					x: sign * (gridSize.width + side) / 2.0,
					y: gridSize.height / 2.0
					- itemSize.height / 2.0
					- CGFloat(index) * itemSize.height
					+ buttonTravel * 1.5
				)

				let icon = SKSpriteNode(texture: nil)
				icon.size = buttonIconSize
				icon.zPosition = 2.0
				icon.position.y = buttonTravel / 2.0
				frame.icon = icon
				frame.addChild(icon)
				root.addChild(frame)
				return frame
			}
		}

		let title = makeTitle()
		root.addChild(title)
		return MenuNodes(
			root: root,
			items: items,
			text: text,
			title: title,
			left: makeSide(slot: MenuAction.left, sign: -1.0),
			right: makeSide(slot: MenuAction.right, sign: 1.0)
		)
	}
}

private extension MenuNodes {
	static let showMenuActionKey = "menu.show"
	static let hideMenuActionKey = "menu.hide"

	static let itemSize = CGSize(width: 96.0, height: 72.0)
	static let gridSize = CGSize(width: itemSize.width * 4, height: itemSize.height * 4)
	static let buttonSize = CGSize(width: 28.0, height: 30.0)
	static let buttonIconSize = CGSize(width: 24.0, height: 24.0)
	static let buttonTravel = 2.0 as CGFloat
	static let side = 64.0 as CGFloat
	static let bezel = 4.0 as CGFloat
	static let depth = 8.0 as CGFloat

	static let menuSize = CGSize(
		width: gridSize.width + side * 2.0,
		height: gridSize.height + bezel * 2.0 + depth
	)
}

extension MenuNodes {

	func showMenu(_ menuState: Menu) {
		root.removeAction(forKey: Self.hideMenuActionKey)
		root.isHidden = false
		updateMenu(menuState)
		root.run(.fadeIn(withDuration: 0.1), withKey: Self.showMenuActionKey)
	}

	func hideMenu() {
		root.removeAction(forKey: Self.showMenuActionKey)
		root.run(
			.sequence([
				.fadeOut(withDuration: 0.1),
				.run { root.isHidden = true },
			]),
			withKey: Self.hideMenuActionKey
		)
	}

	var isHiding: Bool { root.action(forKey: Self.hideMenuActionKey) != nil }

	fileprivate static func buttonY(_ index: Int) -> CGFloat {
		gridSize.height / 2.0
			- itemSize.height / 2.0
			- CGFloat(index) * itemSize.height
	}

	func setMenuButton(_ slot: MenuAction, pressed: Bool) {
		guard let frame = sideButton(slot) else { return }
		frame.isPressed = pressed
		updateButtonAppearance(frame)
	}

	private func updateButtonAppearance(_ frame: MenuSlotNode) {
		frame.texture = frame.isPressed ? .BTN_1 : frame.isSelected ? .BTN_2 : .BTN_0
		frame.icon?.position.y = Self.buttonTravel / 2.0 * (frame.isPressed ? -1.0 : 1.0)
	}

	private func sideButton(_ slot: MenuAction) -> MenuSlotNode? {
		switch slot {
		case .left(let index) where (0 ..< 4).contains(index): left[index]
		case .right(let index) where (0 ..< 4).contains(index): right[index]
		case .left, .right: nil
		}
	}

	func updateMenu(_ menuState: Menu) {
		title.isHidden = !menuState.titleScreen
		if menuState.itemCount == 0 {
			for frame in items { frame.isHidden = true }
			text.text = menuState.text
			text.isHidden = false
		} else {
			text.isHidden = true
			updateItems(menuState)
		}
		for index in 0 ..< 4 {
			for (frame, button) in [(left[index], menuState.leftButtons[index]), (right[index], menuState.rightButtons[index])] {
				frame.isHidden = button.icon === SKTexture.clear
				frame.icon?.texture = button.icon
				frame.isSelected = button.highlighted
				updateButtonAppearance(frame)
			}
		}
	}

	private static var icons: [SKTexture: SKTexture] = [:]

	private static func lightIcon(_ icon: SKTexture) -> SKTexture {
		if let cached = icons[icon] { return cached }
		let image = CGImage.draw(size: icon.size()) { ctx in
			let bounds = CGRect(origin: .zero, size: icon.size())
			ctx.draw(icon.cgImage(), in: bounds)
			ctx.setBlendMode(.sourceIn)
			ctx.setFillColor(SKColor.hex(0xEADDB5).cgColor)
			ctx.fill(bounds)
		}
		let result = SKTexture(cgImage: image)
		result.filteringMode = .nearest
		icons[icon] = result
		return result
	}

	private func updateItems(_ menu: Menu) {
		for index in items.indices {
			let frame = items[index]
			frame.isHidden = index >= menu.itemCount
			guard !frame.isHidden else { continue }
			frame.texture = menu.cursor == index ? .highlighted : .clear
			frame.colorBlendFactor = 0.94
			frame.color = .hex(0x485D75)
			frame.label?.text = menu.items[index].label
			let texture = menu.items[index].icon
			let size = texture.size()
			frame.icon?.texture = size.width < 64 ? Self.lightIcon(texture) : texture
			let scale = size.width > 0 && size.height > 0
				? min(1, min(Self.itemSize.width / size.width, Self.itemSize.height / size.height))
				: 1
			frame.icon?.size = CGSize(width: size.width * scale, height: size.height * scale)
			frame.icon?.position.y = 5
		}
	}

	func buttonRectsInView(of scene: SKScene) -> [(slot: MenuAction, rect: CGRect)] {
		func viewRect(_ frame: CGRect) -> CGRect {
			let topLeft = root.convert(CGPoint(x: frame.minX, y: frame.maxY), to: scene)
			let bottomRight = root.convert(CGPoint(x: frame.maxX, y: frame.minY), to: scene)
			let origin = scene.convertPoint(toView: topLeft)
			let extent = scene.convertPoint(toView: bottomRight) - origin
			return CGRect(origin: origin, size: CGSize(width: extent.x, height: extent.y))
		}

		var rects: [(MenuAction, CGRect)] = []
		for index in 0 ..< 4 {
			rects.append((.left(index), viewRect(left[index].frame)))
			rects.append((.right(index), viewRect(right[index].frame)))
		}
		return rects
	}

	func menuHit(at scenePoint: CGPoint, in scene: SKScene) -> MenuHit? {
		let point = root.convert(scenePoint, from: scene)
		for node in root.nodes(at: point) {
			var current: SKNode? = node
			while let hit = current {
				if let frame = hit as? MenuSlotNode, !frame.isHidden { return frame.hit }
				current = hit.parent
			}
		}
		return nil
	}
}

enum MenuHit: Equatable { case item(Int), button(MenuAction) }

final class MenuSlotNode: SKSpriteNode {
	var hit: MenuHit = .item(0)
	var label: PixelTextNode?
	var icon: SKSpriteNode?
	var isPressed = false
	var isSelected = false
}
