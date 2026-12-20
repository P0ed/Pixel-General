import Foundation
import Testing
@testable import COR

struct GameTests {
	@Test(arguments: [BattleResult.victory(.axis), .abandoned, .draw])
	func completionOnce(_ result: BattleResult) throws {
		var sim = TACState.xs
		if result == .draw {
			sim.map[.zero] = .field
			sim.map[XY(3, 3)] = .field
			sim.indexSettlements()
		} else {
			sim.control[XY(3, 3)] = .ned
		}
		var unit = COR.Unit(model: .jaeger, country: .ned)
		unit.hp = 1
		sim.spawn(unit, at: XY(1, 1))
		sim.spawn(unit.aux, at: XY(2, 1))
		var game = Game(hq: .new(country: .ned), tac: sim)
		let prestige = game.hq.player.prestige
		let events = game.reduce(result == .abandoned ? .abandon : .end)
		guard case .finished(let actual) = events.last else { Issue.record("Missing result"); return }
		#expect(actual == result)
		#expect(game.hq.units[0].fullHP)
		#expect(game.hq.units[1] == .empty)
		for action in [Action.end, .abandon, .resupply(0.uid)] {
			let ignored = game.reduce(action)
			#expect(ignored.isEmpty)
		}
		#expect(game.hq.player.prestige == prestige + (result == .victory(.axis) ? 600 : 0))
		var restored = try Game(snapshot: game.snapshot())
		#expect(restored.tac.result == result)
		let ignored = restored.reduce(.abandon)
		#expect(ignored.isEmpty)
		#expect(restored.hq.player.prestige == game.hq.player.prestige)
	}

	@Test func directCompletion() {
		var sim = TACState.xs
		_ = sim.reduce(.abandon)
		let ignored = sim.reduce(.end)
		#expect(ignored.isEmpty)
		#expect(sim.turn == 0)
	}

	@Test func deterministicContinuation() throws {
		var sim = TACState.xs
		func unit(_ model: UnitModel, _ country: Country) -> COR.Unit {
			modifying(COR.Unit(model: model, country: country)) { $0.reset() }
		}
		let truck = sim.spawn(unit(.manKat1, .ned), at: XY(1, 1))
		let passenger = sim.spawn(unit(.jaeger, .ned), at: XY(1, 2))
		let attacker = sim.spawn(unit(.leo2a4, .ned), at: XY(2, 2))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(2, 3))
		sim.refreshVision()
		sim.vision[0][XY(40, 40)] = true
		_ = sim.reduce(.embark(passenger, truck))
		sim.d20.seed = .max
		var game = Game(hq: .new(country: .ned), tac: sim)
		var restored = try Game(snapshot: game.snapshot())
		#expect(restored.tac.unitsMap[XY(1, 1)] == truck)
		#expect(restored.tac.cargo[truck] == passenger)
		#expect(restored.tac.vision[0] == game.tac.vision[0])
		for action in [Action.attack(attacker, enemy), .disembark(truck, XY(1, 2)), .end, .end] {
			let events = game.reduce(action)
			let replay = restored.reduce(action)
			#expect(events.count == replay.count)
			let expected = try game.snapshot()
			let actual = try restored.snapshot()
			#expect(expected == actual)
		}
	}

	@Test func invalidSnapshots() throws {
		let game = Game(country: .ned)
		let data = try game.snapshot()
		let original = try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
		for (key, value) in ["version": 2, "size": 1, "players": [], "vision": [], "roster": [], "terrain": [255]] as [String: Any] {
			var bad = original
			bad[key] = value
			let data = try PropertyListSerialization.data(fromPropertyList: bad, format: .binary, options: 0)
			do {
				_ = try Game(snapshot: data)
				Issue.record("Accepted invalid \(key)")
			} catch {}
		}
	}
}

extension GameTests {
	@Test func islandCampaignAndCache() throws {
		var game = Game(country: .nor)
		let scenario = Scenario(
			players: [Player(country: .nor), Player(country: .rus, type: .ai)],
			units: [], seed: 7, objective: .survive(.axis, day: 40), mapType: .island
		)
		game.reduce(.sell(0))
		let prestige = game.hq.player.prestige
		game.start(scenario)
		#expect(game.tac.units.count == scenarioRosterCount())
		var ai = AI.Plan()
		_ = game.tac.run(ai: &ai)
		let cached = ai.coast
		let coast = try #require(cached)
		_ = game.reduce(.end)
		_ = game.tac.run(ai: &ai)
		#expect(ai.coast === coast)
		let restored = try Game(snapshot: game.snapshot())
		#expect(restored.tac.objective == scenario.objective)
		let action = restored.tac.run(ai: &ai)
		#expect(ai.coast !== coast)
		var fresh = AI.Plan()
		let expected = game.tac.run(ai: &fresh)
		#expect(action == expected)
		_ = game.reduce(.abandon)
		#expect(game.hq.player.prestige == prestige)
		game.start(scenario)
		_ = game.tac.run(ai: &ai)
		#expect(ai.coast !== coast)
	}

	private func scenarioRosterCount() -> Int {
		[COR.Unit].base(.nor).count - 1 + [COR.Unit].base(.rus).count
			+ [COR.Unit].aux(.nor).count + [COR.Unit].aux(.rus).count + 16
	}

	@Test func invalidSpatialRelationships() throws {
		var sim = TACState.xs
		var unit = COR.Unit(model: .jaeger, country: .ned)
		unit.reset()
		let first = sim.spawn(unit, at: XY(1, 1))
		let second = sim.spawn(unit, at: XY(2, 1))
		sim.cargo[first] = second
		let game = Game(hq: .new(country: .ned), tac: sim)
		let data = try game.snapshot()
		do {
			_ = try Game(snapshot: data)
			Issue.record("Accepted a broken cargo link")
		} catch {}
	}
}
