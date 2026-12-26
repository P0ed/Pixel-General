@testable import COR
import Testing

@MainActor var game = Game(hq: .new(country: .ned), tac: .empty)
@MainActor var settings = Settings()

@MainActor
@Suite(.serialized)
struct MenuControllerTests {
	@Test func scenarioPicker() throws {
		game.hq = .new(country: .isr)
		defer { game.hq = .new(country: .ned) }
		var menus = MenuController(finished: true)
		menus.open(.maps)
		let count = try #require(menus.current?.mapIndices.count)
		#expect(count >= 8)
		_ = menus.navigate(.direction(.down), count: count)
		_ = menus.navigate(.direction(.right), count: count)
		let select = menus.navigate(.tile(XY(5, 0)), count: count)
		#expect(select == .right(0))
		let picker = try #require(menus.current)
		_ = menus.perform(picker.mapSelection)
		#expect(menus.selectedMap?.name == ScenarioMap.bundled[5].name)
		let setup = try #require(menus.draft)
		#expect(setup.players.count == 2)
		#expect(setup.players[0].country == .isr)
		#expect(setup.players[1].country.team != .allies)
		#expect(!menus.countryChoices.contains(.none))
		#expect(menus.countryChoices.allSatisfy { $0.team != .allies })
		#expect(!ScenarioField.fields(page: 0, authored: true).contains(.spawn))
		for command in [MenuCommand.mapType, .density, .symmetry, .page(1), .open(.spawn(1))] {
			_ = menus.perform(command)
		}
		#expect(menus.draft?.mapType == .land)
		#expect(menus.draft?.cityLevel == 0)
		#expect(menus.draft?.symmetry == false)
		#expect(menus.current?.page == 0)
		_ = menus.navigate(.direction(.right), count: 10)
		_ = menus.perform(.edit)
		_ = menus.perform(.country(1, .none))
		_ = menus.perform(.country(1, .usa))
		#expect(menus.draft?.players[1].alive == true)
		#expect(menus.draft?.players[1].country == setup.players[1].country)
		_ = menus.perform(.country(1, .ger))
		#expect(menus.draft?.players[1].country == .ger)
		_ = menus.navigate(.direction(.up), count: 10)
		#expect(menus.current?.cursor == 9)
		for index in [9, 7, 5, 3] {
			_ = menus.navigate(.tile(XY(index, 0)), count: 10)
			_ = menus.perform(.edit)
		}
		let opponent = try #require(menus.draft?.players[1])
		#expect(opponent.baseLevel == 1)
		#expect(opponent.incomeMultiplier == 10)
		#expect(opponent.prestige == 0)
		#expect(opponent.type == .human)
		_ = menus.perform(.back)
		#expect(menus.draft == nil)
		#expect(menus.current?.cursor == 5)
		_ = menus.perform(.open(.scenario(nil)))
		#expect(menus.selectedMap == nil)
		#expect(menus.draft?.players.count == 4)
		#expect(menus.countryChoices.contains(.none))
		_ = menus.perform(.mapType)
		#expect(menus.draft?.mapType == .island)
	}

	@Test func namedBattleAndSave() throws {
		game.hq = .new(country: .ukr)
		defer { game = Game(hq: .new(country: .ned), tac: .empty) }
		game.hq.units[0].exp = 42
		let map = try #require(ScenarioMap.bundled.first)
		var menus = MenuController(finished: true)
		menus.open(.scenario(map))
		let start = menus.perform(.startScenario)
		#expect(start == .startAt(map.starts[0]))
		#expect(game.tac.players.count == 2)
		#expect(game.tac.control[map.starts[0]] == .ukr)
		#expect(game.tac.units[0].exp == 42)
		let data = encode(game)
		guard let loaded: Game = decode(data) else {
			Issue.record("Could not reload a named battle")
			return
		}
		game = loaded
		#expect(game.tac.map[map.starts[0]] == .city)
		#expect(game.tac.control[map.starts[0]] == .ukr)
		var ui = UIState()
		_ = game.reduce(.abandon, ui: &ui)
		let finished = game.tac.isFinished
		#expect(finished)
		#expect(game.hq.units[0].exp == 42)
	}

	@Test func scenarioNavigation() {
		var menus = MenuController(finished: true)
		menus.open(.scenario(nil))
		for index in 0..<4 {
			#expect(Input(slot: .left(index)).menuSlot == .left(index))
			#expect(Input(slot: .right(index)).menuSlot == .right(index))
		}
		let select = menus.navigate(.tile(XY(1, 0)), count: 16)
		let activate = menus.navigate(.tile(XY(1, 0)), count: 16)
		#expect(select == nil)
		#expect(activate == .right(0))
		_ = menus.navigate(.direction(.up), count: 16)
		#expect(menus.current?.cursor == 13)
		_ = menus.perform(.page(1))
		#expect(menus.current?.cursor == 1)
		_ = menus.navigate(.direction(.up), count: 12)
		_ = menus.navigate(.tile(XY(13, 0)), count: 12)
		_ = menus.navigate(.target(.prev), count: 12)
		#expect(menus.current?.page == 1)
		#expect(menus.current?.cursor == 9)
		_ = menus.perform(.page(0))
		#expect(menus.current?.page == 0)
		#expect(menus.current?.cursor == 1)
		let back = menus.navigate(.menu, count: 16)
		#expect(back == .left(0))
	}

	@Test func scenarioDraft() {
		var menus = MenuController(finished: true)
		menus.open(.scenario(nil))
		_ = menus.perform(.mapType)
		_ = menus.perform(.density)
		_ = menus.navigate(.direction(.right), count: 16)
		_ = menus.perform(.edit)
		guard case .country(1) = menus.current?.screen else {
			Issue.record("Expected country picker")
			return
		}
		_ = menus.perform(.country(1, .rus))
		#expect(menus.current?.cursor == 1)
		_ = menus.perform(.page(1))
		_ = menus.perform(.edit)
		guard case .country(1) = menus.current?.screen else {
			Issue.record("Expected country picker on the second page")
			return
		}
		_ = menus.perform(.back)
		#expect(menus.current?.page == 1)
		#expect(menus.current?.cursor == 1)
		_ = menus.navigate(.direction(.down), count: 12)
		_ = menus.perform(.edit)
		_ = menus.navigate(.direction(.down), count: 12)
		_ = menus.perform(.edit)
		guard case .spawn(1) = menus.current?.screen else {
			Issue.record("Expected spawn picker")
			return
		}
		_ = menus.perform(.spawn(1, Scenario.spawnOptions[0]))
		#expect(menus.current?.page == 1)
		#expect(menus.current?.cursor == 9)
		#expect(menus.draft?.players[1].country == .rus)
		#expect(menus.draft?.players[1].baseLevel == 1)
		#expect(menus.draft?.spawns[1] == Scenario.spawnOptions[0])
		#expect(menus.draft?.mapType == .island)
		#expect(menus.draft?.cityLevel == 1)
		_ = menus.perform(.back)
		#expect(menus.draft == nil)
	}

	@Test func rosterAndShop() throws {
		game.hq = .new(country: .ned)
		var menus = MenuController(finished: true)
		menus.open(.roster)
		menus.open(.swap(0))
		_ = menus.navigate(.tile(XY(15, 0)), count: 16)
		let swap = menus.perform(.headquarters(.swap(0, 15)))
		#expect(swap == .save)
		#expect(menus.current?.cursor == 15)
		#expect(game.hq.units[15].alive)
		_ = menus.perform(.headquarters(.sell(15)))
		menus.open(.shop(.roster(15)))
		#expect(ShopTarget.roster(15).filters == [.trucks, .armor, .air])
		#expect(menus.current?.filter == .trucks)
		_ = menus.navigate(.direction(.right), count: 16)
		_ = menus.perform(.filter(.trucks))
		#expect(menus.current?.filter == .trucks)
		#expect(menus.current?.cursor == 1)
		_ = menus.perform(.filter(.armor))
		#expect(menus.current?.cursor == 0)
		let units = game.hq.shop
		let armor = units.filter { $0.type.moveType == .track }
		let shop = try #require(menus.current)
		let offers = shop.offers(units, for: .roster(15))
		#expect(offers.units == armor)
		let purchase = menus.perform(offers.purchase)
		#expect(purchase == .save)
		#expect(game.hq.units[15].model == armor.first?.model)
		#expect(menus.current?.cursor == 15)
		_ = menus.perform(.back)
		guard case .hq = menus.current?.screen else {
			Issue.record("Expected HQ")
			return
		}
	}

	@Test(arguments: Country.playable)
	func shopFiltersFitGrid(_ country: Country) {
		let shop = Shop(country: country)
		let units = shop.units + shop.navalUnits
		var total = 0
		for filter in [ShopFilter.trucks, .armor, .air, .naval] {
			let count = units.count { filter.matches($0.type.moveType) }
			#expect((1...16).contains(count))
			total += count
		}
		#expect(total == units.count)
	}

	@Test func settlementFilters() throws {
		game.tac = .xs
		defer { game.tac = .empty }
		let target = ShopTarget.settlement(.zero)
		var menus = MenuController(finished: false)
		menus.open(.shop(target))
		#expect(target.filters == [.trucks, .armor])
		#expect(menus.current?.filter == .trucks)
		_ = menus.perform(.back)

		game.tac.map[.zero] = .airfield
		menus.open(.shop(target))
		#expect(target.filters == [.air])
		#expect(menus.current?.filter == .air)
		_ = menus.perform(.back)

		game.tac.map[.zero] = .port
		menus.open(.shop(target))
		#expect(target.filters == [.naval])
		let entry = try #require(menus.current)
		#expect(entry.filter == .naval)
		#expect(entry.auxiliary)
		let offers = entry.offers(game.tac.shopUnits(at: .zero, aux: entry.auxiliary), for: target)
		#expect(offers.units.map(\.model) == [.karelDoorman, .type45, .deZevenProvincien])
		let effect = menus.perform(offers.purchase)
		#expect(effect == .tactical(.purchase(.karelDoorman, at: .zero, aux: true)))
	}

	@Test func auxiliaryShopAndPadding() throws {
		let xy = XY(4, 5)
		let units = game.hq.shop
		let aircraft = try #require(units.first { $0.type.moveType == .air })
		var shop = MenuController.Entry(screen: .shop(.settlement(xy)), filter: .air, auxiliary: true)
		let offers = shop.offers(units, for: .settlement(xy))
		guard case .tactical(let action) = offers.purchase else {
			Issue.record("Expected tactical purchase")
			return
		}
		#expect(action == .purchase(aircraft.model, at: xy, aux: true))
		shop.cursor = offers.units.count
		if case .none = shop.offers(units, for: .settlement(xy)).purchase { return }
		Issue.record("Padding should not make a purchase")
	}

	@Test func settingsAndHelp() {
		settings = Settings()
		var menus = MenuController(finished: true)
		menus.open(.settings)
		_ = menus.perform(.sound)
		_ = menus.perform(.speed)
		#expect(settings.soundLevel == 2)
		#expect(settings.animationSpeed == 2)
		_ = menus.perform(.back)
		menus.open(.help)
		_ = menus.perform(.page(1))
		#expect(menus.current?.page == 1)
		_ = menus.perform(.back)
		menus.open(.help)
		#expect(menus.current?.page == 0)
	}

	@Test func newGameAndScenarioReload() {
		defer { game = Game(hq: .new(country: .ned), tac: .empty) }
		var menus = MenuController(finished: true)
		menus.open(.newGame)
		let newGame = menus.perform(.newGame(.ned))
		let inHQ = game.tac.isFinished
		#expect(newGame == .reload)
		#expect(inHQ)
		menus = MenuController(finished: inHQ)
		menus.open(.scenario(nil))
		let start = menus.perform(.startScenario)
		let finished = game.tac.isFinished
		#expect(start == .reload)
		#expect(!finished)
		menus = MenuController(finished: finished)
		#expect(menus.current == nil)
		#expect(menus.draft == nil)
	}

	@Test func battleResultsReturnToHQ() {
		var menus = MenuController(finished: false)
		menus.showResults(abandoned: false)
		guard case .results(abandoned: false) = menus.current?.screen else {
			Issue.record("Expected battle results")
			return
		}
		_ = menus.perform(.back)
		guard case .hq = menus.current?.screen else {
			Issue.record("Expected HQ")
			return
		}
		_ = menus.perform(.close)
		#expect(menus.current == nil)
	}

	@Test func confirmationsAndResults() {
		var menus = MenuController(finished: false)
		menus.open(.battle)
		menus.open(.confirmation(.tactical(.abandon)))
		_ = menus.perform(.back)
		guard case .battle = menus.current?.screen else {
			Issue.record("Expected battle menu")
			return
		}
		menus.open(.confirmation(.tactical(.abandon)))
		let effect = menus.perform(.tactical(.abandon))
		#expect(effect == .tactical(.abandon))
		guard case .results(abandoned: true) = menus.current?.screen else {
			Issue.record("Expected results")
			return
		}
		_ = menus.perform(.back)
		menus.open(.confirmation(.open(.newGame)))
		_ = menus.perform(.open(.newGame))
		_ = menus.perform(.back)
		guard case .hq = menus.current?.screen else {
			Issue.record("Expected HQ")
			return
		}
	}
}
