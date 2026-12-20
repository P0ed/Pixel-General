import Testing
@testable import COR

struct StatisticsTests {

	private func unit(_ model: UnitModel, _ country: Country, hp: UInt8 = 15) -> Unit {
		modifying(Unit(model: model, country: country)) {
			$0.reset()
			$0.hp = hp
		}
	}

	@Test(arguments: [false, true])
	func purchasesCountOnlySuccessfulOrders(aux: Bool) {
		var sim = TACState.xs
		let city = XY(0, 0)
		let cost = sim.shopUnits(at: city, aux: aux)[0].stats.cost
		_ = sim.reduce(.purchase(.manKat1, at: city, aux: aux))
		_ = sim.reduce(.purchase(.manKat1, at: city, aux: aux))

		#expect(sim.statistics[0] == Statistics(unitsBuilt: 1, prestigeSpent: UInt32(cost)))
		#expect(sim.statistics[1] == Statistics())
	}

	@Test func retaliationCreditsTheDefender() {
		var sim = TACState.xs
		let src = sim.spawn(unit(.jaeger, .ned, hp: 1), at: XY(1, 1))
		let dst = sim.spawn(unit(.m1A2, .usa), at: XY(2, 1))
		sim.refreshVision()
		_ = sim.reduce(.attack(src, dst))

		#expect(!sim.units[src].alive)
		#expect(sim.statistics[0] == Statistics(unitsLost: 1))
		#expect(sim.statistics[1] == Statistics(
			unitsKilled: 1, prestigeEarned: UInt32(sim.units[src].stats.cost / 16)
		))
	}

	@Test(arguments: [false, true])
	func cargoLossCountsSeparatelyWithoutExtraReward(transportDies: Bool) {
		var sim = TACState.xs
		let truck = sim.spawn(unit(.manKat1, .ned, hp: transportDies ? 1 : 15), at: XY(1, 1))
		let cargo = sim.spawn(unit(.jaeger, .ned, hp: transportDies ? 15 : 1), at: XY(1, 2))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		_ = sim.reduce(.embark(cargo, truck))
		var events: [Event] = []
		sim.fire(src: enemy, dst: truck, defMod: 0, into: &events)

		let deaths: UInt32 = transportDies ? 2 : 1
		let reward = transportDies ? UInt32(sim.units[truck].stats.cost / 16) : 0
		#expect(!sim.units[cargo].alive)
		#expect(sim.units[truck].alive == !transportDies)
		#expect(sim.statistics[0] == Statistics(unitsLost: deaths))
		#expect(sim.statistics[1] == Statistics(unitsKilled: deaths, prestigeEarned: reward))
	}

	@Test func cityChangesCountOncePerOccupation() {
		var sim = TACState.xs
		let city = XY(6, 6)
		sim.map[city] = .city
		sim.control[city] = .usa
		sim.indexSettlements()
		let occupier = sim.spawn(unit(.jaeger, .ned), at: city)
		_ = sim.reduce(.end)
		_ = sim.reduce(.end)
		#expect(sim.statistics[0] == Statistics(cityTilesTaken: 1, prestigeEarned: 48))
		#expect(sim.statistics[1] == Statistics(prestigeEarned: 24))

		sim.place(occupier, at: XY(5, 6))
		sim.spawn(unit(.riflemen, .usa), at: city)
		_ = sim.reduce(.end)
		#expect(sim.statistics[0].cityTilesTaken == 1)
		#expect(sim.statistics[1].cityTilesTaken == 1)
	}

	@Test func prestigeCountsOnlyActualChanges() {
		var sim = TACState.xs
		let id = sim.spawn(unit(.jaeger, .ned, hp: 1), at: XY(0, 0))
		sim.player.prestige = 1
		_ = sim.reduce(.resupply(id))
		#expect(sim.player.prestige == 0)
		sim.player.prestige = .max - 3
		_ = sim.reduce(.end)
		#expect(sim.statistics[0] == Statistics(prestigeEarned: 3, prestigeSpent: 1))
	}

	@Test func statisticsSurviveSaveAndResetForNewBattle() throws {
		var sim = TACState.xs
		_ = sim.reduce(.purchase(.manKat1, at: XY(0, 0)))
		_ = sim.reduce(.end)
		_ = sim.reduce(.end)
		let game = Game(hq: .new(country: .ned), tac: sim)
		let saved = try Game(snapshot: game.snapshot())
		let next = TACState(new: Scenario(
			players: game.tac.players.map { _, player in player },
			units: .base(.ned) + .base(.usa)
		))
		for i in game.tac.players.indices {
			#expect(saved.tac.statistics[i] == game.tac.statistics[i])
			#expect(next.statistics[i] == Statistics())
		}
	}
}
