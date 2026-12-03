import SpriteKit
import COR

@MainActor
extension HQState {

	func scenarioMenu() -> Menu {
		var setup = Scenario(
			players: [
				modifying(player) { $0.prestige = .rich }
			] + ([player.country == .usa ? .rus : .usa] + [.none, .none]).map {
				Player(country: $0, type: .ai, alive: $0 != .none)
			},
			units: []
		)
		var seats: [Int] {
			setup.players.indices.filter { setup.players[$0].alive }
		}

		let corners = Array(Scenario.spawnOptions)
		let cornerNames = ["Northwest", "Northeast", "Southwest", "Southeast"]

		func spawnStatus(_ seat: Int) -> String {
			guard setup.players[seat].alive else { return "Spawn: Open seat" }
			let corner = setup.spawns[seat].flatMap { corners.firstIndex(of: $0) }
			return "Spawn: " + (corner.map { cornerNames[$0] } ?? "Random")
		}

		func spawnIcon(_ seat: Int) -> SKTexture {
			guard setup.players[seat].alive else { return .clear }
			let corner = setup.spawns[seat].flatMap { corners.firstIndex(of: $0) }
			return corner.flatMap { .number(UInt8($0)) } ?? .rnd
		}

		enum Field: CaseIterable {
			case country, type, prestige, income, experience, spawn
		}

		func item(_ field: Field, seat: Int) -> MenuItem {
			let player = setup.players[seat]
			switch field {
			case .country: return .init(icon: player.alive ? player.country.flag : .neutral, status: "Player \(seat + 1)")
			case .type: return .init(icon: player.type.icon, status: "Player \(seat + 1)")
			case .prestige: return .init(icon: .toggle4(prestigeLevel(seat)), status: "Prestige")
			case .income: return .init(icon: .toggle4(incomeLevel(seat)), status: "Income")
			case .experience: return .init(icon: .toggle4(player.baseLevel), status: "Experience")
			case .spawn: return .init(icon: spawnIcon(seat), status: spawnStatus(seat))
			}
		}

		func prestigeLevel(_ seat: Int) -> UInt8 {
			min(3, UInt8(clamping: setup.players[seat].prestige / 910))
		}

		func incomeLevel(_ seat: Int) -> UInt8 {
			min(3, max(8, setup.players[seat].incomeMultiplier) / 2 - 4)
		}

		func choose(_ items: [MenuItem], change: @escaping (Int) -> Void) -> Menu {
			Menu(items: items, rightButtons: [
				MenuButton(icon: .plus, status: .init(text: "Select")) { stack, _ in
					let index = stack.top.cursor
					guard items.indices.contains(index) else { return }
					change(index)
					stack.removeLast()
					stack.top = menu(cursor: stack.top.cursor)
				},
				.space,
				.space,
				.space,
			])
		}

		func edit(_ stack: inout [Menu]) {
			let cursor = stack.top.cursor
			let seat = cursor % setup.players.count
			switch Field.allCases[cursor / setup.players.count] {
			case .country:
				guard seat > 0 else { return }
				let choices = Country.playable.filter { country in
					!seats.contains { setup.players[$0].country == country }
				} + [.none]
				stack.append(choose(choices.map { country in
					country == .none ? .init(icon: .neutral, status: "Open") : .init(icon: country.flag, status: "\(country)")
				}) { index in
					let country = choices[index]
					if country != .none { setup.players[seat].country = country }
					setup.players[seat].alive = country != .none
				})
				return
			case .spawn:
				guard setup.players[seat].alive else { return }
				let available = setup.availableSpawns(for: seat)
				let choices = corners.indices.filter { available.contains(corners[$0]) }
				let items = choices.map { MenuItem(icon: .number(UInt8($0)) ?? .clear, status: cornerNames[$0]) }
				stack.append(choose(items + [.init(icon: .rnd, status: "Random")]) { index in
					setup.spawns[seat] = index == choices.count ? nil : corners[choices[index]]
				})
				return
			case .type:
				guard seat > 0 else { return }
				setup.players[seat].type.toggle()
			case .prestige:
				setup.players[seat].prestige = UInt16((prestigeLevel(seat) + 1) % 4) * 910
			case .income:
				setup.players[seat].incomeMultiplier = 8 + ((incomeLevel(seat) + 1) % 4) * 2
			case .experience:
				setup.players[seat].baseLevel.toggle4()
			}
			stack.top = menu(cursor: cursor)
		}

		let start = MenuButton.close(icon: .arrowRight, status: "Start", update: {
			let active = seats.map { setup.players[$0] }
			setup.units = game.hq.units.compactMap { $0.alive ? $0 : nil }
				+ active.dropFirst().flatMap { [Unit].base($0.country, lvl: $0.baseLevel) }
				+ active.flatMap { [Unit].aux($0.country, lvl: $0.baseLevel) }
			setup.seed = Int.random(in: 0 ..< 1024)
			game.tac = setup.makeSim()
			saveGame()
			view.present(TACScene())
		})

		func menu(cursor: Int) -> Menu {
			return Menu(
				items: Field.allCases.flatMap { field in
					setup.players.indices.map { item(field, seat: $0) }
				},
				leftButtons: [
					.back,
					start,
					.space,
					.toggle2(initial: setup.symmetry, status: "Symmetry: \(setup.symmetry ? "On" : "Off")") {
						setup.symmetry = $0
					},
				],
				rightButtons: [
					MenuButton(icon: .plus, status: .init(text: "Change")) { stack, _ in edit(&stack) },
					.toggle4(
						initial: setup.mapType.rawValue,
						status: "\(setup.mapType.name)",
						change: { setup.mapType = MapType(rawValue: $0)! }
					),
					.toggle4(initial: UInt8(setup.cityLevel), status: "Density: \(setup.cityLevel)") { setup.cityLevel = Int($0) },
					.toggle4(initial: UInt8(setup.fortLevel), status: "Forts: \(setup.fortLevel)") { setup.fortLevel = Int($0) },
				],
				cursor: cursor
			)
		}
		return menu(cursor: 0)
	}
}

extension PlayerType {

	mutating func toggle() {
		self = switch self {
		case .human: .ai
		case .ai: .human
		}
	}

	@MainActor
	var icon: SKTexture {
		switch self {
		case .human: .human
		case .ai: .AI
		}
	}
}

private extension MapType {

	var name: String {
		switch self {
		case .land: "Land"
		case .island: "Island"
		case .twoIslands: "Two islands"
		case .fourIslands: "Four islands"
		}
	}
}
