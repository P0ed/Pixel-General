import Foundation
import Testing
@testable import COR

@MainActor var game = Game(country: .ned)
@MainActor var settings = Settings()

@MainActor
@Suite(.serialized)
struct PGTests {
	@Test func navigation() {
		var menus = MenuController(finished: true)
		_ = menus.perform(.open(.roster))
		_ = menus.navigate(.direction(.down), count: 16)
		#expect(menus.current?.cursor == 4)
		_ = menus.perform(.open(.shop(.roster(4))))
		_ = menus.perform(.filter(2))
		#expect(menus.current?.filter == 2)
		_ = menus.perform(.back)
		#expect(menus.current?.cursor == 4)
		let first = menus.navigate(.tile(XY(5, 0)), count: 16)
		let second = menus.navigate(.tile(XY(5, 0)), count: 16)
		#expect(first == nil)
		#expect(second == .right(0))
		#expect(Input(slot: .left(2)).menuSlot == .left(2))
		#expect(Input(slot: .right(3)).menuSlot == .right(3))
		_ = menus.perform(.back)
		_ = menus.perform(.open(.confirmation(.open(.newGame))))
		_ = menus.perform(.open(.newGame))
		#expect(menus.stack.count == 2)
		_ = menus.perform(.back)
		_ = menus.perform(.open(.scenario))
		_ = menus.perform(.density)
		_ = menus.perform(.mapType)
		_ = menus.navigate(.direction(.right), count: 24)
		_ = menus.perform(.edit)
		_ = menus.perform(.country(1, .rus))
		#expect(menus.draft?.players[1].country == .rus)
		#expect(menus.draft?.cityLevel == 1)
		#expect(menus.draft?.mapType == .island)
		#expect(menus.current?.cursor == 1)
		_ = menus.navigate(.target(.next), count: 24)
		#expect(menus.current?.cursor == 17)
		_ = menus.perform(.edit)
		#expect(menus.draft?.players[1].baseLevel == 1)
		_ = menus.navigate(.direction(.down), count: 24)
		_ = menus.perform(.edit)
		_ = menus.perform(.spawn(1, Scenario.spawnOptions[0]))
		#expect(menus.draft?.spawns[1] == Scenario.spawnOptions[0])
		_ = menus.navigate(.target(.prev), count: 24)
		#expect(menus.current?.cursor == 5)
	}

	@Test func commands() {
		game = Game(country: .ned)
		var menus = MenuController(finished: true)
		_ = menus.perform(.open(.roster))
		guard case .save = menus.perform(.headquarters(.sell(0))) else {
			Issue.record("Missing save")
			return
		}
		#expect(!game.hq.units[0].alive)
		_ = menus.perform(.open(.settings))
		_ = menus.perform(.sound)
		#expect(settings.soundLevel == 2)
		_ = menus.perform(.open(.confirmation(.tactical(.abandon))))
		guard case .tactical(.abandon) = menus.perform(.tactical(.abandon)) else {
			Issue.record("Missing action")
			return
		}
		#expect(menus.stack.isEmpty)
	}

	@Test func identicalUnitsAndOverlay() {
		var unit = COR.Unit(model: .jaeger, country: .ned)
		unit.reset()
		let state = TACState(map: .init(zero: .field), players: [Player()], cities: [], units: [unit, unit])
		var ui = UIState()
		_ = state.apply(.tile(state.position[0]), ui: &ui)
		#expect(ui.selectedUnit == 0.uid)
		_ = state.apply(.tile(state.position[1]), ui: &ui)
		#expect(ui.selectedUnit == 1.uid)
		ui.selectable = .full
		_ = state.apply(.action(.c, modifiers: .right), ui: &ui)
		#expect(ui.selectable == .full)
		_ = state.apply(.tile(state.position[1]), ui: &ui)
		#expect(ui.selectedUnit == .none)
	}

	@Test func independentSlots() throws {
		let suite = UUID().uuidString
		let defaults = try #require(UserDefaults(suiteName: suite))
		defer { defaults.removePersistentDomain(forName: suite) }
		defaults.slot = 2
		defaults.settings = Settings(soundLevel: 0, animationSpeed: 3)
		defaults.set(42, forKey: "other")
		defaults.save(Game(country: .nor))
		defaults.set(Data([0]), forKey: "game-0")
		defaults.set("invalid", forKey: "game-3")
		let loaded = defaults.loadGame()
		#expect(loaded.hq.country == .nor)
		#expect(defaults.slot == 2)
		#expect(defaults.data(forKey: "game-2") != nil)
		#expect(defaults.object(forKey: "game-0") == nil)
		#expect(defaults.object(forKey: "game-3") == nil)
		#expect(defaults.integer(forKey: "other") == 42)
		#expect(defaults.settings.soundLevel == 0)
		#expect(defaults.settings.animationSpeed == 3)
		defaults.set(100, forKey: "animationSpeed")
		#expect(defaults.settings.animationSpeed == 1)
	}
}
