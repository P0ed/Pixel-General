public enum AI {
	public struct Plan: ~Copyable {
		var turn: UInt32?
		var order = CArray<192, UID>(tail: .none)
		var cursor = 0
		var objectives = SetXY.empty
		var enemies = CArray<192, UID>(tail: .none)
		var rotated = UnitSet()

		public init() {}
	}

	public static var heuristic: (borrowing TACState) -> Action? {
		var plan = Plan()
		return { sim in sim.isFinished ? nil : sim.run(ai: &plan) }
	}
}

extension TACState {
	public func run(ai: inout AI.Plan) -> Action {
		if ai.turn != turn {
			ai = AI.Plan()
			ai.turn = turn
			settlements.forEach { xy in
				if team(control[xy]) != player.team { ai.objectives[xy] = true }
			}
			for ranged in [true, false] {
				for i in units.indices where canAct(i.uid) && (units[i].rng > 1) == ranged {
					ai.order.add(i.uid)
				}
			}
		}
		ai.enemies.erase()
		units.forEachAlive { i, u in
			if vision[playerIndex][position[i]] && team(u.owner) != player.team { ai.enemies.add(i.uid) }
		}
		while ai.cursor < ai.order.count {
			let id = ai.order[ai.cursor]
			if canAct(id), let action = decision(for: id, ai) {
				if case .face = action { ai.rotated[id] = true }
				return action
			}
			ai.cursor += 1
		}
		return purchase(ai) ?? .end
	}

	private func decision(for id: UID, _ ai: borrowing AI.Plan) -> Action? {
		let unit = units[id], here = position[id]
		let ranged = unit.rng > 1
		if unit.hp <= 6, replacements(for: id) != nil { return .rest(id) }

		var goal = here
		var closest = Int.max
		ai.objectives.forEach { xy in
			let distance = here.stepDistance(to: xy)
			if distance < closest { closest = distance; goal = xy }
		}
		let threats = ai.enemies.compactMap { _, enemy in
			here.stepDistance(to: position[enemy]) <= Int(unit.mov + unit.rng) * 2 + 3 ? enemy : nil
		}
		let nearest = threats.min { here.stepDistance(to: position[$0]) < here.stepDistance(to: position[$1]) }
		if let nearest, !ai.objectives[here], here.stepDistance(to: position[nearest]) <= 10,
			here.stepDistance(to: position[nearest]) < closest {
			goal = position[nearest]
		}

		func facing(at xy: XY) -> Facing {
			let threat = threats.min { xy.stepDistance(to: position[$0]) < xy.stepDistance(to: position[$1]) }
			return unit.facing.toward((threat.map { position[$0] } ?? goal) - xy)
		}

		var best = 0
		var action: Action?
		func consider(_ xy: XY) {
			let staying = xy == here
			let distance = xy.stepDistance(to: goal)
			let onObjective = ai.objectives[xy]
			let heading = facing(at: xy)
			var score = (here.stepDistance(to: goal) - distance) * 13 + map[xy].defense * 7
			if onObjective { score += 290 }
			if settlements[xy], !onObjective, !threats.isEmpty {
				score += threats.contains { xy.stepDistance(to: position[$0]) < 7 } ? 62 : 0
			}
			if !threats.isEmpty {
				let rear = xy - heading.step
				if let cover = unitAt(rear), uidAt(rear) != id, team(cover.owner) == player.team { score += 12 }
				if unit[.support], xy.n8.contains({ p in
					guard let friend = unitAt(p), friend.rng == 1, team(friend.owner) == player.team else { return false }
					return p.stepDistance(to: goal) < distance
				}) { score += 30 }
			}
			var target: UID?
			var attackValue = 0
			var dangerDistance = Int.max
			for enemy in threats {
				let p = position[enemy]
				let d = p.stepDistance(to: xy)
				dangerDistance = min(dangerDistance, d)
				if d <= 3 {
					score -= ranged ? 93 : 9
					if heading.direction(from: p - xy) == .rear { score -= 33 }
				} else if ranged && d <= Int(unit.rng) * 2 + 1 {
					score += min(25, d * 3)
				}
				guard unit.canAttack, inRange(id, from: xy, to: p) else { continue }
				let prediction = preview(src: id, dst: enemy, from: xy)
				let harm = prediction.retaliation + prediction.supportDamage
				var value = 110 + Int(25 * prediction.damage - 20 * harm)
				value += prediction.weaponModifier * 4 - Int(prediction.firstStrikeProbability * 20)
				if prediction.direction == .rear { value += 30 }
				if prediction.damage >= Double(units[enemy].hp) * 0.72 { value += 55 }
				if settlements[p] { value += 40 }
				if staying && ranged && d > 3 { value += 70 }
				if value > attackValue { target = enemy; attackValue = value }
			}
			if ranged, !unit.canAttack, dangerDistance < Int(unit.rng) * 2 {
				score -= (Int(unit.rng) * 2 - dangerDistance) * 22
			}
			score += attackValue
			if staying || score > best {
				best = score
				action = staying ? target.map { .attack(id, $0) } : .move(id, xy)
			}
		}

		consider(here)
		if unit.canMove && !ai.objectives[here] {
			let destinations = moves(for: id)
			let radius = Int(unit.mov)
			for y in max(0, here.y-radius)...min(map.size - 1, here.y+radius) {
				for x in max(0, here.x-radius)...min(map.size - 1, here.x+radius) {
					let xy = XY(x,y)
					if destinations[xy] { consider(xy) }
				}
			}
		}
		if let action { return action }
		if unit.hp <= 11, replacements(for: id) != nil { return .rest(id) }
		let heading = facing(at: here)
		if canFace(id), !ai.rotated[id], heading != unit.facing { return .face(id, heading) }
		return nil
	}

	private func purchase(_ ai: borrowing AI.Plan) -> Action? {
		guard player.prestige >= player.race.models[0].stats.cost else { return nil }
		var site: XY?
		var best = Int.max
		settlements.forEach { xy in
			guard !shopUnits(at: xy).isEmpty else { return }
			var distance = Int.max
			ai.objectives.forEach { distance = min(distance, xy.stepDistance(to: $0)) }
			ai.enemies.forEach { _, id in distance = min(distance, xy.stepDistance(to: position[id]) / 2) }
			if distance < best { site = xy; best = distance }
		}
		guard let site else { return nil }
		let models = player.race.models
		let weights = [3, 3, 4, 3, 3]
		var choice: UnitModel?
		var lowest = Int.max
		for (i, model) in models.enumerated() {
			let count = units.count { $0.alive && $0.owner == player.id && $0.model == model }
			let score = count * 100 / weights[i]
			if score < lowest { choice = model; lowest = score }
		}
		guard let choice, choice.stats.cost <= player.prestige else { return nil }
		return .purchase(choice, at: site)
	}
}
