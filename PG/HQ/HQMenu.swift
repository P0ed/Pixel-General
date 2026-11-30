import SpriteKit
import COR

@MainActor
extension HQState {

	func menu(cursor: Int = 0) -> Menu {
		Menu(
			display: .items(units.indices.map { slot in
				let unit = units[slot]
				let text = unit.alive ? unit.status() : "Purchase unit"
				let status = Status(text: "Prestige: \(player.prestige)\n" + text)
				return MenuItem(icon: unit.alive ? unit.image : .plus, status: status) { stack, _ in
					if unit.alive {
						game.hq.unitMenu(slot, &stack)
					} else if let shop = game.hq.shopMenu(slot) {
						stack.append(shop)
					}
				}
			}),
			leftButtons: [
				.back,
				.space,
				.help,
				.prefs,
			],
			rightButtons: [
				.push(icon: .arrowRight, status: "New scenario", menu: { game.hq.scenarioMenu() }),
				.space,
				.confirm(icon: .plus, status: "New game", menu: { game.hq.newGameMenu() }),
				.load,
			],
			cursor: cursor
		)
	}

	private func newGameMenu() -> Menu {
		Menu(
			display: .items(Country.playable.map { country in
				.close(icon: country.flag, status: "\(country)") {
					game.hq = .new(country: country)
					game.tac = .empty
					saveGame()
					view.present(TACScene())
				}
			}),
			leftButtons: [.back, .space, .space, .space]
		)
	}

	private func unitMenu(_ slot: Int, _ stack: inout [Menu]) {
		let unit = units[slot]
		let upgrades = Shop(country: country, tier: player.tier).upgrades(for: unit)
		stack.append(Menu(
			display: .items(game.hq.units.indices.map { dest in
				let other = game.hq.units[dest]
				return order(
					.swap(slot, dest), icon: other.alive ? other.image : .plus,
					status: "Slot \(dest + 1) " + (other.alive ? other.typeDescription : "Empty"),
					cursor: dest
				)
			}),
			leftButtons: [.back, .space, .space, .space],
			rightButtons: [
				upgrades.isEmpty ? .space : .push(icon: .arrowUp, status: "Upgrade \(unit.typeDescription)") {
					let offers = upgrades.map { option in
						let result = unit.upgraded(to: option.model)
						let cost = unit.upgradeCost(to: option.model)
						return order(
							.upgrade(slot, option.model), icon: result.image,
							status: "\(cost) / \(game.hq.player.prestige)\n" + result.status(),
							cursor: slot
						)
					}
					return Menu(display: .items(offers), leftButtons: [.back, .space, .space, .space])
				},
				.space,
				.space,
				order(
					.sell(slot),
					icon: .prestige1,
					status: "Sell \(unit.typeDescription) for \(unit.stats.cost / 2)",
					cursor: slot
				),
			],
			cursor: slot
		))
	}

	private func shopMenu(_ slot: Int) -> Menu? {
		.shop(units: shop) { unit, index, _ in
			order(
				.purchase(index, slot), icon: unit.image, status: unit.purchaseStatus(prestige: player.prestige),
				cursor: slot
			)
		}
	}
}

@MainActor
private func order(_ action: HQAction, icon: SKTexture, status: String, cursor: Int) -> MenuItem {
	MenuItem(icon: icon, status: Status(text: status)) { stack, _ in
		game.hq.reduce(action)
		saveGame()
		stack = [game.hq.menu(cursor: cursor)]
	}
}
