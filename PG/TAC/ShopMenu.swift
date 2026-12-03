import COR
import SpriteKit

extension Menu {

	static func shop(
		units: [Unit],
		auxiliary: [Unit]? = nil,
		auxiliaryOnly: Bool = false,
		prestige: UInt16,
		purchase: @escaping (Int, Bool, inout [Menu]) -> Void
	) -> Self? {
		guard !units.isEmpty || auxiliary?.isEmpty == false else { return nil }

		let categories: [3 of (title: String, icon: SKTexture, moveType: [MoveType])] = [
			("Trucks", .shopWheels, [.leg, .wheel]),
			("Armor", .shopTracked, [.track]),
			("Air", .shopAir, [.air]),
		]

		func menu(showAux: Bool, filter: Int?) -> Self {
			let offers = showAux ? (auxiliary ?? []) : units
			let indices = offers.indices.filter { index in
				filter.map { categories[$0].moveType.contains(offers[index].type.moveType) } ?? true
			}
			let items = indices.map { index in
				let unit = offers[index]
				return MenuItem(icon: unit.image, status: unit.purchaseStatus(prestige: prestige))
			}
			let buy = MenuButton(icon: .plus, status: .init(text: "Purchase")) { stack, _ in
				let cursor = stack.top.cursor
				guard indices.indices.contains(cursor) else { return }
				purchase(indices[cursor], showAux, &stack)
			}
			if auxiliaryOnly { return Menu(items: items, rightButtons: [buy, .space, .space, .space]) }

			let toggle: MenuButton = if auxiliary != nil {
				.init(highlighted: !showAux, icon: .HQ, status: .init(
					text: showAux ? "Auxiliary" : "Core"
				)) { stack, _ in
					stack.top = menu(showAux: !showAux, filter: filter)
				}
			} else {
				.space
			}

			func categoryButton(_ index: Int) -> MenuButton {
				let category = categories[index]
				return MenuButton(highlighted: filter == index, icon: category.icon, status: .init(text: category.title)) { stack, _ in
					stack.top = menu(showAux: showAux, filter: filter == index ? nil : index)
				}
			}
			return Menu(
				items: items,
				leftButtons: [.back, .space, .space, toggle],
				rightButtons: [buy, categoryButton(0), categoryButton(1), categoryButton(2)]
			)
		}

		if auxiliaryOnly, auxiliary?.isEmpty != false { return nil }
		return menu(showAux: auxiliaryOnly || units.isEmpty, filter: nil)
	}
}

extension Unit {

	func purchaseStatus(prestige: UInt16) -> String {
		"\(stats.cost) / \(prestige)\n" + status()
	}
}
