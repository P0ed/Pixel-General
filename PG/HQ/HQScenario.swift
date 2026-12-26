import SpriteKit
import UIKit
import COR

@MainActor private let corners = Array(Scenario.spawnOptions)
private let cornerNames = ["Northwest", "Northeast", "Southwest", "Southeast"]

extension Menu {
	private static let thumbnails = ScenarioMap.bundled.map { map in
		let format = UIGraphicsImageRendererFormat()
		format.scale = 1
		let image = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64), format: format).image { context in
			for y in 0..<64 {
				for x in 0..<64 {
					SKColor.hex(map.draft[XY(x, y)].colorRGB).setFill()
					context.fill(CGRect(x: x, y: 63 - y, width: 1, height: 1))
				}
			}
			for xy in map.starts {
				SKColor.hex(map.draft[xy].colorRGB).setFill()
				context.fill(CGRect(x: xy.x - 1, y: 62 - xy.y, width: 3, height: 3))
			}
		}
		let texture = SKTexture(image: image)
		texture.filteringMode = .nearest
		return texture
	}

	static func maps(_ entry: MenuController.Entry) -> Menu {
		let maps = ScenarioMap.bundled
		let indices = entry.mapIndices
		let start = indices.lowerBound
		return Menu(
			count: indices.count,
			item: { .init(icon: thumbnails[start + $0], status: maps[start + $0].name) },
			rightButtons: [
				.init(.confirm, "Select", entry.mapSelection),
				start > 0 ? .init(.arrowUp, "Previous page", .page(entry.page - 1)) : .space,
				indices.upperBound < maps.count ? .init(.arrowDown, "Next page", .page(entry.page + 1)) : .space,
				.init(.rnd, "Random", .open(.scenario(nil))),
			]
		)
	}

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

	func scenarioMenu(_ page: Int, authored: Bool) -> Menu {
		let fields = ScenarioField.fields(page: page, authored: authored)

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
			let prefix = authored ? "Player \(seat + 1) " : ""
			switch field {
			case .country: return .init(icon: player.alive ? player.country.flag : .neutral, status: "Player \(seat + 1) Country")
			case .type: return .init(icon: player.type == .human ? .human : .AI, status: "Player \(seat + 1) Control")
			case .prestige: return .init(icon: .toggle4(prestigeLevel(seat)), status: prefix + "Prestige")
			case .income: return .init(icon: .toggle4(incomeLevel(seat)), status: prefix + "Income")
			case .experience: return .init(icon: .toggle4(player.baseLevel), status: prefix + "Experience")
			case .spawn: return .init(icon: spawnIcon(seat), status: spawnStatus(seat))
			}
		}

		return Menu(
			count: fields.count * players.count,
			item: { item(fields[$0 / players.count], seat: $0 % players.count) },
			leftButtons: [
				.back,
				.init(.arrowRight, "Start", .startScenario),
				authored ? .space : .init(.island, mapType == .island ? "Island" : "Land", .mapType, highlighted: mapType == .island),
				authored ? .space : .init(.symmetry, "Symmetry: \(symmetry ? "On" : "Off")", .symmetry, highlighted: symmetry),
			],
			rightButtons: [
				.init(.edit, "Change", .edit),
				page == 1 ? .init(.arrowUp, "Previous page", .page(0)) : .space,
				!authored && page == 0 ? .init(.arrowDown, "Next page", .page(1)) : .space,
				authored ? .space : .init(.toggle4(UInt8(cityLevel)), "Density: \(cityLevel)", .density),
			]
		)
	}
}
