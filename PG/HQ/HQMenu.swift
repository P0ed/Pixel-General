import SpriteKit
import COR

@MainActor
extension Game {

	var menu: Menu {
		Menu(
			text: """
			                       Pixel General

			← Units                                                Map →





			← Start scenario                                  New Game →





			← Help                                                Load →





			← Settings                                       Exit Game →
			""",
			leftButtons: [
				.init(.unitRoster, "Units", .open(.roster)),
				.init(.battleFlag, "New scenario", .open(.scenario)),
				.help,
				.prefs,
			],
			rightButtons: [
				.init(.foldedMap, "Map", .close),
				.init(.plus, "New game", .open(.confirmation(.open(.newGame)))),
				.load,
				.init(.exitGame, "Exit game", .open(.confirmation(.exit))),
			]
		)
	}
}

@MainActor
extension HQState {
	func rosterMenu(_ slot: Int) -> Menu {
		let unit = units[slot]
		let move: MenuScreen = unit.alive ? .swap(slot) : .shop(.roster(slot))
		let canUpgrade = unit.alive && !Shop(country: country).upgrades(for: unit).isEmpty
		return Menu(
			count: units.count,
			item: { index in
				let u = units[index]
				let text = u.alive ? u.status() : "Purchase unit"
				return MenuItem(icon: u.alive ? u.image : .plus, status: "Prestige: \(player.prestige)\n" + text)
			},
			rightButtons: [
				.init(.swapUnits, "Move", .open(move)),
				.space,
				.init(.upgrade, "Upgrade", canUpgrade ? .open(.upgrade(slot)) : .none),
				.init(.prestige1, "Sell", unit.alive ? .headquarters(.sell(slot)) : .none),
			]
		)
	}

	func swapMenu(_ slot: Int, _ cursor: Int) -> Menu {
		Menu(
			count: units.count,
			item: { dest in
				let other = units[dest]
				return MenuItem(
					icon: other.alive ? other.image : .plus,
					status: "Slot \(dest + 1) " + (other.alive ? other.typeDescription : "Empty")
				)
			},
			rightButtons: [.init(.swapUnits, "Move", .headquarters(.swap(slot, cursor))), .space, .space, .space]
		)
	}

	func upgradeMenu(_ slot: Int, _ cursor: Int) -> Menu {
		let unit = units[slot]
		let upgrades = Shop(country: country).upgrades(for: unit)
		let command: MenuCommand = upgrades.indices.contains(cursor)
			? .headquarters(.upgrade(slot, upgrades[cursor].model)) : .none
		return Menu(
			count: upgrades.count,
			item: { index in
				let option = upgrades[index]
				let result = unit.upgraded(to: option.model)
				let cost = unit.upgradeCost(to: option.model)
				return MenuItem(icon: result.image, status: "\(cost) / \(player.prestige)\n" + result.status())
			},
			rightButtons: [.init(.upgrade, "Upgrade", command), .space, .space, .space]
		)
	}
}
