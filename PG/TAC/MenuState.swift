import COR
import SpriteKit
import Foundation

@MainActor
struct Menu {
	var items: [MenuItem] = []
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
			case .item(let index): items[index]
			case .left(let index): leftButtons[index]
			case .right(let index): rightButtons[index]
			}
		}
		set {
			switch slot {
			case .item(let index): items[index] = newValue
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
		switch input {
		case .direction(let direction?, modifiers: _): moveCursor(direction)
		case .tile(let xy) where items.indices.contains(xy.x):
			if xy.x == cursor { action = .item(cursor) } else { cursor = xy.x }
		case .action(.a, modifiers: _) where items.indices.contains(cursor): action = .item(cursor)
		case .menu, .action(.b, modifiers: _): action = .back
		default: break
		}
	}

	mutating func moveCursor(_ direction: Direction) {
		guard !items.isEmpty else { return }
		cursor = switch direction {
		case .down: (cursor + min(4, items.count)) % items.count
		case .up: (cursor - min(4, items.count) + items.count) % items.count
		case .left: (cursor / 4 * 4 + (4 + cursor - 1) % 4) % items.count
		case .right: (cursor / 4 * 4 + (cursor + 1) % 4) % items.count
		}
	}

	var status: Status {
		items.indices.contains(cursor) ? items[cursor].status : Status()
	}

	func status(hovering slot: MenuSlot?) -> Status {
		guard let slot else { return status }
		let hovered = self[slot].status
		return hovered.text.isEmpty ? status : hovered
	}

	mutating func padItems() {
		let cnt = items.count
		if cnt % 4 != 0 {
			items.append(contentsOf: [MenuItem](
				repeatElement(.space, count: 4 - cnt % 4)
			))
		}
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
			items: [],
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
			effect()
			if !stk.isEmpty { stk.removeLast() }
		})
	}

	static func load(save: @escaping () -> Void) -> MenuItem {
		.push(icon: .arrowUp, status: "Load \(UserDefaults.standard.slot + 1)", menu: Menu(
			items: (0...3).map { slot in
				.confirm(icon: .number(UInt8(slot)) ?? .clear, status: "Slot \(slot + 1)", effect: {
					save()
					core = .load(slot: slot)
					view.present(TACScene())
				})
			},
			leftButtons: [.back, .space, .space, .space]
		))
	}
}

extension UInt8 {
	mutating func toggle4() { self = (self + 1) % 4 }
}
