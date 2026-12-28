import FCOR
import Foundation

enum MenuScreen {
	case main, scenario, load, settings, help
	case battle, orders, recruit(XY), statistics, results
	case confirmStart, confirmAbandon
}

enum MenuCommand {
	case none, back, open(MenuScreen)
	case edit, page, symmetry, density, slot, start, load(Int)
	case tactical(Action), auto, sound, speed, main
}

enum MenuEffect: Equatable {
	case none, tactical(Action), reload, auto, main
}

@MainActor
struct MenuController {
	struct Entry {
		let screen: MenuScreen
		var cursor = 0
		var page = 0
	}

	private var stack: [Entry] = []
	private(set) var draft = Scenario()
	private(set) var slot = 0
	var current: Entry? { stack.last }

	init(finished: Bool) {
		if finished { open(.main) }
	}

	mutating func showResults() { stack = [Entry(screen: .results)] }

	mutating func navigate(_ input: Input, count: Int) -> MenuAction? {
		guard let cursor = current?.cursor else { return nil }

		if let slot = input.menuSlot { return slot }
		let next: Int

		switch input {
		case .direction(let direction?, _) where count > 0:
			next = switch direction {
			case .down: (cursor + min(4, count)) % count
			case .up: (cursor + count - min(4, count)) % count
			case .left: (cursor / 4 * 4 + (cursor + 3) % 4) % count
			case .right: (cursor / 4 * 4 + (cursor + 1) % 4) % count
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
		case .scenario:
			draft = Scenario()
			draft.players.append(.init(id: .three, race: .orc, alive: false))
			draft.players.append(.init(id: .four, race: .troll, alive: false))
			let defaults = defaultsStore
			slot = (0..<4).first { !defaults.occupied($0) } ?? defaults.slot
		case .load: entry.cursor = defaultsStore.slot
		case .recruit(let xy): guard !game.tac.shopUnits(at: xy).isEmpty else { return }
		default: break
		}
		stack.append(entry)
	}

	mutating func perform(_ command: MenuCommand, seed: @autoclosure () -> Int = Int.random(in: 0..<Int.max)) -> MenuEffect {
		guard let entry = current else { return .none }
		let index = stack.count - 1
		switch command {
		case .none: break
		case .back:
			if case .main = entry.screen { break }
			if case .results = entry.screen { return .main }
			stack.removeLast()
		case .main: return .main
		case .open(let screen): open(screen)
		case .sound: settings.toggleSound()
		case .speed: settings.animationSpeed = (settings.animationSpeed + 1) % 4
		case .page: stack[index].page = 1 - entry.page
		case .slot: slot = (slot + 1) % 4
		case .density: draft.cityLevel = (draft.cityLevel + 1) % 4
		case .symmetry:
			if draft.players.count(where: { $0.alive }) != 3 { draft.symmetry.toggle() }
		case .edit: edit(entry)
		case .load(let slot):
			guard let saved = defaultsStore.load(slot) else { break }
			game = saved
			return .reload
		case .start:
			guard draft.valid else { break }
			if case .scenario = entry.screen, defaultsStore.occupied(slot) {
				open(.confirmStart)
				break
			}
			draft.seed = seed()
			game.tac = draft.makeSim()
			defaultsStore.slot = slot
			saveGame()
			return .reload
		case .tactical(let action):
			stack.removeAll()
			return .tactical(action)
		case .auto:
			stack.removeAll()
			return .auto
		}
		return .none
	}

	private mutating func edit(_ entry: Entry) {
		let seat = entry.cursor % 4
		let field = entry.page * 4 + entry.cursor / 4
		var p = draft.players[seat]
		guard p.alive || field == 0 else { return }
		switch field {
		case 0: p.alive.toggle()
		case 1:
			let races = Race.allCases
			p.race = races[(Int(p.race.rawValue) + 1) % races.count]
		case 2: p.team = Team.allCases[(Int(p.team.rawValue) + 1) % 4]
		case 3: p.type = p.type == .human ? .ai : .human
		case 4: p.prestige = (p.prestige + 910) % 3640
		case 5: p.incomeMultiplier = 8 + (p.incomeMultiplier - 6) % 8
		case 6: p.baseLevel = (p.baseLevel + 1) % 5
		default:
			let choices: [XY?] = [nil] + draft.availableSpawns(for: seat)
			let current = choices.firstIndex(of: draft.spawns[seat]) ?? 0
			draft.spawns[seat] = choices[(current + 1) % choices.count]
		}
		draft.players[seat] = p
	}
}
