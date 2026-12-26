import COR
import Foundation

enum ShopTarget {
	case roster(Int)
	case settlement(XY)

	@MainActor var filters: [ShopFilter] {
		switch self {
		case .roster: [.trucks, .armor, .air]
		case .settlement(let xy):
			switch game.tac.map[xy] {
			case .port: [.naval]
			case .airfield: [.air]
			default: [.trucks, .armor]
			}
		}
	}
}

enum ShopFilter {
	case trucks, armor, air, naval

	func matches(_ type: MoveType) -> Bool {
		switch self {
		case .trucks: type == .leg || type == .wheel
		case .armor: type == .track
		case .air: type == .air
		case .naval: type == .naval
		}
	}
}

enum MenuScreen {
	case hq, battle, results(abandoned: Bool)
	case roster, swap(Int), upgrade(Int), shop(ShopTarget)
	case settings, help, newGame, load
	case maps, scenario(ScenarioMap?), country(Int), spawn(Int)
	indirect case confirmation(MenuCommand)
}

enum MenuCommand {
	case none, back, close, open(MenuScreen)
	case tactical(Action), headquarters(HQAction)
	case load(Int), startScenario, newGame(Country), exit
	case sound, speed, page(Int), filter(ShopFilter), auxiliary
	case edit, mapType, symmetry, density, country(Int, Country), spawn(Int, XY?)
}

enum MenuEffect: Equatable {
	case none, tactical(Action), save, reload, startAt(XY), load(Int), exit
}

enum ScenarioField {
	case country, type, prestige, income, experience, spawn

	static let randomPages: [[Self]] = [
		[.country, .type, .prestige, .income],
		[.country, .experience, .spawn],
	]

	static func fields(page: Int, authored: Bool) -> [Self] {
		authored ? [.country, .type, .prestige, .income, .experience] : randomPages[page]
	}
}

@MainActor
struct MenuController {

	struct Entry {
		let screen: MenuScreen
		var cursor = 0
		var page = 0
		var filter: ShopFilter = .trucks
		var auxiliary = false

		var mapIndices: Range<Int> {
			let end = ScenarioMap.bundled.count
			let start = min(page * 16, end)
			return start..<min(start + 16, end)
		}

		var mapSelection: MenuCommand {
			let index = mapIndices.lowerBound + cursor
			guard mapIndices.contains(index) else { return .none }
			return .open(.scenario(ScenarioMap.bundled[index]))
		}

		func offers(_ units: [COR.Unit], for target: ShopTarget) -> (units: [COR.Unit], purchase: MenuCommand) {
			let offers = units.filter { filter.matches($0.type.moveType) }
			guard offers.indices.contains(cursor) else { return (offers, .none) }

			let model = offers[cursor].model
			return switch target {
			case .roster(let slot): (offers, .headquarters(.purchase(model, slot: slot)))
			case .settlement(let xy): (offers, .tactical(.purchase(model, at: xy, aux: auxiliary)))
			}
		}
	}

	private var stack: [Entry] = []
	private(set) var draft: Scenario?
	var current: Entry? { stack.last }
	var selectedMap: ScenarioMap? {
		for entry in stack.reversed() {
			if case .scenario(let map) = entry.screen { return map }
		}
		return nil
	}

	var countryChoices: [Country] {
		guard let draft else { return [] }
		if selectedMap != nil {
			return Country.playable.filter { $0.team != draft.players[0].country.team }
		}
		return Country.playable.filter { country in
			!draft.players.contains { $0.alive && $0.country == country }
		} + [.none]
	}

	init(finished: Bool) {
		if finished { open(.hq) }
	}

	mutating func showResults(abandoned: Bool) {
		self = MenuController(finished: true)
		open(.results(abandoned: abandoned))
	}

	mutating func navigate(_ input: Input, count: Int) -> MenuAction? {
		guard let entry = current else { return nil }
		let cursor = min(entry.cursor, max(0, count - 1))

		if let slot = input.menuSlot { return slot }
		let next: Int

		switch input {
		case .direction(let direction?, _) where count > 0:
			let column = cursor % 4
			let rowStart = cursor - column
			let width = min(4, count - rowStart)
			next = switch direction {
			case .down: cursor + 4 < count ? cursor + 4 : column
			case .up: cursor >= 4 ? cursor - 4 : (count - 1 - column) / 4 * 4 + column
			case .left: rowStart + (column + width - 1) % width
			case .right: rowStart + (column + 1) % width
			}
		case .tile(let xy) where (0..<count).contains(xy.x):
			if xy.x == cursor { return .right(0) }
			next = xy.x
		case .menu:
			return .left(0)
		default:
			return nil
		}
		stack[stack.count - 1].cursor = next
		return nil
	}

	mutating func open(_ screen: MenuScreen) {
		var entry = Entry(screen: screen)
		switch screen {
		case .scenario(let map):
			var player = game.hq.player
			player.prestige = .rich
			let avoidUSA = player.country == .usa || (map != nil && player.country.team == .allies)
			let rival: Country = avoidUSA ? .rus : .usa
			let opponents: [Country] = map == nil ? [rival, .none, .none] : [rival]
			draft = Scenario(players: [player] + opponents.map {
				Player(country: $0, type: .ai, alive: $0 != .none)
			}, units: [])
		case .country(let seat):
			guard let draft, seat > 0, draft.players.indices.contains(seat) else { return }
		case .spawn:
			guard selectedMap == nil else { return }
		case .swap(let slot): entry.cursor = slot
		case .load: entry.cursor = UserDefaults.standard.slot
		case .shop(let target):
			switch target {
			case .roster:
				guard !game.hq.shop.isEmpty else { return }
			case .settlement(let xy):
				guard game.tac.unitAt(xy) == nil else { return }
				entry.auxiliary = game.tac.shopUnits(at: xy).isEmpty
				if entry.auxiliary && game.tac.shopUnits(at: xy, aux: true).isEmpty { return }
			}
			entry.filter = target.filters[0]
		default: break
		}
		stack.append(entry)
	}

	mutating func perform(_ command: MenuCommand) -> MenuEffect {
		guard let entry = current else { return .none }
		let index = stack.count - 1

		switch command {
		case .none: break
		case .back:
			if case .scenario = entry.screen { draft = nil }
			stack.removeLast()
		case .close:
			draft = nil
			stack.removeAll()
		case .open(let screen):
			if case .confirmation = entry.screen { stack.removeLast() }
			open(screen)
		case .page(let page):
			if case .scenario = entry.screen {
				guard selectedMap == nil, ScenarioField.randomPages.indices.contains(page) else { break }
				stack[index].cursor %= 4
			}
			if case .maps = entry.screen {
				guard page >= 0, page <= (ScenarioMap.bundled.count - 1) / 16 else { break }
				stack[index].cursor = 0
			}
			stack[index].page = page
		case .sound:
			settings.toggleSound()
		case .speed:
			settings.animationSpeed = (settings.animationSpeed + 1) % 4
		case .filter(let category):
			guard entry.filter != category else { break }
			stack[index].filter = category
			stack[index].cursor = 0
		case .auxiliary:
			stack[index].auxiliary.toggle()
			stack[index].cursor = 0
		case .headquarters(let action):
			game.hq.reduce(action)
			switch action {
			case .swap(_, let destination):
				stack.removeLast()
				stack[stack.count - 1].cursor = destination
			case .purchase, .upgrade: stack.removeLast()
			case .sell: break
			}
			return .save
		case .tactical(let action):
			if action == .abandon {
				showResults(abandoned: true)
			} else {
				stack.removeAll()
			}
			return .tactical(action)
		case .exit:
			return .exit
		case .load(let slot):
			return .load(slot)
		case .newGame(let country):
			game.hq = .new(country: country)
			game.tac = .empty
			return .reload
		case .startScenario:
			guard var setup = draft else { break }
			let active = setup.players.filter(\.alive)
			setup.units = game.hq.units.compactMap { $0.alive ? $0 : nil }
				+ active.dropFirst().flatMap { [COR.Unit].base($0.country, lvl: $0.baseLevel) }
				+ active.flatMap { [COR.Unit].aux($0.country, lvl: $0.baseLevel) }
			if let map = selectedMap {
				game.tac = setup.makeSim(on: map)
				return .startAt(map.starts[0])
			}
			setup.seed = Int.random(in: 0 ..< 1024)
			game.tac = setup.makeSim()
			return .reload
		case .edit:
			edit(entry)
		case .country(let seat, let country):
			guard case .country(seat) = entry.screen, countryChoices.contains(country) else { break }
			if country != .none { draft?.players[seat].country = country }
			draft?.players[seat].alive = country != .none
			stack.removeLast()
		case .spawn(let seat, let xy):
			guard case .spawn(seat) = entry.screen, selectedMap == nil else { break }
			draft?.spawns[seat] = xy
			stack.removeLast()
		case .mapType:
			guard selectedMap == nil else { break }
			if let type = draft?.mapType { draft?.mapType = type == .land ? .island : .land }
		case .symmetry:
			guard selectedMap == nil else { break }
			draft?.symmetry.toggle()
		case .density:
			guard selectedMap == nil else { break }
			if let level = draft?.cityLevel { draft?.cityLevel = (level + 1) % 4 }
		}
		return .none
	}

	private mutating func edit(_ entry: Entry) {
		guard var setup = draft, case .scenario = entry.screen else { return }
		let seat = entry.cursor % setup.players.count
		let fields = ScenarioField.fields(page: entry.page, authored: selectedMap != nil)
		let row = entry.cursor / setup.players.count
		guard fields.indices.contains(row) else { return }
		switch fields[row] {
		case .country:
			if seat > 0 { open(.country(seat)) }
		case .spawn:
			if setup.players[seat].alive { open(.spawn(seat)) }
		case .type:
			if seat > 0 { setup.players[seat].type = setup.players[seat].type == .ai ? .human : .ai }
		case .prestige:
			setup.players[seat].prestige = UInt16((setup.prestigeLevel(seat) + 1) % 4) * .poor
		case .income:
			setup.players[seat].incomeMultiplier = 8 + ((setup.incomeLevel(seat) + 1) % 4) * 2
		case .experience:
			setup.players[seat].baseLevel = (setup.players[seat].baseLevel + 1) % 4
		}
		draft = setup
	}
}

extension Scenario {

	func prestigeLevel(_ seat: Int) -> UInt8 {
		min(3, UInt8(clamping: players[seat].prestige / .poor))
	}

	func incomeLevel(_ seat: Int) -> UInt8 {
		min(3, max(8, players[seat].incomeMultiplier) / 2 - 4)
	}
}
