import COR
import Testing

@MainActor var game = Game(hq: .new(country: .ned), tac: .empty)
@MainActor var settings = Settings()

@MainActor
@Suite(.serialized)
struct MenuControllerTests {
	@Test func inputAndPaging() {
		var menus = MenuController(finished: true)
		menus.open(.scenario)
		for index in 0..<4 {
			#expect(Input(slot: .left(index)).menuSlot == .left(index))
			#expect(Input(slot: .right(index)).menuSlot == .right(index))
		}
		let select = menus.navigate(.tile(XY(1, 0)), count: 24)
		let activate = menus.navigate(.tile(XY(1, 0)), count: 24)
		#expect(select == nil)
		#expect(activate == .right(0))
		_ = menus.navigate(.target(.next), count: 24)
		#expect(menus.current?.cursor == 17)
		_ = menus.navigate(.direction(.down), count: 24)
		#expect(menus.current?.cursor == 21)
		_ = menus.navigate(.target(.prev), count: 24)
		#expect(menus.current?.cursor == 5)
		let back = menus.navigate(.menu, count: 24)
		#expect(back == .left(0))
	}

	@Test func scenarioDraft() {
		var menus = MenuController(finished: true)
		menus.open(.scenario)
		_ = menus.perform(.mapType)
		_ = menus.perform(.density)
		_ = menus.navigate(.direction(.right), count: 24)
		_ = menus.perform(.edit)
		guard case .country(1) = menus.current?.screen else {
			Issue.record("Expected country picker")
			return
		}
		_ = menus.perform(.country(1, .rus))
		#expect(menus.current?.cursor == 1)
		_ = menus.navigate(.target(.next), count: 24)
		_ = menus.perform(.edit)
		_ = menus.navigate(.direction(.down), count: 24)
		_ = menus.perform(.edit)
		guard case .spawn(1) = menus.current?.screen else {
			Issue.record("Expected spawn picker")
			return
		}
		_ = menus.perform(.spawn(1, Scenario.spawnOptions[0]))
		#expect(menus.current?.cursor == 21)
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
		_ = menus.navigate(.direction(.right), count: 16)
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

	@Test func shopSecondPage() throws {
		var menus = MenuController(finished: true)
		menus.open(.shop(.roster(14)))
		let units = game.hq.shop
		_ = menus.navigate(.target(.next), count: units.count)
		let shop = try #require(menus.current)
		let offers = shop.offers(units, for: .roster(14))
		guard case .headquarters(.purchase(let model, let slot)) = offers.purchase else {
			Issue.record("Expected roster purchase")
			return
		}
		#expect(shop.cursor == 16)
		#expect(slot == 14)
		#expect(model == units[16].model)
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
		menus.open(.scenario)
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
