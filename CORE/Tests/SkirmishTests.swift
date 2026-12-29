import Testing
@testable import CORE

func battlefield(_ models: [(UnitModel, PlayerID, XY)] = [], players: [Player] = Scenario().players) -> TACState {
	var map = BattleMap<Terrain>(zero: .field)
	let cities: [(XY, PlayerID)] = [(XY(1,1), .one), (XY(30,30), .two)]
	for (xy, _) in cities { map[xy] = .city }
	var sim = TACState(map: map, players: players, cities: cities)
	for (model, owner, xy) in models { sim.deploy(.init(model: model, owner: owner), at: xy) }
	sim.refreshVision()
	return sim
}

struct SkirmishTests {
	@Test func generation() {
		for (level, count) in [20, 26, 40, 54].enumerated() {
			let races = Race.allCases
			let scenario = Scenario(players: [
				.init(id: .one, race: races[level]), .init(id: .two, race: races[(level + 1) % races.count], team: .red),
				.init(id: .three, race: races[(level + 2) % races.count]),
				.init(id: .four, race: races[(level + 3) % races.count])
			], cityLevel: level, seed: 137 + level)
			let a = scenario.makeSim()
			let b = scenario.makeSim()
			#expect(a.map.size == 32 && a.map.count == 1024)
			#expect(a.units.count == 64)
			#expect(a.vision[0] == a.vision[1])
			#expect(a.vision[0] != a.vision[3])
			let tiles = a.settlements.reduce(into: 0) { n, _ in n += 1 }
			#expect(tiles == count)
			for xy in a.map.indices {
				if a.map[xy] != b.map[xy] || a.control[xy] != b.control[xy] || a.unitsMap[xy] != b.unitsMap[xy] {
					Issue.record("Nondeterministic tile at \(xy)")
					break
				}
			}
			for footprint in a.map.cityFootprints {
				for xy in footprint { #expect(a.control[xy] == a.control[footprint[0]]) }
			}
			for i in a.units.indices { #expect(a.unitsMap[a.position[i]] == i.uid) }
			for i in a.players.indices {
				let p = a.players[i]
				let army = a.units.compactMapAlive { _, u in u.owner == p.id ? u.model : nil }
				let counts = p.race.models.map { model in army.count { $0 == model } }
				#expect(counts == [4, 4, 4, 2, 2])
			}
		}
	}

	@Test func symmetryAndTeams() {
		var scenario = Scenario(seed: 174, symmetry: true)
		let sim = scenario.makeSim()
		for xy in sim.map.indices {
			let mirror = sim.map[XY(31 - xy.x, xy.y)]
			if !mirror.isRoad { #expect(mirror == sim.map[xy]) }
		}
		scenario.players.append(.init(id: .three, race: .elf))
		#expect(!scenario.symmetric)
		scenario.players[2].team = .red
		scenario.players[1].team = .red
		#expect(!scenario.valid)
	}

	@Test func purchaseCaptureAndElimination() {
		let home = XY(1,1), enemy = XY(30,30)
		var sim = battlefield([(.spearman, .one, XY(29,30)), (.warden, .two, XY(1,2))])
		#expect(sim.shopUnits(at: home).isEmpty)
		sim.place(1.uid, at: XY(18,18))
		#expect(sim.reduce(.purchase(.warden, at: home)).isEmpty)
		_ = sim.reduce(.purchase(.swordsman, at: home))
		let recruit = sim.uidAt(home)
		#expect(sim.player.prestige == 750)
		#expect(!sim.canFace(recruit) && !sim.units[recruit].hasActions)
		#expect(sim.statistics[0].unitsBuilt == 1)
		_ = sim.reduce(.end)
		#expect(sim.players[0].prestige == 774)
		_ = sim.reduce(.end)
		#expect(sim.canFace(recruit) && sim.units[recruit].untouched)
		_ = sim.reduce(.move(0.uid, enemy))
		#expect(sim.control[enemy] == .two)
		_ = sim.reduce(.end)
		#expect(sim.isFinished && sim.winner == .red)
		#expect(sim.control[enemy] == .one && sim.statistics[0].cityTilesTaken == 1)
		#expect(sim.offMap(unit: 1.uid) == true)
	}

	@Test func healing() {
		var sim = battlefield([(.swordsman, .one, XY(1,1)), (.warden, .one, XY(3,3))])
		sim.units[0].hp = 8
		sim.units[0].lvl = 2
		let facing = sim.units[0].facing
		_ = sim.reduce(.rest(0.uid))
		#expect(sim.units[0].hp == 13 && sim.units[0].exp == 17 && sim.player.prestige == 885)
		#expect(sim.units[0].facing == facing && !sim.canFace(0.uid))
		sim.players[0].prestige = 9
		sim.units[1].hp = 7
		_ = sim.reduce(.rest(1.uid))
		#expect(sim.units[1].hp == 9 && sim.player.prestige == 0)
	}
}

extension SkirmishTests {
	@Test func rosters() {
		let models: [[UnitModel]] = [
			[.spearman, .swordsman, .archer, .knight, .pyromancer],
			[.warden, .bladedancer, .longbowman, .stagRider, .windcaller],
			[.grunt, .mauler, .bowhunter, .wolfRider, .shaman],
			[.spearguard, .stalker, .headhunter, .raptorRider, .hexer]
		]
		#expect(Race.allCases == [.human, .elf, .orc, .troll])
		#expect(Race.allCases.map { $0.models } == models)
		#expect(UnitModel.allCases == models.flatMap { $0 })
	}

	@Test func newRaceRecruitment() {
		let cases: [(Race, UnitModel, [UInt16])] = [
			(.orc, .spearguard, [140, 210, 180, 310, 270]),
			(.troll, .grunt, [140, 180, 200, 310, 260])
		]
		for (race, foreign, costs) in cases {
			var sim = battlefield(players: [.init(id: .one, race: race), .init(id: .two, race: .human)])
			let home = XY(1,1)
			let rejected = sim.reduce(.purchase(foreign, at: home))
			#expect(rejected.isEmpty && sim.units.isEmpty && sim.player.prestige == 910)
			for (i, (model, cost)) in zip(race.models, costs).enumerated() {
				sim.players[0].prestige = 1000
				let events = sim.reduce(.purchase(model, at: home))
				let recruit = sim.uidAt(home)
				#expect(events.count == 1 && sim.units[recruit].model == model)
				#expect(sim.player.prestige == 1000 - cost)
				sim.place(recruit, at: XY(10 + i,10))
			}
		}
	}

	@Test func alliedDistrictsAndIncome() {
		let players: [Player] = [
			.init(id: .one, race: .human, incomeMultiplier: 12),
			.init(id: .two, race: .human, team: .red),
			.init(id: .four, race: .elf)
		]
		let a = XY(4,4), b = XY(5,4), c = XY(8,8), d = XY(8,9)
		let cities: [(XY,PlayerID)] = [(a,.one),(b,.two),(c,.four),(d,.four)]
		var map = BattleMap<Terrain>(zero: .field)
		for (xy,_) in cities { map[xy] = .city }
		var sim = TACState(map: map, players: players, cities: cities)
		sim.deploy(.init(model: .archer, owner: .one), at: b)
		sim.deploy(.init(model: .knight, owner: .one), at: c)
		sim.deploy(.init(model: .spearman, owner: .two), at: a)
		sim.refreshVision()
		#expect(sim.reduce(.attack(0.uid,2.uid)).isEmpty)
		_ = sim.reduce(.end)
		#expect(sim.control[b] == .two && sim.control[c] == .one && sim.control[d] == .four)
		#expect(sim.players[0].prestige == 982 && sim.players[1].prestige == 910)
		#expect(sim.statistics[0].cityTilesTaken == 1 && sim.players[2].alive)
	}

	@Test func recruitmentCapAndReuse() {
		var sim = battlefield()
		for i in 0..<48 {
			sim.deploy(.init(model: .spearman, owner: .one), at: XY(i % 24,20 + i / 24))
		}
		#expect(sim.shopUnits(at: XY(1,1)).isEmpty)
		sim.units[12].hp = 0
		sim.unitsMap[XY(12,20)] = .none
		_ = sim.reduce(.purchase(.archer, at: XY(1,1)))
		#expect(sim.units.count == 48 && sim.uidAt(XY(1,1)) == 12.uid)
	}
}
