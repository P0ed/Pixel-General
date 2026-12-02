import COR
import SpriteKit

extension Menu {

	static func shop(
		units: [Unit],
		auxiliary: [Unit]? = nil,
		auxiliaryOnly: Bool = false,
		offer: (Unit, Int, Bool) -> MenuItem
	) -> Self? {
		guard !units.isEmpty || auxiliary?.isEmpty == false else { return nil }

		func entries(_ units: [Unit], aux: Bool) -> [(moveType: MoveType, item: MenuItem)] {
			units.enumerated().map { index, unit in
				(unit.type.moveType, offer(unit, index, aux))
			}
		}

		let core = entries(units, aux: false)
		let aux = auxiliary.map { entries($0, aux: true) }
		if auxiliaryOnly {
			guard let aux, !aux.isEmpty else { return nil }
			return Menu(display: .items(aux.map(\.item)), leftButtons: [.back, .space, .space, .space])
		}
		let categories: [4 of (title: String, icon: SKTexture, moveType: MoveType)] = [
			("Infantry", .shopInfantry, .leg),
			("Trucks", .shopWheels, .wheel),
			("Armor", .shopTracked, .track),
			("Air", .shopAir, .air),
		]

		func menu(showAux: Bool, filter: Int?) -> Self {
			let offers = showAux ? (aux ?? []) : core
			let moveType = filter.map { categories[$0].moveType }
			let items = moveType.map { moveType in
				offers.compactMap { $0.moveType == moveType ? $0.item : nil }
			} ?? offers.map { $0.item }

			let toggle: MenuItem = if aux != nil {
				.init(highlighted: !showAux, icon: .HQ, status: .init(
					text: showAux ? "Auxiliary" : "Core"
				)) { stack, _ in
					stack.top = menu(showAux: !showAux, filter: filter)
				}
			} else {
				.space
			}

			return Menu(
				display: .items(items),
				leftButtons: [.back, toggle, .space, .space],
				rightButtons: .init { (index: Int) in
					let category = categories[index]
					return MenuItem(highlighted: filter == index, icon: category.icon, status: .init(text: category.title)) { stack, _ in
						stack.top = menu(showAux: showAux, filter: filter == index ? nil : index)
					}
				}
			)
		}

		return menu(showAux: core.isEmpty, filter: nil)
	}
}

extension Unit {

	func purchaseStatus(prestige: UInt16) -> String {
		"\(stats.cost) / \(prestige)\n" + status()
	}
}
