import SpriteKit
import COR

extension MenuController {
	var menu: Menu? {
		guard let entry = current else { return nil }
		let cursor = entry.cursor
		let projection: Menu? = switch entry.screen {
		case .hq: game.menu
		case .results(let abandoned): game.resultsMenu(abandoned: abandoned)
		case .battle: Menu(
			leftButtons: [.back, .space, .help, .prefs],
			rightButtons: [
				.init(.endTurn, "End turn", .tactical(.end)),
				.init(.prestige1, "Prestige: \(game.tac.player.prestige)"),
				.load,
				.init(.HQ, "Abandon", .open(.confirmation(.tactical(.abandon)))),
			]
		)
		case .roster: game.hq.rosterMenu(cursor)
		case .swap(let slot): game.hq.swapMenu(slot, cursor)
		case .upgrade(let slot): game.hq.upgradeMenu(slot, cursor)
		case .shop(let target): entry.shopMenu(target)
		case .settings: .preferences
		case .help: Help.menu(entry.page)
		case .newGame: .countries(Country.playable, cursor: cursor, seat: nil)
		case .maps: .maps(entry)
		case .scenario(let map): draft?.scenarioMenu(entry.page, authored: map != nil)
		case .country(let seat): .countries(countryChoices, cursor: cursor, seat: seat)
		case .spawn(let seat): draft?.spawnMenu(seat, cursor)
		case .confirmation(let command): Menu(rightButtons: [
			.init(.confirm, "Confirm", command), .space, .space, .space,
		])
		case .load: Menu(
			count: 4,
			item: { .init(icon: .number(UInt8($0)) ?? .clear, status: "Slot \($0 + 1)") },
			rightButtons: [.init(.loadGame, "Load", .open(.confirmation(.load(cursor)))), .space, .space, .space]
		)
		}
		guard var menu = projection else { return nil }
		menu.cursor = cursor
		return menu
	}
}
