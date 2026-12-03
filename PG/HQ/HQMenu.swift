import SpriteKit
import COR

@MainActor
extension HQState {

	func menu(cursor: Int = 0) -> Menu {
		Menu(
			items: units.indices.map { slot in
				let unit = units[slot]
				let text = unit.alive ? unit.status() : "Purchase unit"
				let status = Status(text: "Prestige: \(player.prestige)\n" + text)
				return MenuItem(icon: unit.alive ? unit.image : .plus, status: status)
			},
			leftButtons: [
				.back,
				.push(icon: .arrowRight, status: "New scenario", menu: { game.hq.scenarioMenu() }),
				.help,
				.prefs,
			],
			rightButtons: [
				MenuButton(icon: .plus) { stack, _ in
					let slot = stack.top.cursor
					let unit = game.hq.units[slot]
					if unit.alive {
						game.hq.unitMenu(slot, &stack)
					} else if let shop = game.hq.shopMenu(slot) {
						stack.append(shop)
					}
				},
				.space,
				.confirm(icon: .plus, status: "New game", menu: { game.hq.newGameMenu() }),
				.load,
			],
			cursor: cursor
		)
	}

	private func newGameMenu() -> Menu {
		let countries = Country.playable
		return Menu(
			items: countries.map { country in .init(icon: country.flag, status: "\(country)") },
			rightButtons: [
				MenuButton(icon: .arrowRight, status: .init(text: "Select")) { stack, _ in
					let index = stack.top.cursor
					guard countries.indices.contains(index) else { return }
					game.hq = .new(country: countries[index])
					game.tac = .empty
					saveGame()
					stack = []
					view.present(TACScene())
				},
				.space,
				.space,
				.space,
			]
		)
	}

	private func unitMenu(_ slot: Int, _ stack: inout [Menu]) {
		let unit = units[slot]
		let upgrades = Shop(country: country).upgrades(for: unit)
		stack.append(Menu(
			items: game.hq.units.indices.map { dest in
				let other = game.hq.units[dest]
				return MenuItem(
					icon: other.alive ? other.image : .plus,
					status: "Slot \(dest + 1) " + (other.alive ? other.typeDescription : "Empty")
				)
			},
			leftButtons: [.back, .space, .space, .space],
			rightButtons: [
				MenuButton(icon: .arrowRight, status: .init(text: "Move")) { stack, _ in
					let dest = stack.top.cursor
					order(.swap(slot, dest), cursor: dest, stack: &stack)
				},
				upgrades.isEmpty ? .space : .push(icon: .arrowUp, status: "Upgrade \(unit.typeDescription)") {
					Menu(
						items: upgrades.map { option in
							let result = unit.upgraded(to: option.model)
							let cost = unit.upgradeCost(to: option.model)
							return MenuItem(
								icon: result.image,
								status: "\(cost) / \(game.hq.player.prestige)\n" + result.status()
							)
						},
						rightButtons: [
							MenuButton(icon: .arrowUp, status: .init(text: "Upgrade")) { stack, _ in
								let index = stack.top.cursor
								guard upgrades.indices.contains(index) else { return }
								order(.upgrade(slot, upgrades[index].model), cursor: slot, stack: &stack)
							},
							.space,
							.space,
							.space,
						]
					)
				},
				.space,
				MenuButton(icon: .prestige1, status: .init(text: "Sell \(unit.typeDescription) for \(unit.stats.cost / 2)")) { stack, _ in
					order(.sell(slot), cursor: slot, stack: &stack)
				},
			],
			cursor: slot
		))
	}

	private func shopMenu(_ slot: Int) -> Menu? {
		.shop(units: shop, prestige: player.prestige) { index, _, stack in
			order(.purchase(index, slot), cursor: slot, stack: &stack)
		}
	}
}

@MainActor
private func order(_ action: HQAction, cursor: Int, stack: inout [Menu]) {
	game.hq.reduce(action)
	saveGame()
	stack = [game.hq.menu(cursor: cursor)]
}
