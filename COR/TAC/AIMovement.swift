extension TACState {
	func bestMove(_ ai: inout AI.Plan) -> Action? {
		for i in ai.order.indices {
			let uid = ai.order[i]
			guard !ai.skippedMoves[uid], units[uid].canMove, !offMap(unit: uid) else { continue }
			let p = position[uid]
			if !units[uid].isAir, map[p] == .city, control[p].team != country.team { continue }
			let role = ai.role[uid.index]
			if role == .support {
				let anchor = nearestCombatAnchor(to: p, excluding: uid, ai: ai)
				if anchor != .none, p.stepDistance(to: position[anchor]) <= 3 { continue }
			}
			let target = movementTarget(for: uid, ai)
			if p == target {
				let unit = units[uid]
				let waitingForAmmo = unit.isNaval && unit.maxAmmo > 0 && unit.ammo == 0 && map[p] == .port
				if ai.rendezvous[uid] || units[uid].type == .cargo || role == .retreat || role == .defend || waitingForAmmo { continue }
			}

			if let action = pickMove(uid, toward: target, ai: ai) { return action }
			ai.skippedMoves[uid] = true
		}
		return nil
	}

	private func movementTarget(for uid: UID, _ ai: borrowing AI.Plan) -> XY {
		let u = units[uid]
		let p = position[uid]
		let needsAirfield = u.isAir && u.ammo == 0
		let needsPort = u.isNaval && (ai.role[uid.index] == .retreat || u.maxAmmo > 0 && u.ammo == 0)
		if (needsAirfield || needsPort), let haven = nearestCompatibleHaven(for: uid, ai) {
			return haven
		}
		if ai.role[uid.index] == .support {
			let anchor = nearestCombatAnchor(to: p, excluding: uid, ai: ai)
			if anchor != .none { return position[anchor] }
		}
		return ai.target[uid.index]
	}

	private func pickMove(_ uid: UID, toward target: XY, ai: borrowing AI.Plan) -> Action? {
		let moves = moves(for: uid)
		let here = position[uid]
		let seaDistances = units[uid].isNaval ? ai.coast?.sailingDistances(to: target) : nil
		var best: XY?
		var bestScore = seaDistances == nil ? Int.min
			: movementTileScore(here, for: uid, toward: target, ai: ai, sailing: seaDistances)
		for xy in moves.moves.indices where moves.moves[xy] > 0 && xy != here {
			let score = movementTileScore(xy, for: uid, toward: target, ai: ai, sailing: seaDistances)
			if score > bestScore { bestScore = score; best = xy }
		}
		return best.map { .move(uid, $0) }
	}

	func movementTileScore(
		_ xy: XY,
		for uid: UID,
		toward target: XY,
		ai: borrowing AI.Plan,
		sailing: [Int]? = nil
	) -> Int {
		let u = units[uid]
		let here = position[uid]
		let team = u.country.team
		let role = ai.role[uid.index]
		let defensive = role == .retreat || role == .defend || role == .support
		func distance(_ p: XY) -> Int {
			if let sailing { return 2 * sailing[p.y * map.size + p.x] }
			return p.stepDistance(to: target)
		}
		let oldDistance = distance(here)
		let newDistance = distance(xy)
		var score = (oldDistance - newDistance) * (defensive ? 22 : 34) - newDistance * 5
		if xy == target { score += 450 }

		if !u.isAir {
			score += Int(map[xy].baseEntrenchment) * (defensive ? 16 : 7)
			score += Int(map[xy].def(u.type)) * (defensive ? 8 : 4)
		}

		// One enemy pass shares the tile distance between both terms. A unit
		// that may fire after moving values actual weapon range, not only
		// adjacency: killable and dangerous targets pull it into firing
		// position, while enemy reach onto the tile accumulates danger.
		let mayFire = u.canAttackAfterMove && u.ap > 0
		let uRange = Int(u.rng) * 2 + 1
		var danger = 0
		ai.enemies.forEach { _, enemy in
			let e = units[enemy]
			let d = xy.stepDistance(to: position[enemy])
			if mayFire, d <= uRange, u.atk(e) > 0 {
				let cost = Int(e.stats.cost)
				score += Int(u.atk(e)) * 24 + cost / 5
				if e.hp <= 4 { score += cost / 2 }
			}
			guard e.atk(u) > 0 else { return }
			let range = Int(e.rng) * 2 + 1
			if d <= range {
				danger += Int(e.atk(u)) * 4 + Int(e.ini)
			} else if e.canAttackAfterMove, e.mp > 0, d <= range + Int(e.mov) * 2 + 1 {
				danger += Int(e.atk(u)) * 2
			}
		}

		let n8 = xy.n8
		var congestion = 0
		for i in n8.indices {
			let other = unitsMap[n8[i]]
			guard other != .none, other != uid, isVisible(other) else { continue }
			let friend = units[other]
			guard friend.country.team == team else { continue }
			congestion += 1
			if friend.isArt { score += 28 }
			if friend.isAA, !u.isAA { score += u.isAir ? 42 : 22 }
			if friend.type == .supply { score += 38 }
		}
		score -= congestion * 12
		let dangerWeight = switch ai.stance {
		case .defendSurvival: defensive ? 7 : 5
		case .balanced: defensive ? 5 : 3
		case .attackSurvival: max(1, 4 - deadlineUrgency / 2)
		}
		score -= danger * dangerWeight

		if map[xy] == .city, !u.isAir, control[xy].team != team {
			score += 6_000 + Int(map[xy].income) * 20
		}
		if map[xy] == .port, control[xy] == country, u.isLand, let coast = ai.coast,
		   coast.land[here] != coast.land[target] {
			score -= 450
		}
		if map[xy] == .airfield, u.isAir, control[xy].team == team {
			score += 35
		}
		return score
	}
}
