import COR
import SpriteKit

@MainActor
extension MenuController.Entry {
	func shopMenu(_ target: ShopTarget) -> Menu {
		let categories: [3 of (title: String, icon: SKTexture, moveType: [MoveType])] = [
			("Trucks", .shopWheels, [.leg, .wheel]),
			("Armor", .shopTracked, [.track]),
			("Air", .shopAir, [.air]),
		]
		let units: [Unit]
		let prestige: UInt16
		var toggle = MenuButton.space
		var port = false
		switch target {
		case .roster:
			units = game.hq.shop
			prestige = game.hq.player.prestige
		case .settlement(let xy):
			units = game.tac.shopUnits(at: xy, aux: auxiliary)
			prestige = game.tac.player.prestige
			port = game.tac.map[xy] == .port
			toggle = .init(.HQ, auxiliary ? "Auxiliary" : "Core", .auxiliary, highlighted: !auxiliary)
		}
		let offers = units.filter { unit in
			filter.map { categories[$0].moveType.contains(unit.type.moveType) } ?? true
		}
		let items = offers.map { unit in
			MenuItem(icon: unit.image, status: "\(unit.stats.cost) / \(prestige)\n" + unit.status())
		}
		var command = MenuCommand.none
		if offers.indices.contains(cursor) {
			let model = offers[cursor].model
			command = switch target {
			case .roster(let slot): .headquarters(.purchase(model, slot: slot))
			case .settlement(let xy): .tactical(.purchase(model, at: xy, aux: auxiliary))
			}
		}
		let buy = MenuButton(.plus, "Purchase", command)
		if port { return Menu(items: items, rightButtons: [buy, .space, .space, .space]) }
		func category(_ index: Int) -> MenuButton {
			let item = categories[index]
			return .init(item.icon, item.title, .filter(index), highlighted: filter == index)
		}
		return Menu(
			items: items,
			leftButtons: [.back, .space, .space, toggle],
			rightButtons: [buy, category(0), category(1), category(2)]
		)
	}
}
