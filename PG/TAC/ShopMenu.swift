import COR
import SpriteKit

@MainActor
extension MenuController.Entry {
	func shopMenu(_ target: ShopTarget) -> Menu {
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
		let offers = offers(units, for: target)
		let items = offers.indices.map { index in
			let unit = units[index]
			return MenuItem(icon: unit.image, status: "\(unit.stats.cost) / \(prestige)\n" + unit.status())
		}
		let buy = MenuButton(.plus, "Purchase", offers.purchase)
		if port { return Menu(items: items, rightButtons: [buy, .space, .space, .space]) }
		return Menu(
			items: items,
			leftButtons: [.back, .space, .space, toggle],
			rightButtons: [
				buy,
				.init(.shopWheels, "Trucks", .filter(.trucks), highlighted: filter == .trucks),
				.init(.shopTracked, "Armor", .filter(.armor), highlighted: filter == .armor),
				.init(.shopAir, "Air", .filter(.air), highlighted: filter == .air),
			]
		)
	}
}
