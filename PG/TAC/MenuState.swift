import COR
import SpriteKit
import Foundation

@MainActor
struct Menu {
	var display: MenuDisplay = .items([])
	var leftButtons: [4 of MenuItem] = .init(repeating: .space)
	var rightButtons: [4 of MenuItem] = .init(repeating: .space)
	var cursor: Int = 0
	var action: MenuSlot?
	var selectedSideButton: MenuSlot?
}

enum MenuSlot: Equatable { case item(Int), left(Int), right(Int) }

enum MenuDisplay {
	case items([MenuItem])
	case text(String)

	var items: [MenuItem] {
		if case let .items(items) = self { items } else { [] }
	}
}

extension MenuSlot {

	static let back = MenuSlot.left(0)

	var index: Int {
		switch self {
		case .item(let index), .left(let index), .right(let index): index
		}
	}

	var modifier: InputModifiers? {
		switch self {
		case .left: .left
		case .right: .right
		case .item: nil
		}
	}
}

@MainActor
struct MenuItem {
	var icon: SKTexture
	var status: Status
	var action: Action?
	var update: (inout [Menu], MenuSlot) -> Void
}

extension MenuItem {

	static var space: Self {
		.init(icon: .clear, status: .init(), update: ø)
	}

	static var back: Self {
		.pop(icon: .arrowLeft, status: "Back")
	}

	static func close(icon: SKTexture, status: String, action: Action? = nil, update: @MainActor @escaping () -> Void = ø) -> Self {
		.close(icon: icon, status: .init(text: status), action: action, update: update)
	}

	static func close(icon: SKTexture, status: Status, action: Action? = nil, update: @MainActor @escaping () -> Void = ø) -> Self {
		MenuItem(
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
		icon: @autoclosure @MainActor @escaping () -> SKTexture,
		status: @autoclosure @MainActor @escaping () -> String,
		change: @MainActor @escaping () -> Void
	) -> Self {
		.init(icon: icon(), status: .init(text: status()), update: { stk, slot in
			change()
			stk[stk.count - 1][slot].icon = icon()
			stk[stk.count - 1][slot].status.text = status()
		})
	}

	static func toggle2(
		initial: Bool = false,
		status: @autoclosure @MainActor @escaping () -> String,
		change: @MainActor @escaping (Bool) -> Void
	) -> Self {
		var value = initial
		return .init(icon: value ? .plus : .minus, status: .init(text: status()), update: { stk, slot in
			value.toggle()
			change(value)
			stk[stk.count - 1][slot].icon = value ? .plus : .minus
			stk[stk.count - 1][slot].status.text = status()
		})
	}

	static func toggle4(
		initial: UInt8 = 0,
		status: @autoclosure @MainActor @escaping () -> String,
		change: @MainActor @escaping (UInt8) -> Void
	) -> Self {
		var value = initial
		return .init(icon: .toggle4(value), status: .init(text: status()), update: { stk, slot in
			value = (value + 1) % 4
			change(value)
			stk[stk.count - 1][slot].icon = .toggle4(value)
			stk[stk.count - 1][slot].status.text = status()
		})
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

	subscript(slot: MenuSlot) -> MenuItem {
		get {
			switch slot {
			case .item(let index):
				guard case .items(let items) = display else { preconditionFailure("Menu has no item grid") }
				return items[index]
			case .left(let index): return leftButtons[index]
			case .right(let index): return rightButtons[index]
			}
		}
		set {
			switch slot {
			case .item(let index):
				guard case .items(var items) = display else { preconditionFailure("Menu has no item grid") }
				items[index] = newValue
				display = .items(items)
			case .left(let index): leftButtons[index] = newValue
			case .right(let index): rightButtons[index] = newValue
			}
		}
	}

	mutating func apply(_ input: Input) {
		if let slot = input.menuSlot {
			action = slot
			return
		}
		switch (display, input) {
		case (.items(let items), .direction(let direction?, modifiers: _)):
			moveCursor(direction, count: items.count)
		case (.items(let items), .tile(let xy)) where items.indices.contains(xy.x):
			if xy.x == cursor { action = .item(cursor) } else { cursor = xy.x }
		case (.items(let items), .action(.a, modifiers: _)) where items.indices.contains(cursor):
			action = .item(cursor)
		case (_, .menu), (_, .action(.b, modifiers: _)): action = .back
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
		guard case .items(let items) = display, items.indices.contains(cursor) else { return Status() }
		return items[cursor].status
	}

	func status(hovering slot: MenuSlot?) -> Status {
		guard let slot else { return status }
		let hovered = self[slot].status
		return hovered.text.isEmpty ? status : hovered
	}

	mutating func padItems() {
		guard case .items(var items) = display else { return }
		let remainder = items.count % 4
		guard remainder != 0 else { return }
		items.append(contentsOf: repeatElement(.space, count: 4 - remainder))
		display = .items(items)
	}
}

extension MenuItem {

	static func confirm(
		icon: SKTexture,
		status: String,
		action: Action? = nil,
		update: @MainActor @escaping (inout [Menu], MenuSlot) -> Void
	) -> MenuItem {
		.push(icon: icon, status: status, menu: Menu(
			leftButtons: [.back, .space, .space, .space],
			rightButtons: [
				MenuItem(icon: .plus, status: .init(text: "Confirm"), action: action) { stk, slot in
					update(&stk, slot)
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
	) -> MenuItem {
		.confirm(icon: icon, status: status, action: action, update: { stk, slot in
			if !stk.isEmpty { stk[stk.count - 1] = menu() }
		})
	}

	static func confirm(
		icon: SKTexture,
		status: String,
		action: Action? = nil,
		effect: @MainActor @escaping () -> Void
	) -> MenuItem {
		.confirm(icon: icon, status: status, action: action, update: { stk, slot in
			if !stk.isEmpty { stk.removeLast() }
			effect()
		})
	}

	static var load: MenuItem {
		.push(icon: .arrowUp, status: "Load \(UserDefaults.standard.slot + 1)", menu: Menu(
			display: .items((0...3).map { slot in
				.confirm(icon: .number(UInt8(slot)) ?? .clear, status: "Slot \(slot + 1)", effect: {
					saveGame()
					game = UserDefaults.standard.loadGame(slot: slot)
					view.present(TACScene())
				})
			}),
			leftButtons: [.back, .space, .space, .space]
		))
	}
}

extension UInt8 {
	mutating func toggle4() { self = (self + 1) % 4 }
}
