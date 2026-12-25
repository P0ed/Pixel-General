import Testing
@testable import COR

struct LegalityTests {
	private func unit(_ model: UnitModel, _ country: Country = .ned) -> Unit {
		modifying(Unit(model: model, country: country)) { $0.reset() }
	}

	private func expectRejected(_ actions: [Action], in state: inout TACState) {
		let before = encode(state)
		for action in actions {
			let events = state.reduce(action)
			#expect(events.isEmpty, "\(action)")
			let unchanged = encode(state) == before
			#expect(unchanged, "\(action) changed the battle")
		}
	}

	@Test func saleClearsSlotAndPaysOnce() {
		var hq = HQState.new(country: .ned)
		let expected = hq.player.prestige + hq.units[0].stats.cost / 2
		hq.reduce(.sell(0))
		#expect(hq.units[0] == .empty)
		hq.reduce(.sell(0))
		#expect(hq.player.prestige == expected)
	}

	@Test func invalidRosterSlotsAndOffers() {
		var hq = HQState.new(country: .ned)
		let before = encode(hq)
		for index in [-1, 16] {
			hq.reduce(.sell(index))
			hq.reduce(.upgrade(index, .pioneers))
			hq.reduce(.swap(0, index))
			hq.reduce(.swap(index, 0))
			hq.reduce(.purchase(.jaeger, slot: index))
		}
		hq.reduce(.purchase(.jaeger, slot: 0))
		for model in [UnitModel.none, .m35, .strf90, .type45] {
			hq.reduce(.purchase(model, slot: 15))
		}
		hq.reduce(.upgrade(0, .p1sun))
		let unchanged = encode(hq) == before
		#expect(unchanged)
	}

	@Test func rosterPurchasesAndUpgrades() {
		var hq = HQState.new(country: .ned)
		hq.player.prestige = 269
		hq.reduce(.purchase(.ksk, slot: 15))
		#expect(hq.units[15] == .empty)
		#expect(hq.player.prestige == 269)

		hq.player.prestige = 270
		hq.reduce(.purchase(.ksk, slot: 15))
		#expect(hq.units[15] == unit(.ksk).veteran)
		#expect(hq.player.prestige == 0)

		hq.units[0].exp = 25
		hq.units[0].skills = .leadership
		hq.player.prestige = 300
		hq.reduce(.upgrade(0, .ksk))
		#expect(hq.units[0].model == .ksk)
		#expect(hq.units[0].exp == 25)
		#expect(hq.units[0].skills == .leadership)
		#expect(hq.player.prestige == 30)
	}

	@Test func unavailableTacticalOrders() {
		var sim = TACState.xs
		let buy = Action.purchase(.jaeger, at: .zero)
		expectRejected([
			.purchase(.none, at: .zero), .purchase(.m35, at: .zero), .purchase(.kf41, at: .zero),
			.purchase(.nh90, at: .zero), .purchase(.type45, at: .zero, aux: true),
			.purchase(.jaeger, at: XY(-1, 0)), .purchase(.jaeger, at: XY(2, 1)),
			.purchase(.jaeger, at: XY(3, 3)),
		], in: &sim)
		sim.map[.zero] = .airfield
		expectRejected([buy, .purchase(.type45, at: .zero, aux: true)], in: &sim)
		sim.map[.zero] = .port
		expectRejected([.purchase(.type45, at: .zero), .purchase(.jaeger, at: .zero, aux: true)], in: &sim)
		sim.map[.zero] = .city
		sim.player.prestige = 119
		expectRejected([buy], in: &sim)
		sim.player.prestige = .poor
		sim.spawn(unit(.riflemen, .usa), at: XY(1, 0))
		expectRejected([buy], in: &sim)
	}

	@Test func purchaseLimitsAndDeadSlotReuse() {
		var sim = TACState.xs
		let core = Action.purchase(.jaeger, at: .zero)
		let aux = Action.purchase(.jaeger, at: .zero, aux: true)
		for i in 0..<16 { sim.spawn(unit(.jaeger), at: XY(i, 5)) }
		expectRejected([core], in: &sim)
		#expect(!sim.shopUnits(at: .zero, aux: true).isEmpty)
		for i in 0..<32 { sim.spawn(unit(.jaeger).aux, at: XY(i, 6)) }
		expectRejected([core, aux], in: &sim)

		sim = .xs
		for i in 0..<192 { sim.spawn(unit(.riflemen, .usa), at: XY(i % 64, 5 + i / 64)) }
		expectRejected([core, aux], in: &sim)
		sim.vacate(7.uid)
		sim.units[7].hp = 0
		let events = sim.reduce(core)
		#expect(events.count == 1)
		#expect(sim.unitsMap[.zero] == 7.uid)
		#expect(sim.units[7].model == .jaeger)
	}

	@Test func invalidUnitIDs() {
		var sim = TACState.xs
		let actor = sim.spawn(unit(.jaeger), at: XY(1, 1))
		let truck = sim.spawn(unit(.manKat1), at: XY(1, 2))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		sim.refreshVision()
		for id in [sim.units.count.uid, 191.uid, 192.uid, UID.none] {
			expectRejected([
				.attack(id, enemy), .attack(actor, id), .move(id, XY(0, 1)), .resupply(id),
				.embark(id, truck), .embark(actor, id), .disembark(id, XY(2, 2)),
			], in: &sim)
			let moves = sim.moves(for: id).setXY
			#expect(moves == .empty)
		}
	}

	@Test func finishedBattlesRejectActions() {
		var sim = TACState.xs
		let actor = sim.spawn(unit(.jaeger), at: XY(1, 1))
		let truck = sim.spawn(unit(.manKat1), at: XY(1, 2))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		sim.refreshVision()
		sim.isFinished = true
		expectRejected([
			.attack(actor, enemy), .move(actor, XY(0, 1)), .resupply(actor), .embark(actor, truck),
			.purchase(.jaeger, at: .zero), .end,
		], in: &sim)
	}

	@Test func onlyAvailableDeployedUnitsCanAct() {
		var sim = TACState.xs
		let actor = sim.spawn(unit(.jaeger), at: XY(1, 1))
		let truck = sim.spawn(unit(.manKat1), at: XY(1, 2))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		sim.refreshVision()
		let actions: [Action] = [.move(actor, XY(0, 1)), .attack(actor, enemy), .resupply(actor), .embark(actor, truck)]
		expectRejected([.attack(enemy, actor), .move(enemy, XY(2, 2)), .resupply(enemy), .attack(actor, truck)], in: &sim)
		sim.vision[0][sim.position[enemy]] = false
		expectRejected([.attack(actor, enemy)], in: &sim)
		sim.refreshVision()
		sim.units[enemy].hp = 0
		sim.units[truck].hp = 0
		expectRejected([.attack(actor, enemy), .embark(actor, truck)], in: &sim)
		sim.units[truck].reset()
		sim.units[enemy].reset()
		sim.units[actor].ap = 0
		sim.units[actor].mp = 0
		expectRejected(actions, in: &sim)
		sim.units[actor].reset()
		sim.units[actor].hp = 0
		expectRejected(actions, in: &sim)
		sim.units[actor].reset()
		sim.vacate(actor)
		expectRejected(actions, in: &sim)
	}

	@Test func passengerCannotActOrBeTargetedUntilDisembarkation() {
		var sim = TACState.xs
		let truck = sim.spawn(unit(.manKat1), at: XY(1, 1))
		let passenger = sim.spawn(unit(.jaeger), at: XY(1, 2))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		sim.refreshVision()
		let embark = sim.reduce(.embark(passenger, truck))
		#expect(embark.count == 1)
		let tile = XY(1, 2)
		expectRejected([
			.attack(passenger, enemy), .move(passenger, tile), .resupply(passenger), .disembark(passenger, tile),
		], in: &sim)
		sim.turn = 1
		expectRejected([.attack(enemy, passenger), .disembark(truck, tile)], in: &sim)
		sim.turn = 0
		sim.units[truck].hp = 0
		expectRejected([.disembark(truck, tile)], in: &sim)
		sim.units[truck].reset()
		sim.cargo[truck] = 192.uid
		expectRejected([.disembark(truck, tile)], in: &sim)
		sim.cargo[truck] = passenger
		sim.units[passenger].hp = 0
		expectRejected([.disembark(truck, tile)], in: &sim)
		sim.units[passenger].reset()
		let disembark = sim.reduce(.disembark(truck, tile))
		#expect(disembark.count == 1)
		#expect(sim.unitsMap[tile] == passenger)
	}

	@Test func deadArtilleryCannotProvideSupport() {
		var sim = TACState.xs
		let attacker = sim.spawn(unit(.jaeger), at: XY(1, 1))
		let defender = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		let artillery = sim.spawn(unit(.m198, .usa), at: XY(3, 1))
		let support = sim.defensiveSupport(defender: defender, attacker: attacker)
		#expect(support == artillery)
		sim.units[artillery].hp = 0
		let after = sim.defensiveSupport(defender: defender, attacker: attacker)
		#expect(after == .none)
	}

	@Test func retaliationRequiresReachAndArtilleryForRangedAttacks() {
		var sim = TACState.xs
		let src = sim.spawn(unit(.fh70), at: XY(1, 1))
		let infantry = sim.spawn(unit(.riflemen, .usa), at: XY(2, 1))
		let artillery = sim.spawn(unit(.m198, .usa), at: XY(3, 1))
		let close = sim.canRetaliate(defender: infantry, attacker: src, ranged: false)
		let ranged = sim.canRetaliate(defender: infantry, attacker: src, ranged: true)
		let counterBattery = sim.canRetaliate(defender: artillery, attacker: src, ranged: true)
		#expect(close)
		#expect(!ranged)
		#expect(counterBattery)
		sim.place(artillery, at: XY(15, 1))
		let tooFar = sim.canRetaliate(defender: artillery, attacker: src, ranged: true)
		#expect(!tooFar)
	}

	@Test(arguments: [true, false])
	func noRetaliationOnEitherSide(specialAttacker: Bool) {
		var sim = TACState.xs
		let src = sim.spawn(unit(specialAttacker ? .p1sun : .jaeger), at: XY(1, 1))
		let dst = sim.spawn(unit(specialAttacker ? .riflemen : .alliedFPV, .usa), at: XY(2, 1))
		sim.refreshVision()
		let inRange = sim.unitCanHit(dst, src)
		#expect(inRange)
		let events = sim.reduce(.attack(src, dst))
		let shooters = events.compactMap { event -> UID? in
			if case .fire(let id, _, _, _) = event { return id }
			return nil
		}
		#expect(shooters == [src])
	}

	@Test func surpriseCombatAfterMove() {
		var sim = TACState.xs
		let actor = sim.spawn(unit(.leo2a4), at: XY(5, 5))
		let enemy = sim.spawn(unit(.riflemen, .usa), at: XY(7, 5))
		sim.units[actor].ap = 0
		sim.units[enemy].hp = 1
		sim.vision[0] = .empty
		let events = sim.reduce(.move(actor, XY(7, 5)))
		#expect(sim.position[actor] == XY(6, 5))
		#expect(events.contains { if case .fire = $0 { true } else { false } })
	}
}
