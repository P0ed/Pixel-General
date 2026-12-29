import Testing
@testable import CORE

struct CombatTests {
	let a = XY(10,10), b = XY(11,10)

	@Test func modifiers() {
		let table = [
			[0,1,0,-1], [1,1,0,-2], [-1,0,1,2], [2,1,-1,-3], [2,0,-1,-3], [1,1,0,-1],
			[2,1,0,0], [1,2,0,-1], [0,0,2,2], [-1,0,1,2], [0,0,0,0], [0,1,1,-1]
		]
		for (i, w) in Weapon.allCases.enumerated() {
			for (j, armor) in Armor.allCases.enumerated() {
				#expect(w.modifier(against: armor) == table[i][j])
			}
		}
		let directions: [AttackDirection] = [.front, .front, .side, .side, .rear, .side, .side, .front]
		for (i, f) in Facing.allCases.enumerated() {
			for j in 0..<8 { #expect(f.direction(from: XY.zero.n8[j]) == directions[(8 + j - i*2)%8]) }
		}
		#expect(Facing.north.toward(XY(-1,1)) == .north)
		#expect(Facing.south.toward(XY(-1,1)) == .west)
		#expect(abs(Duel(atk: 8, def: 8).expected(hp: 15) - 3.5) < 0.00001)
		#expect(abs(Duel(atk: 5, def: 8).expected(hp: 15) - 2) < 0.00001)
	}

	@Test func actionOrder() {
		var sim = battlefield([(.knight,.one,a), (.warden,.two,b)])
		_ = sim.reduce(.move(0.uid, XY(10,11)))
		#expect(sim.canFace(0.uid) && sim.units[0].facing == .north)
		_ = sim.reduce(.face(0.uid,.south))
		_ = sim.reduce(.attack(0.uid,1.uid))
		#expect(!sim.canFace(0.uid) && sim.units[0].facing == .south)
		_ = sim.reduce(.end)
		_ = sim.reduce(.end)
		#expect(sim.canFace(0.uid) == true)
		_ = sim.reduce(.attack(0.uid,1.uid))
		#expect(!sim.canFace(0.uid) && sim.canMove(unit: 0.uid))
		_ = sim.reduce(.move(0.uid,a))
		#expect(sim.canFace(0.uid) && !sim.units[0].hasActions)
		_ = sim.reduce(.face(0.uid,.west))
		#expect(sim.units[0].facing == .west)
	}

	@Test func engagedBowAndRejections() {
		var sim = battlefield([(.archer,.one,a), (.archer,.two,b), (.warden,.two,XY(12,10)), (.warden,.two,XY(14,10))])
		sim.units[1].facing = .west
		let before = encode(sim)
		let result = sim.preview(src: 0.uid, dst: 1.uid)
		#expect(result?.meleePenalty == -3 && result?.retaliationMeleePenalty == -3)
		#expect(result == sim.preview(src: 0.uid, dst: 1.uid))
		for action in [Action.attack(0.uid,2.uid), .attack(0.uid,3.uid), .move(0.uid,b),
			.face(1.uid,.east), .rest(0.uid), .attack(.none,0.uid), .move(0.uid,XY(-1,0))] {
			let events = sim.reduce(action)
			#expect(events.isEmpty)
		}
		let unchanged = before == encode(sim)
		#expect(unchanged)
		_ = sim.reduce(.move(0.uid,XY(10,11)))
		#expect(sim.canAttack(src: 0.uid, dst: 2.uid) == false)
	}

	@Test func rearAndFirstStrike() {
		var sim = battlefield([(.bladedancer,.one,XY(10,11)), (.bladedancer,.two,b)])
		sim.units[1].facing = .east
		sim.units[1].lvl = 4
		let rear = sim.preview(src: 0.uid, dst: 1.uid)
		#expect(rear?.direction == .rear && rear?.retaliation == 0 && rear?.firstStrikeProbability == 0)
		sim.units[0].model = .pyromancer
		sim.units[0].hp = 1
		let side = sim.preview(src: 0.uid, dst: 1.uid)
		#expect(side?.direction == .side && side?.firstStrikeProbability == 1)
		let events = sim.reduce(.attack(0.uid,1.uid))
		#expect(sim.units[0].hp == 0 && sim.units[1].hp == 15)
		#expect(events.count == 3)
		#expect(sim.statistics[1].unitsKilled == 1)
	}

	@Test func supportAndFog() {
		var sim = battlefield([(.pyromancer,.one,a), (.spearman,.two,b), (.longbowman,.two,XY(12,10))])
		sim.units[0].hp = 1
		sim.units[1].facing = .east
		sim.vision[0][XY(12,10)] = false
		#expect(sim.preview(src: 0.uid, dst: 1.uid)?.supporter == UID.none)
		sim.refreshVision()
		#expect(sim.preview(src: 0.uid, dst: 1.uid)?.supporter == 2.uid)
		let supporter = sim.units[2]
		let events = sim.reduce(.attack(0.uid,1.uid))
		#expect(events.count == 3 && !sim.units[0].alive && sim.units[1].hp == 15)
		#expect(sim.units[2].untouched && sim.units[2].facing == supporter.facing)
	}

	@Test func headhunterSupport() {
		var sim = battlefield([(.grunt,.one,a), (.spearguard,.two,b), (.headhunter,.two,XY(12,10))])
		sim.units[1].facing = .east
		let forecast = sim.preview(src: 0.uid, dst: 1.uid)
		#expect(forecast?.supporter == 2.uid)
		let events = sim.reduce(.attack(0.uid,1.uid))
		let supporters = events.compactMap { event -> UID? in
			if case .support(let id) = event { return id }
			return nil
		}
		#expect(supporters == [2.uid])
	}

	@Test func retreat() {
		var sim = battlefield([(.spearman,.one,a), (.knight,.two,b)])
		sim.units[1].mp = 0
		let unit = sim.units[1]
		var events: [Event] = []
		sim.retreat(unit: 1.uid, from: a, into: &events)
		#expect(sim.position[1] == XY(12,10) && sim.units[1] == unit)
		for xy in sim.position[1].n8 { sim.map[xy] = .mountain }
		sim.retreat(unit: 1.uid, from: a, into: &events)
		#expect(events.count == 1 && sim.position[1] == XY(12,10))
	}
}

extension CombatTests {
	@Test func surpriseAndWithdrawal() {
		var sim = battlefield([(.spearman,.one,a), (.spearman,.two,XY(13,10))])
		sim.units[1].facing = .west
		#expect(sim.preview(src: 0.uid, dst: 1.uid) == nil)
		let events = sim.reduce(.move(0.uid, XY(13,10)))
		#expect(sim.position[0] == XY(12,10) && sim.units[0].facingLocked)
		#expect(events.contains { if case .firstStrike = $0 { true } else { false } })
		#expect(!sim.units[0].hasActions && sim.units[1].untouched)

		var bows = battlefield([(.archer,.one,a), (.warden,.two,b), (.spearman,.one,XY(12,11))])
		_ = bows.reduce(.move(0.uid, XY(9,10)))
		let forecast = bows.preview(src: 0.uid, dst: 1.uid)
		#expect(forecast?.direction == .ranged && forecast?.meleePenalty == 0)
		#expect(forecast?.retaliation == 0 && forecast?.firstStrikeProbability == 0)
	}

	@Test func initiativeAndWeaponTraits() {
		var sim = battlefield([(.spearman,.one,a), (.knight,.two,b)])
		sim.units[1].facing = .west
		let spear = sim.preview(src: 0.uid, dst: 1.uid)
		#expect(abs((spear?.damage ?? 0) - Duel(atk: 9, def: 10).expected(hp: 15, limit: 15)) < 0.00001)
		sim.units[1].model = .swordsman
		let shield = sim.preview(src: 0.uid, dst: 1.uid)
		#expect(abs((shield?.damage ?? 0) - Duel(atk: 7, def: 10).expected(hp: 15, limit: 15)) < 0.00001)
		sim.units[1].model = .bladedancer
		#expect(sim.preview(src: 0.uid, dst: 1.uid)?.firstStrikeProbability == 10.0/16)
		sim.units[1].facing = .east
		#expect(sim.preview(src: 0.uid, dst: 1.uid)?.firstStrikeProbability == 0)
	}

	@Test func repeatedSupportAndOrder() {
		var sim = battlefield([
			(.knight,.one,a), (.knight,.one,XY(10,11)), (.knight,.two,b),
			(.archer,.two,XY(12,10)), (.longbowman,.two,XY(12,11))
		])
		sim.units[2].facing = .west
		for attacker in [0.uid, 1.uid] {
			let forecast = sim.preview(src: attacker, dst: 2.uid)
			#expect(forecast?.supporter == 3.uid)
			let events = sim.reduce(.attack(attacker,2.uid))
			let shots = events.compactMap { event -> UID? in
				if case .fire(let id, _, _, _) = event { return id }
				return nil
			}
			#expect(shots.first == 3.uid && sim.units[3].untouched)
		}
	}

	@Test func movementPreservesRevealedFog() {
		let start = XY(10,10), destination = XY(16,10), offPath = XY(13,12)
		var sim = battlefield([(.knight,.one,start), (.warden,.two,XY(30,30))])
		let path = sim.moves(for: 0.uid).path(to: destination)
		#expect(path.count == 7)
		guard path.count == 7 else { return }
		#expect(sim.vision[0][start])
		#expect(!sim.vision[0][destination] && !sim.vision[0][XY(13,10)] && !sim.vision[0][offPath])

		_ = sim.reduce(.move(0.uid, destination))

		#expect(sim.position[0] == destination)
		for i in 0..<path.count {
			#expect(sim.vision[0][path.path[i]], "Route tile \(i) stays visible during movement")
		}
		#expect(sim.vision[0][XY(8,10)] && sim.vision[0][offPath])
		let purchase = sim.reduce(.purchase(.spearman, at: XY(1,1)))
		#expect(purchase.count == 1)
		#expect(sim.vision[0][start] && sim.vision[0][XY(13,10)] && sim.vision[0][offPath])
		_ = sim.reduce(.end)
		#expect(!sim.vision[0][start] && !sim.vision[0][XY(8,10)])
		#expect(!sim.vision[0][XY(13,10)] && !sim.vision[0][offPath] && sim.vision[0][destination])
	}

	@Test func interruptedMovementPreservesRevealedFog() {
		let start = XY(10,10), enemy = XY(16,10)
		var sim = battlefield([(.knight,.one,start), (.spearman,.two,enemy)])
		sim.units[1].hp = 1
		#expect(!sim.vision[0][enemy])

		_ = sim.reduce(.move(0.uid, enemy))

		#expect(sim.position[0] == XY(15,10))
		for x in 10...15 { #expect(sim.vision[0][XY(x,10)]) }
		#expect(sim.vision[0][XY(8,10)] && sim.vision[0][XY(12,12)])
	}

	@Test func movementCosts() {
		let foot = Unit(model: .spearman, owner: .one)
		let horse = Unit(model: .knight, owner: .one)
		let stag = Unit(model: .stagRider, owner: .one)
		let costs: [(Terrain, UInt8, UInt8, Int)] = [
			(.roadWE,1,1,-1), (.field,1,1,0), (.forest,2,3,2), (.hill,2,2,1),
			(.mountain,3,16,3), (.river,3,5,-2), (.bridgeSN,1,1,-2), (.city,1,1,3)
		]
		for (tile, f, m, d) in costs {
			#expect(tile.moveCost(foot) == f && tile.moveCost(horse) == m && tile.defense == d)
		}
		#expect(Terrain.forest.moveCost(stag) == 1)
		let sim = battlefield([(.knight,.one,a), (.warden,.two,b)])
		let moves = sim.moves(for: 0.uid)
		let route = moves.route(to: XY(9,9))
		#expect(route.count == 2)
	}
}
