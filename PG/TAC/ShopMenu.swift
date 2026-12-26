import COR
import SpriteKit

@MainActor
extension MenuController.Entry {
	func shopMenu(_ target: ShopTarget) -> Menu {
		let units: [Unit]
		let prestige: UInt16
		var toggle = MenuButton.space
		let filters = target.filters
		switch target {
		case .roster:
			units = game.hq.shop
			prestige = game.hq.player.prestige
		case .settlement(let xy):
			units = game.tac.shopUnits(at: xy, aux: auxiliary)
			prestige = game.tac.player.prestige
			if !filters.contains(.naval) {
				toggle = .init(.HQ, auxiliary ? "Auxiliary" : "Core", .auxiliary, highlighted: !auxiliary)
			}
		}
		let offers = offers(units, for: target)

		func button(_ category: ShopFilter, _ icon: SKTexture, _ title: String) -> MenuButton {
			guard filters.contains(category) else { return .space }
			return .init(icon, title, .filter(category), highlighted: filter == category)
		}

		return Menu(
			count: offers.units.count,
			item: { index in
				let unit = offers.units[index]
				return .init(icon: unit.image, status: "\(unit.stats.cost) / \(prestige)\n" + unit.status())
			},
			leftButtons: [.back, .space, .space, toggle],
			rightButtons: [
				.init(.plus, "Purchase", offers.purchase),
				button(.trucks, .shopWheels, "Trucks"),
				button(.armor, .shopTracked, "Armor"),
				filter == .naval ? button(.naval, .shopNaval, "Naval") : button(.air, .shopAir, "Air"),
			]
		)
	}
}
