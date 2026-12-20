import COR
import Foundation

enum ShopTarget {
	case roster(Int)
	case settlement(XY)
}

enum MenuScreen {
	case hq, battle, results, roster, settings, help, newGame, load, scenario
	case swap(Int), upgrade(Int), country(Int), spawn(Int)
	case shop(ShopTarget)
	indirect case confirmation(MenuCommand)
}

enum MenuCommand {
	case none, back, close, open(MenuScreen)
	case tactical(Action), headquarters(HQAction)
	case load(Int), startScenario, newGame(Country), exit
	case sound, speed, page(Int), filter(Int), auxiliary
	case edit, mapType, symmetry, density, country(Int, Country), spawn(Int, XY?)
}

enum MenuEffect {
	case none, tactical(Action), save, present, load(Int), exit
}

enum ScenarioField: CaseIterable {
	case country, type, prestige, income, experience, spawn
}

@MainActor
struct MenuController {
	struct Entry {
		let screen: MenuScreen
		var cursor = 0
		var page = 0
		var filter: Int?
		var auxiliary = false
	}

	private(set) var stack: [Entry] = []
	private(set) var draft: Scenario?
	var current: Entry? { stack.last }

	init(finished: Bool, results: Bool = false) {
		if finished { stack.append(Entry(screen: .hq)) }
		if results { stack.append(Entry(screen: .results)) }
	}

	mutating func navigate(_ input: Input, count: Int) -> MenuAction? {
		guard let entry = current else { return nil }
		if let slot = input.menuSlot { return slot }
		let cursor = entry.cursor
		let next: Int
		switch input {
		case .direction(let direction?, _) where count > 0:
			next = switch direction {
			case .down: (cursor + min(4, count)) % count
			case .up: (cursor - min(4, count) + count) % count
			case .left: (cursor / 4 * 4 + (4 + cursor - 1) % 4) % count
			case .right: (cursor / 4 * 4 + (cursor + 1) % 4) % count
			}
		case .target(let target?) where count > 16:
			let pageCount = (count + 15) / 16
			let page = (cursor / 16 + (target == .next ? 1 : -1) + pageCount) % pageCount
			next = min(page * 16 + cursor % 16, count - 1)
		case .tile(let xy) where (0..<count).contains(xy.x):
			if xy.x == cursor { return .right(0) }
			next = xy.x
		case .menu: return .left(0)
		default: return nil
		}
		stack[stack.count - 1].cursor = next
		return nil
	}

	private mutating func open(_ screen: MenuScreen) {
		var entry = Entry(screen: screen)
		switch screen {
		case .scenario:
			var player = game.hq.player
			player.prestige = .rich
			let opponents: [Country] = [player.country == .usa ? .rus : .usa, .none, .none]
			draft = Scenario(players: [player] + opponents.map {
				Player(country: $0, type: .ai, alive: $0 != .none)
			}, units: [])
		case .swap(let slot): entry.cursor = slot
		case .load: entry.cursor = UserDefaults.standard.slot
		case .shop(.settlement(let xy)):
			guard game.tac.unitAt(xy) == nil else { return }
			entry.auxiliary = game.tac.shopUnits(at: xy).isEmpty
			if entry.auxiliary && game.tac.shopUnits(at: xy, aux: true).isEmpty { return }
		default: break
		}
		stack.append(entry)
	}

	mutating func perform(_ command: MenuCommand) -> MenuEffect {
		let index = stack.count - 1
		switch command {
		case .none: break
		case .back:
			if case .scenario = current?.screen { draft = nil }
			_ = stack.popLast()
		case .close: stack.removeAll()
		case .open(let screen):
			if case .confirmation = current?.screen { stack.removeLast() }
			open(screen)
		case .page(let page): stack[index].page = page
		case .sound: settings.toggleSound()
		case .speed: settings.animationSpeed = (settings.animationSpeed + 1) % 4
		case .filter(let category):
			stack[index].filter = current?.filter == category ? nil : category
			stack[index].cursor = 0
		case .auxiliary:
			stack[index].auxiliary.toggle()
			stack[index].cursor = 0
		case .headquarters(let action):
			game.reduce(action)
			let slot = switch action {
			case .swap(_, let slot), .purchase(_, let slot), .sell(let slot), .upgrade(let slot, _): slot
			}
			switch current?.screen {
			case .shop, .swap, .upgrade: stack.removeLast()
			default: break
			}
			if !stack.isEmpty { stack[stack.count - 1].cursor = slot }
			return .save
		case .tactical(let action):
			stack.removeAll()
			return .tactical(action)
		case .exit: return .exit
		case .load(let slot): return .load(slot)
		case .newGame(let country):
			game = Game(country: country)
			return .present
		case .startScenario:
			guard var setup = draft else { break }
			setup.seed = Int.random(in: 0..<1024)
			game.start(setup)
			return .present
		case .edit:
			guard let cursor = current?.cursor, var setup = draft else { break }
			let seat = cursor % 4
			switch ScenarioField.allCases[cursor / 4] {
			case .country:
				if seat > 0 { open(.country(seat)) }
			case .spawn:
				if setup.players[seat].alive { open(.spawn(seat)) }
			case .type:
				if seat > 0 { setup.players[seat].type = setup.players[seat].type == .ai ? .human : .ai }
			case .prestige: setup.players[seat].prestige = UInt16((setup.prestigeLevel(seat) + 1) % 4) * 910
			case .income: setup.players[seat].incomeMultiplier = 8 + ((setup.incomeLevel(seat) + 1) % 4) * 2
			case .experience: setup.players[seat].baseLevel = (setup.players[seat].baseLevel + 1) % 4
			}
			draft = setup
		case .country(let seat, let country):
			if country != .none { draft?.players[seat].country = country }
			draft?.players[seat].alive = country != .none
			stack.removeLast()
		case .spawn(let seat, let xy):
			draft?.spawns[seat] = xy
			stack.removeLast()
		case .mapType:
			if let type = draft?.mapType { draft?.mapType = type == .land ? .island : .land }
		case .symmetry: draft?.symmetry.toggle()
		case .density:
			if let level = draft?.cityLevel { draft?.cityLevel = (level + 1) % 4 }
		}
		return .none
	}
}

extension Scenario {
	func prestigeLevel(_ seat: Int) -> UInt8 {
		min(3, UInt8(clamping: players[seat].prestige / 910))
	}

	func incomeLevel(_ seat: Int) -> UInt8 {
		min(3, max(8, players[seat].incomeMultiplier) / 2 - 4)
	}
}
