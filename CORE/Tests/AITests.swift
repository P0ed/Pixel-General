import Testing
@testable import CORE

struct AITests {
	@Test(arguments: [12, 72, 851, 147, 320, 421, 555, 888, 889, 890])
	func skirmish(seed: Int) {
		let races: [Race] = switch seed {
		case 889: [.orc, .troll, .orc, .troll]
		case 890: [.human, .elf, .orc, .troll]
		default: [.human, .elf, .human, .elf]
		}
		var players = [
			Player(id: .one, race: races[0]), Player(id: .two, race: races[1]),
			Player(id: .three, race: races[2], team: seed == 851 ? .red : .green),
			Player(id: .four, race: races[3], team: seed == 851 ? .blue : .gold)
		]
		if seed == 12 || seed == 320 || seed == 889 { players.removeLast(2) }
		if seed == 72 { players.removeLast() }
		let density = switch seed {
		case 147: 1
		case 320, 421, 555, 888: 3
		default: 0
		}
		let setup = Scenario(players: players, cityLevel: density, seed: seed, symmetry: seed == 851)
		var sim = setup.makeSim()
		var plan = AI.Plan()
		var actions = 0, rears = 0, purchases = Set<UnitModel>()
		while !sim.isFinished && sim.day <= 180 {
			let action = sim.run(ai: &plan)
			if case .attack(let a,let b) = action, sim.preview(src: a, dst: b)?.direction == .rear { rears += 1 }
			if case .purchase(let model, _) = action { purchases.insert(model) }
			let events = sim.reduce(action)
			if action == .end { actions = 0 }
			else if events.isEmpty || actions > 200 {
				Issue.record("Stalled AI at \(action) on turn \(sim.turn)")
				return
			}
			actions += 1
		}
		let captures = sim.statistics.reduce(into: UInt32(0)) { $0 += $1.cityTilesTaken }
		print("Seed \(seed) day \(sim.day) winner \(String(describing: sim.winner)) captures \(captures) models recruited \(purchases.count) rear attacks \(rears)")
		#expect(sim.winner != nil && sim.isFinished)
		#expect(!purchases.isEmpty && captures > 0 && rears > 0)
	}
}

extension AITests {
	@Test func attacksFromRear() {
		var sim = battlefield([(.bladedancer, .one, XY(12,10)), (.warden, .two, XY(10,10))])
		sim.units[1].facing = .east
		let ai = AI.heuristic
		guard case .move(let id, let xy) = ai(sim) else {
			Issue.record("Expected an approach before striking")
			return
		}
		_ = sim.reduce(.move(id,xy))
		#expect(sim.preview(src: id, dst: 1.uid)?.direction == .rear)
	}

	@Test func rangedSkirmishing() {
		var sim = battlefield([(.archer,.one,XY(10,10)), (.spearman,.two,XY(12,10))])
		let ai = AI.heuristic
		let first = ai(sim)
		#expect(first == .attack(0.uid,1.uid))
		_ = sim.reduce(.attack(0.uid,1.uid))
		guard case .move(_, let xy) = ai(sim) else {
			Issue.record("Expected a withdrawal after shooting")
			return
		}
		#expect(xy.stepDistance(to: sim.position[1]) >= 6)
	}
}
