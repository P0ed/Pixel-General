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
	var command: MenuCommand = .none
}

extension MenuItem {
	static var space: Self { .init() }

	init(icon: SKTexture = .clear, status: String) {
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
	static var load: Self { .init(.loadGame, "Load \(UserDefaults.standard.slot + 1)", .open(.load)) }
}

extension Menu {
	subscript(slot: MenuAction) -> MenuButton {
		switch slot {
		case .left(let index): leftButtons[index]
		case .right(let index): rightButtons[index]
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
