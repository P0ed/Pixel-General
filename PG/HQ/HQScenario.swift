import SpriteKit
import COR

@MainActor private let corners = Array(Scenario.spawnOptions)
private let cornerNames = ["Northwest", "Northeast", "Southwest", "Southeast"]

extension Menu {
	static func countries(_ choices: [Country], cursor: Int, seat: Int?) -> Menu {
		var command = MenuCommand.none
		if choices.indices.contains(cursor) {
			let country = choices[cursor]
			command = seat.map { .country($0, country) } ?? .newGame(country)
		}
		return Menu(
			items: choices.map { country in
				country == .none ? .init(icon: .neutral, status: "Open") : .init(icon: country.flag, status: "\(country)")
			},
			rightButtons: [.init(.confirm, "Select", command), .space, .space, .space]
		)
	}
}

@MainActor
extension Scenario {
	func countryMenu(_ seat: Int, _ cursor: Int) -> Menu {
		let choices = Country.playable.filter { country in
			!players.contains { $0.alive && $0.country == country }
		} + [.none]
		return .countries(choices, cursor: cursor, seat: seat)
	}

	func spawnMenu(_ seat: Int, _ cursor: Int) -> Menu {
		let available = availableSpawns(for: seat)
		let choices = corners.indices.filter { available.contains(corners[$0]) }
		let items = choices.map { MenuItem(icon: .number(UInt8($0)) ?? .clear, status: cornerNames[$0]) }
		let command: MenuCommand = cursor > choices.count ? .none
			: .spawn(seat, cursor == choices.count ? nil : corners[choices[cursor]])
		return Menu(
			items: items + [.init(icon: .rnd, status: "Random")],
			rightButtons: [.init(.confirm, "Select", command), .space, .space, .space]
		)
	}

	var scenarioMenu: Menu {
		func spawnStatus(_ seat: Int) -> String {
			guard players[seat].alive else { return "Spawn: Open seat" }
			let corner = spawns[seat].flatMap { corners.firstIndex(of: $0) }
			return "Spawn: " + (corner.map { cornerNames[$0] } ?? "Random")
		}

		func spawnIcon(_ seat: Int) -> SKTexture {
			guard players[seat].alive else { return .clear }
			let corner = spawns[seat].flatMap { corners.firstIndex(of: $0) }
			return corner.flatMap { .number(UInt8($0)) } ?? .rnd
		}

		func item(_ field: ScenarioField, seat: Int) -> MenuItem {
			let player = players[seat]
			switch field {
			case .country: return .init(icon: player.alive ? player.country.flag : .neutral, status: "Player \(seat + 1)")
			case .type: return .init(icon: player.type == .human ? .human : .AI, status: "Player \(seat + 1)")
			case .prestige: return .init(icon: .toggle4(prestigeLevel(seat)), status: "Prestige")
			case .income: return .init(icon: .toggle4(incomeLevel(seat)), status: "Income")
			case .experience: return .init(icon: .toggle4(player.baseLevel), status: "Experience")
			case .spawn: return .init(icon: spawnIcon(seat), status: spawnStatus(seat))
			}
		}

		return Menu(
			items: ScenarioField.allCases.flatMap { field in players.indices.map { item(field, seat: $0) } },
			leftButtons: [
				.back,
				.init(.arrowRight, "Start", .startScenario),
				.init(.island, mapType == .island ? "Island" : "Land", .mapType, highlighted: mapType == .island),
				.init(.symmetry, "Symmetry: \(symmetry ? "On" : "Off")", .symmetry, highlighted: symmetry),
			],
			rightButtons: [
				.init(.edit, "Change", .edit),
				.space,
				.space,
				.init(.toggle4(UInt8(cityLevel)), "Density: \(cityLevel)", .density),
			]
		)
	}
}
