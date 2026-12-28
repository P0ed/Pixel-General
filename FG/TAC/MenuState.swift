import FCOR
import SpriteKit
import Foundation

@MainActor
struct Menu {
	let items: [16 of MenuItem]
	let itemCount: Int
	let text: String
	let leftButtons: [4 of MenuButton]
	let rightButtons: [4 of MenuButton]
	var cursor = 0
	var titleScreen = false

	init(
		count: Int = 0,
		item: (Int) -> MenuItem = { _ in .space },
		text: String = "",
		leftButtons: [4 of MenuButton] = [.back, .space, .space, .space],
		rightButtons: [4 of MenuButton] = [.space, .space, .space, .space]
	) {
		precondition((0...16).contains(count))
		items = .init { $0 < count ? item($0) : .space }
		itemCount = (count + 3) / 4 * 4
		self.text = text
		self.leftButtons = leftButtons
		self.rightButtons = rightButtons
	}
}

@MainActor
struct MenuItem {
	var icon: SKTexture = .clear
	var label = ""
	var status: Status = .init()
}

@MainActor
struct MenuButton {
	var highlighted: Bool = false
	var icon: SKTexture = .clear
	var status: Status = .init()
	var command: MenuCommand = .none
}

extension MenuItem {
	static var space: Self { .init() }

	init(icon: SKTexture = .clear, label: String = "", status: String) {
		self.label = label
		self.icon = icon
		self.status = .init(text: status)
	}
}

extension MenuButton {
	init(_ icon: SKTexture, _ status: String, _ command: MenuCommand = .none, highlighted: Bool = false) {
		self.init(highlighted: highlighted, icon: icon, status: .init(text: status), command: command)
	}

	static var space: Self { .init() }
	static var back: Self { .init(.arrowLeft, "Back", .back) }
	static var help: Self { .init(.help, "Help", .open(.help)) }
	static var prefs: Self { .init(.settings, "Settings", .open(.settings)) }
	static var load: Self { .init(.loadGame, "Load \(defaultsStore.slot + 1)", .open(.load)) }
}

extension Menu {
	subscript(slot: MenuAction) -> MenuButton {
		switch slot {
		case .left(let index): leftButtons[index]
		case .right(let index): rightButtons[index]
		}
	}

	var status: Status {
		guard (0..<itemCount).contains(cursor) else { return Status() }
		return items[cursor].status
	}

	func status(hovering slot: MenuAction?) -> Status {
		guard let slot else { return status }
		let hovered = self[slot].status
		return hovered.text.isEmpty ? status : hovered
	}
}
