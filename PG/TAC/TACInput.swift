import SpriteKit
import UIKit
import COR
import SFX

extension TACScene {

	@discardableResult
	func handle(key: UIKey) -> Bool {
		guard let input = keyboardInput(key) else { return false }
		pressInput(input)
		return true
	}

	@discardableResult
	func handle(keyUp key: UIKey, cancelled: Bool) -> Bool {
		guard pressedSlot != nil else { return false }
		if cancelled {
			cancelPress()
			return true
		}
		if let modifiers = InputModifiers(modifierKey: key) {
			releaseInput(.action(nil, modifiers: modifiers))
			return true
		}
		guard let input = keyboardInput(key) else { return false }
		releaseInput(input)
		return true
	}

	private func keyboardInput(_ key: UIKey) -> Input? {
		if menuState != nil, key.keyCode == .keyboardDeleteOrBackspace { return .menu }
		return Input(key: key)
	}

	func pressInput(_ input: Input) {
		guard menuState != nil, let slot = input.menuSlot
		else { return apply(input) }
		guard slot != pressedSlot else { return }
		press(slot)
	}

	func releaseInput(_ input: Input) {
		guard let slot = pressedSlot, case .action(let button, let modifiers) = input
		else { return }
		let modifier = slot.modifier
		if let button {
			guard button.index == slot.index else { return }
			release(fire: input.menuSlot == slot)
		} else if !modifier.isEmpty, modifiers.contains(modifier) {
			release(fire: false)
		}
	}

	func processTouch(at scenePoint: CGPoint) {
		guard let nodes, let baseNodes else { return }
		if menuState == nil {
			if let input = nodes.map.tile(at: scenePoint) {
				apply(input)
			}
		} else {
			guard self.nodes(at: scenePoint)
				.contains(where: { n in n == baseNodes.menu.root })
			else { return apply(.menu) }

			switch baseNodes.menu.menuHit(at: scenePoint, in: self) {
			case .button(let slot): press(slot)
			case .item(let index): itemTouch = (index, scenePoint)
			case nil: break
			}
		}
	}

	func releaseTouch(at scenePoint: CGPoint) {
		guard itemTouch != nil || pressedSlot != nil else { return }
		let hit = baseNodes?.menu.menuHit(at: scenePoint, in: self)
		if let itemTouch {
			self.itemTouch = nil
			let delta = scenePoint - itemTouch.origin
			if abs(delta.y) > 48, abs(delta.y) > abs(delta.x) {
				apply(.target(delta.y > 0 ? .next : .prev))
			} else if hit == .item(itemTouch.index) {
				apply(.tile(XY(itemTouch.index, 0)))
			}
		} else if let slot = pressedSlot {
			release(fire: hit == .button(slot))
		}
	}

	func cancelPress() {
		itemTouch = nil
		release(fire: false)
	}

	private func press(_ slot: MenuAction) {
		release(fire: false)
		pressedSlot = slot
		chordModifier = !slot.modifier.isEmpty && slot.modifier.isKeyDown ? slot.modifier : nil
		sounds.play(.click)
	}

	private func release(fire: Bool) {
		guard let slot = pressedSlot else { return }
		pressedSlot = nil
		chordModifier = nil
		sounds.play(.click)
		if fire, menuState != nil { apply(Input(slot: slot)) }
	}
}

extension InputModifiers {

	@MainActor
	init?(modifierKey key: UIKey) {
		switch key.keyCode {
		case .keyboardLeftAlt, .keyboardRightAlt: self = .left
		case .keyboardLeftShift, .keyboardRightShift: self = .right
		default: return nil
		}
	}
}

extension Input {

	@MainActor
	init?(key: UIKey) {
		let shift = key.modifierFlags.contains(.shift)
		let option = key.modifierFlags.contains(.alternate)
		let mods: InputModifiers = [
			shift ? .right : [],
			option ? .left : [],
		]

		switch key.keyCode {
		case .keyboardReturnOrEnter, .keyboardSpacebar: self = .action(.a)
		case .keyboardDeleteOrBackspace: self = .action(.b)
		case .keyboardEscape: self = .menu
		case .keyboardTab: self = .target(shift ? .prev : .next)
		case .keyboardLeftArrow: self = .direction(.left, modifiers: mods)
		case .keyboardRightArrow: self = .direction(.right, modifiers: mods)
		case .keyboardDownArrow: self = .direction(.down, modifiers: mods)
		case .keyboardUpArrow: self = .direction(.up, modifiers: mods)

		default: switch key.charactersIgnoringModifiers.lowercased() {
		case "1": self = .action(.a, modifiers: .left)
		case "2": self = .action(.b, modifiers: .left)
		case "3": self = .action(.c, modifiers: .left)
		case "4": self = .action(.d, modifiers: .left)
		case "q": self = .action(.a, modifiers: .right)
		case "w": self = .action(.b, modifiers: .right)
		case "e": self = .action(.c, modifiers: .right)
		case "r": self = .action(.d, modifiers: .right)
		case "a": self = .action(.a, modifiers: mods)
		case "s": self = .action(.b, modifiers: mods)
		case "d": self = .action(.c, modifiers: mods)
		case "f": self = .action(.d, modifiers: mods)
		case "z": self = .scale(1)
		case "x": self = .scale(2)
		case "c": self = .scale(3)
		case "v": self = .menu
		default: return nil
		}
		}
	}
}
