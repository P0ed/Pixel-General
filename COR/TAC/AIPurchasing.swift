extension TACState {
	func purchase(_ ai: borrowing AI.Plan) -> Action? {
		let reserve: UInt16 = ai.stance == .attackSurvival && deadlineUrgency >= 3 ? 0 : 0x100
		guard player.prestige > reserve, ai.roster.count < Self.totalUnitLimit else { return nil }

		var core = 0
		var ground = 0
		var capture = 0
		var artillery = 0
		var aa = 0
		var supply = 0
		var enemyAir = 0
		var enemyArmor = 0
		ai.roster.forEach { _, uid in
			let u = units[uid]
			if !u[.aux] { core += 1 }
			if u.isLand { ground += 1 }
			if u.type == .inf || u.isArmor { capture += 1 }
			if u.isArt { artillery += 1 }
			if u.isAA { aa += 1 }
			if u.type == .supply { supply += 1 }
		}
		ai.enemies.forEach { _, uid in
			enemyAir += units[uid].isAir ? 1 : 0
			enemyArmor += units[uid].isArmor ? 1 : 0
		}
		let coreLimitReached = core >= Self.coreUnitLimit
		let supplyLimit = (ground - supply) / 12

		var bestSpot = XY.zero
		var bestModel: UnitModel?
		var bestScore = Int.min
		var bestAux = false
		settlements.forEach { xy in
			guard control[xy] == country, unitsMap[xy] == .none else { return }
			let shop = purchaseCatalog(at: xy)
			guard !shop.isEmpty else { return }
			var locationScore = threat(at: xy, from: ai.enemies) * (ai.stance == .defendSurvival ? 5 : 2)
			if let focus = ai.focusTarget { locationScore -= xy.stepDistance(to: focus) * 5 }
			for template in shop {
				guard template.stats.cost + reserve <= player.prestige else { continue }
				guard template.type != .supply || supply < supplyLimit else { continue }
				guard let navalScore = navalPurchaseAdjustment(template, at: xy, ai: ai) else { continue }
				let score = locationScore + navalScore + purchaseScore(
					template,
					ground: ground, capture: capture, artillery: artillery,
					aa: aa, enemyAir: enemyAir, enemyArmor: enemyArmor,
					stance: ai.stance
				)
				if score > bestScore {
					bestScore = score
					bestSpot = xy
					bestModel = template.model
					bestAux = coreLimitReached || map[xy] == .port
				}
			}
		}
		return bestModel.map { .purchase($0, at: bestSpot, aux: bestAux) }
	}

	func purchaseScore(
		_ u: Unit,
		ground: Int,
		capture: Int,
		artillery: Int,
		aa: Int,
		enemyAir: Int,
		enemyArmor: Int,
		stance: AI.Plan.Stance
	) -> Int {
		var score = Int(u.softAtk) * 8 + Int(u.hardAtk) * (enemyArmor > 0 ? 11 : 7)
		score += Int(u.airAtk) * (enemyAir > 0 ? 14 : 4)
		score += Int(u.groundDef) * 5 + Int(u.airDef) * (enemyAir > 0 ? 7 : 4)
		score += Int(u.ini) * 7 + Int(u.mov) * 6 + Int(u.rng) * 10
		score -= Int(u.stats.cost) / 5

		if u.type == .supply { score += 260 }
		if u.isArt, artillery * 4 < max(ground, 1) { score += 230 }
		if u.isAA, aa * 3 < max(enemyAir + 1, 2) { score += enemyAir > 0 ? 300 : 100 }
		if u.type == .inf || u.isArmor, capture * 3 < max(ground * 2, 3) { score += 220 }

		switch stance {
		case .defendSurvival:
			if u.type == .inf || u.isArt || u.isAA { score += 80 }
		case .attackSurvival:
			if u.type == .inf || u.isArmor { score += 100 + Int(u.mov) * 20 }
		case .balanced:
			break
		}
		return score
	}
}
