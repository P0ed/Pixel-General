extension TACState {
	func buildPlan(_ ai: inout AI.Plan, signature: UInt64) {
		ai.turn = turn
		ai.country = country
		ai.rosterSignature = signature
		ai.stance = strategicStance
		ai.focusTarget = nil
		ai.role = .init(repeating: .idle)
		ai.target = .init(repeating: .zero)
		ai.movePriority = .init(repeating: 0)
		ai.order.erase()
		ai.skippedMoves = UnitSet()

		ai.passenger = .init(repeating: .none)
		ai.rendezvous = UnitSet()
		if settlements.contains({ map[$0] == .port }) || ai.roster.contains({ units[$0].isNaval }) {
			if coastCache.coast == nil { coastCache.coast = AI.Coast(map) }
			ai.coast = coastCache.coast
		} else {
			ai.coast = nil
		}
		guard !ai.roster.isEmpty else { return }

		// Visible pressure per owned city, computed once for the whole
		// rebuild — the survival focus and the garrison assignment both read it.
		var pressures: [128 of Int] = .init(repeating: 0)
		for i in ai.ownSettlements.indices where map[ai.ownSettlements[i]] == .city {
			pressures[i] = threat(at: ai.ownSettlements[i], from: ai.enemies)
		}
		ai.focusTarget = strategicFocus(ai, pressures: pressures)

		var claimed = UnitSet()

		let retreatHP = ai.stance.retreatHP
		ai.roster.forEach { _, uid in
			let u = units[uid]
			guard u.hp <= retreatHP || (u.maxAmmo > 0 && u.ammo == 0),
				  let haven = nearestCompatibleHaven(for: uid, ai)
			else { return }
			ai.role[uid.index] = .retreat
			ai.target[uid.index] = haven
			ai.movePriority[uid.index] = 5_000
			claimed[uid] = true
		}

		// Assign garrisons by visible pressure, highest pressure first. A
		// survival defender also screens its strategic focus in a quiet sector.
		var visited: UInt128 = 0
		while true {
			var pick = -1
			var pickScore = Int.min
			for i in ai.ownSettlements.indices where visited & (UInt128(1) << i) == 0 {
				let xy = ai.ownSettlements[i]
				guard map[xy] == .city else { continue }
				var score = pressures[i] * 100 + Int(map[xy].income) * 8
				if ai.focusTarget == xy { score += 500 }
				if score > pickScore { pickScore = score; pick = i }
			}
			guard pick >= 0 else { break }
			visited |= UInt128(1) << pick

			let city = ai.ownSettlements[pick]
			let pressure = pressures[pick]
			let quietSurvivalFocus = ai.stance == .defendSurvival && ai.focusTarget == city
			guard pressure > 0 || quietSurvivalFocus else { continue }
			let need = min(3, max(1, 1 + pressure / 22 + (quietSurvivalFocus ? 1 : 0)))

			for _ in 0 ..< need {
				var defender: UID = .none
				var best = Int.max
				ai.roster.forEach { _, uid in
					guard !claimed[uid] else { return }
					let u = units[uid]
					guard canGarrison(u), !offMap(unit: uid) else { return }
					if let coast = ai.coast, coast.land[position[uid]] != coast.land[city] { return }
					let d = position[uid].stepDistance(to: city)
					let value = d * 8 + garrisonPriority(u)
					if value < best { best = value; defender = uid }
				}
				guard defender != .none else { break }
				ai.role[defender.index] = .defend
				ai.target[defender.index] = city
				ai.movePriority[defender.index] = Int16(clamping: 4_000 + pressure)
				claimed[defender] = true
			}
		}

		// Allocate combat units across scored hostile objectives. A load penalty
		// spreads the force without losing concentration on the main focus.
		var loads: [128 of UInt8] = .init(repeating: 0)
		ai.roster.forEach { _, uid in
			guard !claimed[uid], units[uid].type != .supply else { return }
			let u = units[uid]
			if let objective = offensiveObjective(for: uid, loads: loads, ai: ai) {
				ai.target[uid.index] = ai.enemySettlements[objective]
				loads[objective].increment(by: 1)
			} else {
				let enemy = nearestVisibleEnemy(to: position[uid], ai)
				ai.target[uid.index] = enemy == .none ? position[uid] : position[enemy]
			}
			ai.role[uid.index] = u.isArt || u.isAA || u.isAir ? .hunt : .attack
			let base = ai.role[uid.index] == .hunt ? 3_000 : 2_500
			let urgency = ai.stance == .attackSurvival ? deadlineUrgency * 120 : 0
			ai.movePriority[uid.index] = Int16(clamping: base + urgency)
			claimed[uid] = true
		}

		// Supply units trail a real combat anchor, never an arbitrary city.
		ai.roster.forEach { _, uid in
			guard !claimed[uid] else { return }
			let anchor = nearestCombatAnchor(to: position[uid], excluding: uid, ai: ai)
			ai.role[uid.index] = .support
			ai.target[uid.index] = anchor == .none ? (ai.focusTarget ?? position[uid]) : position[anchor]
			ai.movePriority[uid.index] = 1_500
		}

		planFleet(&ai)

		// Fixed-capacity insertion sort: priority descending, UID ascending.
		for i in ai.roster.indices {
			insertInOrder(ai.roster[i], into: &ai)
		}
	}

	private var strategicStance: AI.Plan.Stance {
		switch objective {
		case .none: .balanced
		case .survive(let team, _): country.team == team ? .defendSurvival : .attackSurvival
		}
	}

	var deadlineUrgency: Int {
		guard case let .survive(team, deadline) = objective, country.team != team else { return 0 }
		let remaining = max(0, Int(deadline) - day)
		return remaining <= 3 ? 4 : remaining <= 7 ? 3 : remaining <= 14 ? 2 : 1
	}

	private func canGarrison(_ u: Unit) -> Bool {
		u.isLand && (u.type == .inf || u.isArmor || u.isAA)
	}

	private func garrisonPriority(_ u: Unit) -> Int {
		u.type == .inf ? 0 : u.isArmor ? 8 : 16
	}

	func nearestCompatibleHaven(for uid: UID, _ ai: borrowing AI.Plan) -> XY? {
		let u = units[uid]
		let p = position[uid]
		var haven: XY?
		var distance = Int.max
		ai.ownSettlements.forEach { _, xy in
			guard !u.isAir || map[xy] == .airfield else { return }
			if u.isNaval {
				guard map[xy] == .port, unitsMap[xy] == .none || unitsMap[xy] == uid else { return }
			}
			if let coast = ai.coast {
				if u.isNaval, coast.sea[p] != coast.sea[xy] { return }
				if u.isLand, !offMap(unit: uid), coast.land[p] != coast.land[xy] { return }
			}
			let d = p.stepDistance(to: xy)
			if d < distance { distance = d; haven = xy }
		}
		return haven
	}

	private func strategicFocus(_ ai: borrowing AI.Plan, pressures: borrowing [128 of Int]) -> XY? {
		if ai.stance == .defendSurvival {
			var focus: XY?
			var score = Int.min
			for i in ai.ownSettlements.indices where map[ai.ownSettlements[i]] == .city {
				let xy = ai.ownSettlements[i]
				let s = pressures[i] * 100 + Int(map[xy].income) * 12
				if s > score { score = s; focus = xy }
			}
			return focus
		}

		var focus: XY?
		var score = Int.min
		ai.enemySettlements.forEach { _, xy in
			guard map[xy] == .city else { return }
			var nearest = Int.max
			ai.roster.forEach { _, uid in
				guard !units[uid].isAir, !offMap(unit: uid) else { return }
				nearest = min(nearest, position[uid].stepDistance(to: xy))
			}
			let urgency = ai.stance == .attackSurvival ? 500 + deadlineUrgency * 100 : 0
			let s = Int(map[xy].income) * 30 + urgency - min(nearest, 100) * 6
			if s > score { score = s; focus = xy }
		}
		return focus
	}

	private func offensiveObjective(
		for uid: UID,
		loads: borrowing [128 of UInt8],
		ai: borrowing AI.Plan
	) -> Int? {
		let p = position[uid]
		let carrier = cargo[uid]
		let sailing = carrier != .none && offMap(unit: uid) && units[carrier].type == .cargo
		var best: Int?
		var bestScore = Int.min
		for i in ai.enemySettlements.indices where map[ai.enemySettlements[i]] == .city {
			let xy = ai.enemySettlements[i]
			if sailing, let coast = ai.coast, !coast.hasLanding(from: p, toward: xy) { continue }
			var score = Int(map[xy].income) * 26 - p.stepDistance(to: xy) * 8
			if let coast = ai.coast, units[uid].isLand, !offMap(unit: uid), coast.land[p] == coast.land[xy] {
				score += 10_000
			}
			score -= Int(loads[i]) * (ai.stance == .attackSurvival ? 90 : 150)
			if ai.focusTarget == xy { score += ai.stance == .attackSurvival ? 700 : 350 }
			if score > bestScore { bestScore = score; best = i }
		}
		return best
	}

	private func insertInOrder(_ uid: UID, into ai: inout AI.Plan) {
		ai.order.add(uid)
		var i = ai.order.count - 1
		while i > 0 {
			let a = ai.order[i]
			let b = ai.order[i - 1]
			let pa = ai.movePriority[a.index]
			let pb = ai.movePriority[b.index]
			guard pa > pb || (pa == pb && a.rawValue < b.rawValue) else { break }
			ai.order.swapAt(i, i - 1)
			i -= 1
		}
	}

	func threat(at xy: XY, from enemies: borrowing UnitList) -> Int {
		var result = 0
		enemies.forEach { _, uid in
			let e = units[uid]
			guard !e.isAir else { return }
			let reach = Int(e.mov) * 2 + 1 + Int(e.rng) * 2 + 1
			if position[uid].stepDistance(to: xy) <= reach + 2 {
				result += Int(e.softAtk) + Int(e.hardAtk) + Int(e.ini) + 4
			}
		}
		return result
	}

	private func nearestVisibleEnemy(to p: XY, _ ai: borrowing AI.Plan) -> UID {
		var best = UID.none
		var distance = Int.max
		ai.enemies.forEach { _, uid in
			let d = p.stepDistance(to: position[uid])
			if d < distance { distance = d; best = uid }
		}
		return best
	}

	func nearestCombatAnchor(
		to p: XY,
		excluding excluded: UID,
		ai: borrowing AI.Plan
	) -> UID {
		var best = UID.none
		var distance = Int.max
		ai.roster.forEach { _, uid in
			guard uid != excluded, !offMap(unit: uid), units[uid].type != .supply,
				  ai.role[uid.index] != .retreat
			else { return }
			let d = p.stepDistance(to: position[uid])
			if d < distance { distance = d; best = uid }
		}
		return best
	}
}
