extension TACState {
	func criticalResupply(_ ai: borrowing AI.Plan) -> Action? {
		var best: UID = .none
		var bestScore = 0
		let resupplyHP = ai.stance.resupplyHP
		ai.roster.forEach { _, uid in
			let u = units[uid]
			guard canResupply(unit: uid) else { return }
			let empty = u.maxAmmo > 0 && u.ammo == 0
			guard u.hp <= resupplyHP || empty else { return }
			var score = Int(u.maxHP - u.hp) * (ai.stance == .defendSurvival ? 30 : 20)
			score += empty ? 180 + Int(u.maxAmmo) * 8 : 0
			if ai.role[uid.index] == .retreat { score += 40 }
			if score > bestScore { bestScore = score; best = uid }
		}
		return best == .none ? nil : .resupply(best)
	}

	// MARK: - Combat

	/// One global own-unit × visible-enemy scan. The score prices expected value
	/// removed and expected losses, then adds objective, focus-fire, and danger
	/// terms. Strict `>` preserves ascending UID order as the final tie-break.
	func bestAttack(_ ai: borrowing AI.Plan) -> Action? {
		var bestSource: UID = .none
		var bestTarget: UID = .none
		var bestScore = Int.min

		ai.roster.forEach { _, uid in
			guard !offMap(unit: uid), units[uid].canAttack else { return }
			ai.enemies.forEach { _, tid in
				guard canAttack(src: uid, dst: tid) else { return }
				let damage = estimateDamage(attacker: uid, defender: tid, visibleOnly: true)
				guard damage > 0 else { return }
				let score = attackScore(uid, tid, damage: damage, ai: ai)
				if score > bestScore {
					bestScore = score
					bestSource = uid
					bestTarget = tid
				}
			}
		}

		guard bestSource != .none else { return nil }
		// Survival defenders decline a visibly losing trade unless it protects
		// a friendly settlement. Other stances take any positive-value shot.
		let floor = ai.stance == .attackSurvival && deadlineUrgency >= 3 ? -2_000 : 0
		return bestScore >= floor ? .attack(bestSource, bestTarget) : nil
	}

	private func attackScore(
		_ uid: UID,
		_ tid: UID,
		damage: UInt8,
		ai: borrowing AI.Plan
	) -> Int {
		let u = units[uid]
		let target = units[tid]
		let ownCost = Int(u.stats.cost)
		let targetCost = Int(target.stats.cost)
		let targetXY = position[tid]
		let removedHP = min(damage, target.hp)
		let removedValue = Int(removedHP) * Int(target.value) / Int(target.maxHP)
		let kill = damage >= target.hp

		var counterDamage: UInt8 = 0
		if canRetaliate(defender: tid, attacker: uid, ranged: u.isArt) {
			counterDamage = estimateDamage(attacker: tid, defender: uid, visibleOnly: true)
		}

		let support = defensiveSupport(defender: tid, attacker: uid, visibleOnly: true)
		let supportDamage = support == .none
			? 0 : estimateDamage(attacker: support, defender: uid, defMod: 0, visibleOnly: true)

		let ownDamage = min(Int(u.hp), Int(counterDamage) + Int(supportDamage))
		let ownLoss = ownDamage * ownCost / Int(u.maxHP)
		let lossWeight = switch ai.stance {
		case .defendSurvival: 28
		case .balanced: 17
		case .attackSurvival: max(7, 17 - deadlineUrgency * 2)
		}

		var score = removedValue * 24 - ownLoss * lossWeight
		if kill { score += targetCost * 9 }
		// Wounded targets invite coordinated focus fire; the kill term then
		// makes the final shot much more valuable than spreading damage.
		score += Int(target.maxHP - target.hp) * targetCost / 3
		score += (Int(target.atk(u)) + Int(target.ini) + Int(target.rng) * 3) * 18

		if target.isArt { score += targetCost * 3 }
		if target.isAA, u.isAir { score += ownCost * 4 }
		if target.type == .supply { score += targetCost * 2 }
		if target.ammo == 0 { score += targetCost }
		if ai.focusTarget == targetXY { score += targetCost * 4 }

		if map[targetXY].isSettlement {
			if control[targetXY].team == u.country.team {
				score += targetCost * 6
			} else if map[targetXY] == .city {
				score += targetCost * (ai.stance == .attackSurvival ? 5 : 3)
			}
		}
		if supportDamage >= u.hp { score -= ownCost * 20 }
		return score
	}
}
