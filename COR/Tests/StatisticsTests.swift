import Testing
@testable import COR

struct StatisticsTests {

	private func unit(_ model: UnitModel, _ country: Country, hp: UInt8 = 15) -> Unit {
		modifying(Unit(model: model, country: country)) {
			$0.reset()
			$0.hp = hp
		}
	}

	@Test(arguments: [(Terrain.city, UnitModel.ksk, false), (.city, .jaeger, true),
	                  (.airfield, .nh90, false), (.port, .type45, true)])
	func purchasesCountOnlySuccessfulOrders(terrain: Terrain, model: UnitModel, aux: Bool) throws {
		var sim = TACState.xs
		let city = XY(0, 0)
		sim.map[city] = terrain
		sim.player.baseLevel = 1
		let cost = UnitStats.table[Int(model.rawValue)].cost
		let order = Action.purchase(model, at: city, aux: aux)
		let events = sim.reduce(order)
		#expect(events.count == 1)
		guard case .spawn(let id) = events.first else {
			Issue.record("Expected a spawn event")
			return
		}
		let bought = sim.units[id]
		#expect(sim.unitsMap[city] == id)
		#expect(bought.model == model && bought.country == .ned)
		#expect(bought[.aux] == aux)
		#expect(bought.lvl == (model == .ksk ? 3 : 1))
		#expect(bought.fullHP && bought.fullAmmo && !bought.hasActions)
		let repeated = sim.reduce(order)
		#expect(repeated.isEmpty)
		#expect(sim.player.prestige == .poor - cost)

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

	@Test func statisticsSurviveSaveAndResetForNewBattle() {
		var sim = TACState.xs
		_ = sim.reduce(.purchase(.manKat1, at: .zero))
		_ = sim.reduce(.end)
		_ = sim.reduce(.end)
		guard let saved: TACState = decode(encode(sim)) else {
			Issue.record("Could not reload battle")
			return
		}
		let next = TACState(new: Scenario(
			players: sim.players.map { _, player in player },
			units: .base(.ned) + .base(.usa)
		))
		for i in sim.players.indices {
			#expect(saved.statistics[i] == sim.statistics[i])
			#expect(next.statistics[i] == Statistics())
		}
	}
}
