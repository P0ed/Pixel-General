import Testing
@testable import COR

struct LegalityTests {
	@Test func saleClearsSlotAndPaysOnce() {
		var hq = HQState.new(country: .ned)
		let expected = hq.player.prestige + hq.units[0].stats.cost / 2
		hq.reduce(.sell(0))
		hq.reduce(.sell(0))
		hq.reduce(.sell(16))
		#expect(hq.units[0] == .empty)
		#expect(hq.player.prestige == expected)
	}

	private func unit(_ model: UnitModel, _ country: Country = .ned) -> Unit {
		modifying(Unit(model: model, country: country)) { $0.reset() }
	}

	@Test func illegalActorsAndTargets() {
		var sim = TACState.xs
		let truck = sim.spawn(unit(.manKat1), at: XY(1, 1))
		let passenger = sim.spawn(unit(.jaeger), at: XY(1, 2))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		let dead = sim.spawn(unit(.jaeger), at: XY(0, 1))
		sim.units[dead].hp = 0
		sim.refreshVision()
		#expect(!sim.reduce(.embark(passenger, truck)).isEmpty)
		for id in [UID.none, 191.uid, dead, passenger, enemy] {
			let xy = XY(1, 2)
			for action in [Action.attack(id, enemy), .move(id, xy), .resupply(id),
			               .embark(id, truck), .embark(truck, id), .disembark(id, xy), .attack(truck, id)] {
				let events = sim.reduce(action)
				#expect(events.isEmpty)
			}
		}
	}

	@Test func noRetaliationOnEitherSide() {
		var sim = TACState.xs
		let a = sim.spawn(unit(.p1sun), at: XY(1, 1))
		let b = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		#expect((sim.unitCanHit(b, a)) == true)
		#expect((!sim.canRetaliate(defender: b, attacker: a, ranged: false)) == true)
		#expect((!sim.canRetaliate(defender: a, attacker: b, ranged: false)) == true)
		sim.refreshVision()
		_ = sim.reduce(.attack(a, b))
		#expect(sim.units[b].fullAmmo)
	}
}

extension LegalityTests {
	@Test func movementEventsFollowTransport() {
		var sim = TACState.xs
		let truck = sim.spawn(unit(.manKat1), at: XY(1, 1))
		let passenger = sim.spawn(unit(.jaeger), at: XY(1, 2))
		sim.refreshVision()
		_ = sim.reduce(.embark(passenger, truck))
		let events = sim.reduce(.move(truck, XY(3, 1)))
		guard events.count == 2, case .move(let first, let path) = events[0],
		      case .move(let second, let cargoPath) = events[1] else {
			Issue.record("Missing movement events")
			return
		}
		#expect(first == truck)
		#expect(second == passenger)
		#expect(Array(path) == [XY(1, 1), XY(2, 1), XY(3, 1)])
		#expect(Array(cargoPath) == Array(path))
	}

	@Test func surpriseCombatAfterMove() {
		var sim = TACState.xs
		let src = sim.spawn(unit(.leo2a4), at: XY(5, 5))
		let dst = sim.spawn(unit(.riflemen, .usa), at: XY(7, 5))
		sim.units[dst].hp = 1
		sim.vision[0] = .empty
		let events = sim.reduce(.move(src, XY(7, 5)))
		#expect(sim.position[src] == XY(6, 5))
		#expect(events.contains { if case .fire = $0 { true } else { false } })
	}
}
