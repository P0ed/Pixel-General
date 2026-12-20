import COR

enum Direction { case right, up, left, down }
enum Target { case prev, next }
enum InputAction { case a, b, c, d }

extension InputAction {

	static let all: [InputAction] = [.a, .b, .c, .d]

	/// Position on a menu side panel, `A` topmost.
	var index: Int {
		switch self {
		case .a: 0
		case .b: 1
		case .c: 2
		case .d: 3
		}
	}
}

struct InputModifiers: OptionSet, Equatable, Sendable {
	let rawValue: UInt8

	init(rawValue: UInt8) {
		self.rawValue = rawValue
	}

	static let left = InputModifiers(rawValue: 1 << 0)
	static let right = InputModifiers(rawValue: 1 << 1)
}

enum Input: Equatable {
	case direction(Direction?, modifiers: InputModifiers)
	case action(InputAction?, modifiers: InputModifiers)
	case target(Target?)
	case menu
	case tile(XY)
	case scale(Int)
	case pan(XY)
}

extension Input {

	static func direction(_ direction: Direction?) -> Input {
		.direction(direction, modifiers: [])
	}

	static func action(_ action: InputAction?) -> Input {
		.action(action, modifiers: [])
	}
}

extension XY {

	func panned(by offset: XY, size: Int) -> XY {
		let limit = size - 1
		return XY(
			min(limit, max(0, x + offset.x)),
			min(limit, max(0, y + offset.y))
		)
	}

	func neighbor(_ direction: Direction) -> XY {
		switch direction {
		case .right: XY(x + 1, y)
		case .up: XY(x, y + 1)
		case .left: XY(x - 1, y)
		case .down: XY(x, y - 1)
		}
	}

	func diagonal(_ direction: Direction) -> XY {
		switch direction {
		case .right: XY(x + 1, y + 1)
		case .up: XY(x - 1, y + 1)
		case .left: XY(x - 1, y - 1)
		case .down: XY(x + 1, y - 1)
		}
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
