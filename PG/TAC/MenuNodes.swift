import SpriteKit
import COR

@MainActor
struct MenuNodes {
	var root: SKNode
	var items: [16 of MenuSlotNode]
	var text: SKLabelNode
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
			frame.slot = .item(index)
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

		let text = SKLabelNode(fontNamed: "Menlo")
		text.fontSize = 16.0
		text.fontColor = .white
		text.numberOfLines = 0
		text.lineBreakMode = .byWordWrapping
		text.horizontalAlignmentMode = .left
		text.verticalAlignmentMode = .top
		text.setScale(0.5)
		text.preferredMaxLayoutWidth = (gridSize.width - 24.0) / text.xScale
		text.position = CGPoint(x: 12.0 - gridSize.width / 2.0, y: (gridSize.height + depth) / 2.0 - 12.0)
		text.zPosition = 1.0
		root.addChild(text)

		func makeSide(slot: (Int) -> MenuSlot, sign: CGFloat) -> [4 of MenuSlotNode] {
			[4 of MenuSlotNode] { index in
				let frame = MenuSlotNode(texture: .BTN_0)
				frame.size = buttonSize
				frame.slot = slot(index)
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

		return MenuNodes(
			root: root,
			items: items,
			text: text,
			left: makeSide(slot: MenuSlot.left, sign: -1.0),
			right: makeSide(slot: MenuSlot.right, sign: 1.0)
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

	func redrawMenu(_ menuState: Menu) {
		updateMenu(menuState)
	}

	fileprivate static func buttonY(_ index: Int) -> CGFloat {
		gridSize.height / 2.0
			- itemSize.height / 2.0
			- CGFloat(index) * itemSize.height
	}

	func setMenuButton(_ slot: MenuSlot, pressed: Bool) {
		guard let frame = sideButton(slot) else { return }
		frame.isPressed = pressed
		updateButtonAppearance(frame)
	}

	private func updateButtonAppearance(_ frame: MenuSlotNode) {
		frame.texture = frame.isPressed ? .BTN_1 : frame.isSelected ? .BTN_2 : .BTN_0
		frame.icon?.position.y = Self.buttonTravel / 2.0 * (frame.isPressed ? -1.0 : 1.0)
	}

	private func sideButton(_ slot: MenuSlot) -> MenuSlotNode? {
		switch slot {
		case .left(let index) where (0 ..< 4).contains(index): left[index]
		case .right(let index) where (0 ..< 4).contains(index): right[index]
		case .left, .right: nil
		case .item: nil
		}
	}

	func updateMenu(_ menuState: Menu) {
		switch menuState.display {
		case .items(let content):
			text.isHidden = true
			updateItems(content, cursor: menuState.cursor)
		case .text(let body):
			for frame in items { frame.isHidden = true }
			if text.text != body { text.text = body }
			text.isHidden = false
		}
		for index in 0 ..< 4 {
			for frame in [left[index], right[index]] {
				frame.icon?.texture = menuState[frame.slot].icon
				frame.isSelected = frame.slot == menuState.selectedSideButton
				updateButtonAppearance(frame)
			}
		}
	}

	private func updateItems(_ content: [MenuItem], cursor: Int) {
		let pageStart = cursor / 16 * 16
		for offset in 0 ..< 16 {
			let frame = items[offset]
			let index = pageStart + offset
			frame.slot = .item(index)
			frame.isHidden = !content.indices.contains(index)
			guard !frame.isHidden else { continue }
			frame.texture = cursor == index ? .highlighted : .clear
			let texture = content[index].icon
			frame.icon?.texture = texture
			let size = texture.size()
			let scale = size.width > 0 && size.height > 0
				? min(1, min(Self.itemSize.width / size.width, Self.itemSize.height / size.height))
				: 1
			frame.icon?.size = CGSize(width: size.width * scale, height: size.height * scale)
		}
	}

	func menuSlot(at scenePoint: CGPoint, in scene: SKScene) -> MenuSlot? {
		let point = root.convert(scenePoint, from: scene)
		for node in root.nodes(at: point) {
			var current: SKNode? = node
			while let hit = current {
				if let frame = hit as? MenuSlotNode, !frame.isHidden { return frame.slot }
				current = hit.parent
			}
		}
		return nil
	}
}

final class MenuSlotNode: SKSpriteNode {
	var slot: MenuSlot = .item(0)
	var icon: SKSpriteNode?
	var isPressed = false
	var isSelected = false
}

@MainActor
extension Input {

	var menuSlot: MenuSlot? {
		guard case .action(let button?, let modifiers) = self else { return nil }
		if modifiers == .left { return .left(button.index) }
		if modifiers == .right { return .right(button.index) }
		return nil
	}

	init(slot: MenuSlot) {
		guard let modifier = slot.modifier else {
			self = .tile(XY(slot.index, 0))
			return
		}
		self = .action(InputAction.all[slot.index], modifiers: modifier)
	}
}
