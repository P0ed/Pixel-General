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
			count: choices.count,
			item: { index in
				let country = choices[index]
				return country == .none ? .init(icon: .neutral, status: "Open") : .init(icon: country.flag, status: "\(country)")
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
		let command: MenuCommand = cursor > choices.count ? .none
			: .spawn(seat, cursor == choices.count ? nil : corners[choices[cursor]])
		return Menu(
			count: choices.count + 1,
			item: { index in
				guard index < choices.count else { return .init(icon: .rnd, status: "Random") }
				let corner = choices[index]
				return .init(icon: .number(UInt8(corner)) ?? .clear, status: cornerNames[corner])
			},
			rightButtons: [.init(.confirm, "Select", command), .space, .space, .space]
		)
	}

	func scenarioMenu(_ page: Int) -> Menu {
		let fields = ScenarioField.pages[page]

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
			count: fields.count * players.count,
			item: { item(fields[$0 / players.count], seat: $0 % players.count) },
			leftButtons: [
				.back,
				.init(.arrowRight, "Start", .startScenario),
				.init(.island, mapType == .island ? "Island" : "Land", .mapType, highlighted: mapType == .island),
				.init(.symmetry, "Symmetry: \(symmetry ? "On" : "Off")", .symmetry, highlighted: symmetry),
			],
			rightButtons: [
				.init(.edit, "Change", .edit),
				page == 1 ? .init(.arrowUp, "Previous page", .page(0)) : .space,
				page == 0 ? .init(.arrowDown, "Next page", .page(1)) : .space,
				.init(.toggle4(UInt8(cityLevel)), "Density: \(cityLevel)", .density),
			]
		)
	}
}
