public struct CombatPreview: Equatable {
	public let direction: AttackDirection
	public let facingModifier: Int
	public let weaponModifier: Int
	public let meleePenalty: Int
	public let retaliationMeleePenalty: Int
	public let firstStrikeProbability: Double
	public let supporter: UID
	public var damage = 0.0
	public var retaliation = 0.0
	public var supportDamage = 0.0
	public var retreatProbability = 0.0
}

private struct Exchange {
	let source: Unit
	let target: Unit
	let origin: Terrain
	let destination: Terrain
	let direction: AttackDirection
	let supporter: UID
	let support: (duel: Duel, hp: Int)?

	var initiativeGap: Int {
		2 * (Int(target.stats.ini) - Int(source.stats.ini)) + Int(target.lvl) - Int(source.lvl)
	}

	var firstStrikeProbability: Double {
		guard direction.retaliates else { return 0 }
		let gap = initiativeGap - 5
		return Double((0..<4).reduce(0) { $0 + min(4, max(0, gap + $1)) }) / 16
	}

	func primary(first: Bool) -> Duel {
		let shield = direction == .front && target[.shield] ? 2 : 0
		let modifier = destination.defense + shield + direction.defense + (first ? 3 : 0)
		return Duel(atk: source.attack(against: target, melee: direction != .ranged),
					def: target.defense + modifier)
	}

	func counter(first: Bool) -> Duel {
		Duel(atk: target.attack(against: source, melee: true) + direction.retaliationPenalty,
			 def: source.defense + origin.defense - (first ? 3 : 0))
	}

	var preview: CombatPreview {
		let probability = firstStrikeProbability
		var result = CombatPreview(
			direction: direction, facingModifier: direction.defense,
			weaponModifier: source.stats.weapon.modifier(against: target.stats.armor),
			meleePenalty: direction == .ranged ? 0 : source.meleePenalty,
			retaliationMeleePenalty: direction.retaliates ? target.meleePenalty : 0,
			firstStrikeProbability: probability, supporter: supporter
		)
		let hp = Int(source.hp), victim = Int(target.hp)
		let opening = support.map { $0.duel.distribution(hp: $0.hp) } ?? [1]
		for loss in opening.indices where opening[loss] > 0 {
			result.supportDamage += opening[loss] * Double(min(hp, loss))
			let remaining = hp - loss
			guard remaining > 0 else { continue }
			func strike(hp: Int, first: Bool, weight: Double) {
				let hits = primary(first: first).distribution(hp: hp)
				for damage in hits.indices where hits[damage] > 0 {
					let p = hits[damage] * weight
					result.damage += p * Double(min(victim, damage))
					guard damage < victim else { continue }
					let left = victim - damage
					result.retreatProbability += p * Double(max(0, 20 - 2 * left - Int(target.stats.ini))) / 20
					if direction.retaliates && !first {
						result.retaliation += p * counter(first: false).expected(hp: left, limit: hp)
					}
				}
			}
			if probability < 1 { strike(hp: remaining, first: false, weight: opening[loss] * (1 - probability)) }
			if probability > 0 {
				let hits = counter(first: true).distribution(hp: victim)
				for damage in hits.indices where hits[damage] > 0 {
					let p = hits[damage] * opening[loss] * probability
					result.retaliation += p * Double(min(remaining, damage))
					if damage < remaining { strike(hp: remaining - damage, first: true, weight: p) }
				}
			}
		}
		return result
	}
}

private extension Unit {
	var meleePenalty: Int { stats.weapon == .arrow ? -3 : 0 }
	var defense: Int { Int(stats.def) + Int(lvl) }

	func attack(against target: Unit, melee: Bool) -> Int {
		let weapon = stats.weapon.modifier(against: target.stats.armor)
		let bonus = self[.antiCavalry] && target.stats.moveType == .mounted ? 3 : 0
		return Int(stats.atk) + Int(lvl) + weapon + bonus + (melee ? meleePenalty : 0)
	}
}

extension TACState {
	func engaged(at xy: XY, team own: Team, excluding id: UID = .none, visibleOnly: Bool = false) -> Bool {
		xy.n8.contains { p in
			let neighbor = uidAt(p)
			return neighbor != .none && neighbor != id && (!visibleOnly || vision[playerIndex][p])
				&& team(units[neighbor].owner) != own
		}
	}

	public func canAttack(src: UID, dst: UID) -> Bool {
		canAct(src) && units[src].canAttack && isVisible(dst) && team(units[dst].owner) != player.team
			&& inRange(src, from: position[src], to: position[dst])
	}

	func inRange(_ id: UID, from xy: XY, to target: XY) -> Bool {
		let distance = xy.stepDistance(to: target)
		guard distance > 0, distance <= Int(units[id].rng) * 2 + 1 else { return false }
		return distance <= 3 || units[id].stats.weapon != .arrow
			|| !engaged(at: xy, team: player.team, visibleOnly: true)
	}

	public func preview(src: UID, dst: UID) -> CombatPreview? {
		guard canAttack(src: src, dst: dst) else { return nil }
		return preview(src: src, dst: dst, from: position[src])
	}

	func preview(src: UID, dst: UID, from origin: XY) -> CombatPreview {
		exchange(src, dst, from: origin, visibleOnly: true).preview
	}

	private func exchange(_ src: UID, _ dst: UID, from xy: XY, visibleOnly: Bool) -> Exchange {
		let a = units[src], b = units[dst], pos = position[dst]
		let direction = b.facing.direction(from: xy - pos, backstab: a[.backstab])
		var supporter = UID.none
		var shot: (Duel, Int)?
		if direction != .ranged, let side = team(b.owner) {
			for p in pos.n8 {
				let id = uidAt(p)
				guard id != .none, !visibleOnly || vision[playerIndex][p], units[id][.support],
					team(units[id].owner) == side, p.stepDistance(to: xy) > 3,
					p.stepDistance(to: xy) <= Int(units[id].rng) * 2 + 1,
					!engaged(at: p, team: side, excluding: src, visibleOnly: visibleOnly) else { continue }
				supporter = id
				shot = (Duel(atk: units[id].attack(against: a, melee: false), def: a.defense + map[xy].defense), Int(units[id].hp))
				break
			}
		}
		return Exchange(source: a, target: b, origin: map[xy], destination: map[pos],
			direction: direction, supporter: supporter, support: shot)
	}

	mutating func attack(src: UID, dst: UID, surprise: Bool = false, into events: inout [Event]) {
		let sp = position[src], dp = position[dst]
		units[src].facing = units[src].facing.toward(dp - sp)
		units[src].facingLocked = true
		units[src].ap = 0
		events.append(.face(src, units[src].facing))
		let duel = exchange(src, dst, from: sp, visibleOnly: false)
		let first = duel.direction.retaliates && (surprise ? -5 : 5) + d20() / 5 < duel.initiativeGap + d20() / 5
		if first { events.append(.firstStrike(dp)) }
		if let support = duel.support {
			events.append(.support(duel.supporter))
			fire(duel.supporter, src, support.duel, into: &events)
		}
		if first { fire(dst, src, duel.counter(first: true), into: &events) }
		if units[src].alive {
			fire(src, dst, duel.primary(first: first), into: &events)
			if !first && duel.direction.retaliates { fire(dst, src, duel.counter(first: false), into: &events) }
			if units[dst].alive && 2 * Int(units[dst].hp) + Int(units[dst].stats.ini) + d20() < 20 {
				retreat(unit: dst, from: sp, into: &events)
			}
		}
		refreshVision()
	}

	private mutating func fire(_ src: UID, _ dst: UID, _ duel: Duel, into events: inout [Event]) {
		guard units[src].alive, units[dst].alive else { return }
		let damage = duel.resolve(hp: units[src].hp, using: &d20)
		units[dst].hp.decrement(by: damage)
		let target = units[dst]
		units[src].exp.increment(by: damage * (target.alive ? 5 : 7) / 5)
		if !target.alive {
			unitsMap[position[dst]] = .none
			let index = playerIndex(for: units[src].owner)
			statistics[index].unitsKilled += 1
			statistics[playerIndex(for: target.owner)].unitsLost += 1
			earnPrestige(target.stats.cost / 16, for: index)
		}
		events.append(.fire(src, dst, damage, target.hp))
	}
}
