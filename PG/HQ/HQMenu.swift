import SpriteKit
import COR

@MainActor
final class HQMenu {
	private(set) var hq = clone(core.hq)

	func menu(cursor: Int = 0) -> Menu {
		Menu(
			display: .items(hq.units.indices.map { slot in
				let unit = hq.units[slot]
				let text = unit.alive ? unit.status() : "Purchase unit"
				let status = Status(text: "Prestige: \(hq.player.prestige)\n" + text)
				return MenuItem(icon: unit.alive ? unit.image : .plus, status: status) { [weak self] stack, _ in
					guard let self else { return }
					if unit.alive {
						stack.append(unitMenu(slot))
					} else if let shop = shopMenu(slot) {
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
				.push(icon: .arrowRight, status: "New scenario", menu: scenarioMenu),
				.space,
				.confirm(icon: .plus, status: "New game", menu: newGameMenu),
				.load { core.save() },
			],
			cursor: cursor
		)
	}

	private func newGameMenu() -> Menu {
		Menu(
			display: .items(Country.playable.map { country in
				.close(icon: country.flag, status: "\(country)") {
					core = .new(country: country)
					core.save()
					view.present(TACScene())
				}
			}),
			leftButtons: [.back, .space, .space, .space]
		)
	}

	private func unitMenu(_ slot: Int) -> Menu {
		let unit = hq.units[slot]
		let upgrades = Shop(country: hq.country, tier: hq.player.tier).upgrades(for: unit)
		return Menu(
			leftButtons: [.back, .space, .space, .space],
			rightButtons: [
				.push(icon: .arrowRight, status: "Move \(unit.typeDescription)") {
					self.moveMenu(slot)
				},
				upgrades.isEmpty ? .space : .push(icon: .arrowUp, status: "Upgrade \(unit.typeDescription)") {
					let offers = upgrades.map { option in
						let result = unit.upgraded(to: option.model)
						let cost = unit.upgradeCost(to: option.model)
						return self.order(
							.upgrade(slot, option.model), icon: result.image,
							status: "\(cost) / \(self.hq.player.prestige)\n" + result.status(),
							cursor: slot
						)
					}
					return Menu(display: .items(offers), leftButtons: [.back, .space, .space, .space])
				},
				.space,
				order(
					.sell(slot), icon: .prestige1, status: "Sell \(unit.typeDescription) for \(unit.stats.cost / 2)",
					cursor: slot
				),
			]
		)
	}

	private func moveMenu(_ slot: Int) -> Menu {
		let destinations = hq.units.indices.map { dest in
			let other = hq.units[dest]
			return order(
				.swap(slot, dest), icon: other.alive ? other.image : .plus,
				status: "Slot \(dest + 1) " + (other.alive ? other.typeDescription : "Empty"),
				cursor: dest
			)
		}
		return Menu(display: .items(destinations), leftButtons: [.back, .space, .space, .space], cursor: slot)
	}

	private func shopMenu(_ slot: Int) -> Menu? {
		.shop(units: hq.shop) { unit, index, _ in
			order(
				.purchase(index, slot), icon: unit.image, status: unit.purchaseStatus(prestige: hq.player.prestige),
				cursor: slot
			)
		}
	}

	private func order(_ action: HQAction, icon: SKTexture, status: String, cursor: Int) -> MenuItem {
		MenuItem(icon: icon, status: Status(text: status)) { [weak self] stack, _ in
			guard let self, !hq.reduce(action).isEmpty else { return }
			core.store(hq)
			core.save()
			stack = [menu(cursor: cursor)]
		}
	}
}
