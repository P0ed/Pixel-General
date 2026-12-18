import COR
import SpriteKit
import Foundation

@MainActor
struct Menu {
	var items: [MenuItem] = []
	var text: String = ""
	var leftButtons: [4 of MenuButton] = [.back, .space, .space, .space]
	var rightButtons: [4 of MenuButton] = [.space, .space, .space, .space]
	var cursor: Int = 0
	var action: MenuAction?
}

@MainActor
extension [Menu] {
	var top: Menu {
		get { self[count - 1] }
		set { self[count - 1] = newValue }
	}
}

enum MenuAction: Equatable { case left(Int), right(Int) }

extension MenuAction {

	var index: Int {
		switch self {
		case .left(let index), .right(let index): index
		}
	}

	var modifier: InputModifiers {
		switch self {
		case .left: .right
		case .right: []
		}
	}
}

@MainActor
extension Input {

	var menuSlot: MenuAction? {
		guard case .action(let button?, let modifiers) = self else { return nil }
		if modifiers == .right { return .left(button.index) }
		if modifiers.isEmpty { return .right(button.index) }
		return nil
	}

	init(slot: MenuAction) {
		self = .action(InputAction.all[slot.index], modifiers: slot.modifier)
	}
}

@MainActor
struct MenuItem {
	var icon: SKTexture = .clear
	var status: Status = .init()
}

@MainActor
struct MenuButton {
	var highlighted: Bool = false
	var icon: SKTexture = .clear
	var status: Status = .init()
	var action: Action?
	var update: (inout [Menu], MenuAction) -> Void = ø
}

extension MenuItem {
	static var space: Self { .init() }

	init(icon: SKTexture = .clear, status: String) {
		self.icon = icon
		self.status = .init(text: status)
	}
}

extension MenuButton {

	static var space: Self { .init() }

	static var back: Self {
		.pop(icon: .arrowLeft, status: "Back")
	}

	static func close(icon: SKTexture, status: String, action: Action? = nil, update: @MainActor @escaping () -> Void = ø) -> Self {
		.close(icon: icon, status: .init(text: status), action: action, update: update)
	}

	static func close(icon: SKTexture, status: Status, action: Action? = nil, update: @MainActor @escaping () -> Void = ø) -> Self {
		.init(
			icon: icon,
			status: status,
			action: action,
			update: { stk, _ in update(); stk = [] }
		)
	}

	static func apply(icon: SKTexture, status: String, action: Action? = nil) -> Self {
		.init(icon: icon, status: .init(text: status), action: action, update: ø)
	}

	static func toggle(
		highlighted: @autoclosure @MainActor @escaping () -> Bool = false,
		icon: @autoclosure @MainActor @escaping () -> SKTexture,
		status: @autoclosure @MainActor @escaping () -> String,
		change: @MainActor @escaping () -> Void
	) -> Self {
		.init(highlighted: highlighted(), icon: icon(), status: .init(text: status()), update: { stk, slot in
			change()
			stk.top[slot].highlighted = highlighted()
			stk.top[slot].icon = icon()
			stk.top[slot].status.text = status()
		})
	}

	static func toggle2(
		initial: Bool = false,
		icon: SKTexture,
		status: @autoclosure @MainActor @escaping () -> String,
		change: @MainActor @escaping (Bool) -> Void
	) -> Self {
		var value = initial
		return .toggle(highlighted: value, icon: icon, status: status()) {
			value.toggle()
			change(value)
		}
	}

	static func toggle4(
		initial: UInt8 = 0,
		status: @autoclosure @MainActor @escaping () -> String,
		change: @MainActor @escaping (UInt8) -> Void
	) -> Self {
		var value = initial
		return .toggle(icon: .toggle4(value), status: status()) {
			value = (value + 1) % 4
			change(value)
		}
	}

	static func push(icon: SKTexture, status: String, action: Action? = nil, menu: Menu) -> Self {
		.init(icon: icon, status: .init(text: status), action: action, update: { stk, _ in stk.append(menu) })
	}

	static func push(
		icon: SKTexture,
		status: String,
		action: Action? = nil,
		menu: @escaping () -> Menu?
	) -> Self {
		.init(icon: icon, status: .init(text: status), action: action, update: { stk, _ in
			menu().map { m in stk.append(m) }
		})
	}

	static func pop(icon: SKTexture, status: String, action: Action? = nil) -> Self {
		.init(icon: icon, status: .init(text: status), action: action, update: { stk, _ in stk.removeLast() })
	}

	static func pop(
		icon: SKTexture,
		status: String,
		action: Action? = nil,
		menu: @escaping (inout Menu) -> Void
	) -> Self {
		.init(icon: icon, status: .init(text: status), action: action, update: { stk, _ in
			stk.removeLast()
			if !stk.isEmpty { menu(&stk[stk.count - 1]) }
		})
	}
}

extension Menu {

	subscript(slot: MenuAction) -> MenuButton {
		get {
			switch slot {
			case .left(let index): return leftButtons[index]
			case .right(let index): return rightButtons[index]
			}
		}
		set {
			switch slot {
			case .left(let index): leftButtons[index] = newValue
			case .right(let index): rightButtons[index] = newValue
			}
		}
	}

	mutating func apply(_ input: Input) {
		if let slot = input.menuSlot { return action = slot }

		switch input {
		case .direction(let direction?, modifiers: _):
			moveCursor(direction, count: items.count)
		case .tile(let xy) where items.indices.contains(xy.x):
			if xy.x == cursor { action = .right(0) } else { cursor = xy.x }
		case .menu: action = .left(0)
		default: break
		}
	}

	private mutating func moveCursor(_ direction: Direction, count: Int) {
		guard count > 0 else { return }
		cursor = switch direction {
		case .down: (cursor + min(4, count)) % count
		case .up: (cursor - min(4, count) + count) % count
		case .left: (cursor / 4 * 4 + (4 + cursor - 1) % 4) % count
		case .right: (cursor / 4 * 4 + (cursor + 1) % 4) % count
		}
	}

	var status: Status {
		guard items.indices.contains(cursor) else { return Status() }
		return items[cursor].status
	}

	func status(hovering slot: MenuAction?) -> Status {
		guard let slot else { return status }
		let hovered = self[slot].status
		return hovered.text.isEmpty ? status : hovered
	}

	mutating func padItems() {
		let remainder = items.count % 4
		guard remainder != 0 else { return }
		items.append(contentsOf: repeatElement(.space, count: 4 - remainder))
	}
}

extension MenuButton {

	static func confirm(
		icon: SKTexture,
		status: String,
		action: Action? = nil,
		update: @MainActor @escaping (inout [Menu]) -> Void
	) -> Self {
		.push(icon: icon, status: status, menu: Menu(
			leftButtons: [.back, .space, .space, .space],
			rightButtons: [
				MenuButton(icon: .confirm, status: .init(text: "Confirm"), action: action) { stk, _ in
					stk.removeLast()
					update(&stk)
				},
				.space,
				.space,
				.space,
			]
		))
	}

	static func confirm(
		icon: SKTexture,
		status: String,
		action: Action? = nil,
		menu: @MainActor @escaping () -> Menu
	) -> Self {
		.confirm(icon: icon, status: status, action: action, update: { stk in
			stk.append(menu())
		})
	}

	static var load: Self {
		.push(icon: .loadGame, status: "Load \(UserDefaults.standard.slot + 1)", menu: Menu(
			items: (0 ..< 4).map { slot in
				.init(icon: .number(UInt8(slot)) ?? .clear, status: "Slot \(slot + 1)")
			},
			rightButtons: [
				.confirm(icon: .loadGame, status: "Load", update: { stk in
					saveGame()
					game = UserDefaults.standard.loadGame(slot: stk.top.cursor)
					view.present(TACScene())
				}),
				.space,
				.space,
				.space,
			],
			cursor: UserDefaults.standard.slot
		))
	}
}

extension UInt8 {
	mutating func toggle4() { self = (self + 1) % 4 }
}
