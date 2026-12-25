extension TACState {

	func canAttack(src: UID, dst: UID, surprise: Bool = false) -> Bool {
		canAct(src) && !offMap(unit: dst) && units[src].country.team != units[dst].country.team
			&& (surprise || units[src].canAttack && vision[playerIndex][position[dst]])
			&& unitCanHit(src, dst)
	}

	func canRetaliate(defender: UID, attacker: UID, ranged: Bool) -> Bool {
		!offMap(unit: defender) && !offMap(unit: attacker)
			&& !units[attacker][.noRetaliation] && !units[defender][.noRetaliation]
			&& (!ranged || units[defender].isArt) && unitCanHit(defender, attacker)
	}

	mutating func attack(src: UID, dst: UID, surprise: Bool = false, into events: inout [Event]) {
		guard canAttack(src: src, dst: dst, surprise: surprise) else { return }
		let (si, di) = (src.index, dst.index)
		let (su, du) = (units[si], units[di])

		let (sp, dp) = (position[si], position[di])
		let (st, dt) = (map[sp], map[dp])
		let ranged = su.isArt && !surprise

		let ruggedDefence: Bool = ranged ? false : (
			Int(su.ini * 2 + su.lvl) + (surprise ? -5 : 5) + d20() / 5
		) < (
			Int(du.entDef * 2 + du.ini * 2 + du.lvl) + d20() / 5
		)
		if ruggedDefence {
			events.append(.ruggedDefence(dp))
		}

		let srcDef: Int8 = (ranged ? Int8(su.entDef) + st.def(su.type) : dt.closeCombat(su.type))
			+ (ruggedDefence ? -3 : 0)
		let dstDef: Int8 = defenderMod(defender: dst, attacker: src, ranged: ranged)
			+ (ruggedDefence ? 3 : 0)

		units[si].ap.decrement()

		let support = defensiveSupport(defender: dst, attacker: src)
		if support != .none {
			fire(src: support, dst: src, defMod: 0, into: &events)
		}
		if !ruggedDefence, units[si].alive {
			fire(src: src, dst: dst, defMod: dstDef, into: &events)
			units[di].ent.decrement(by: su.entDamage)
		}
		if canRetaliate(defender: dst, attacker: src, ranged: ranged) {
			fire(src: dst, dst: src, defMod: srcDef, into: &events)
		}
		if ruggedDefence, units[si].alive {
			fire(src: src, dst: dst, defMod: dstDef, into: &events)
			units[di].ent.decrement(by: su.entDamage)
		}
		if units[di].alive, units[di].hp * 2 + units[di].ini + UInt8(d20()) < 20 {
			retreat(unit: dst, from: position[si], into: &events)
		}
	}

	mutating func fire(src: UID, dst: UID, defMod: Int8, into events: inout [Event]) {
		var (source, destination) = (units[src], units[dst])
		let (atk, def) = combatStats(src: src, dst: dst, defMod: defMod)
		let dmg = Duel(
			atk: atk,
			def: def,
			hp: source.hp,
			crit: source[.crit],
			evasion: destination[.evasion]
		).resolve(&d20)

		source.ammo.decrement()
		destination.hp.decrement(by: dmg)

		let cargoId = cargo[dst]
		if cargoId != .none {
			units[cargoId].hp.decrement(by: dmg)
			if !destination.alive {
				units[cargoId].hp = 0x0
			}
			if !units[cargoId].alive {
				recordKill(by: source.country, against: units[cargoId].country)
				cargo[dst] = .none
				cargo[cargoId] = .none
				events.append(.update(cargoId))
			}
		}
		let exp: UInt8 = (dmg * (destination.alive ? 5 : 7)) / 5
		source.exp.increment(by: exp)
		if !destination.alive {
			vacate(dst)
			source.promote(using: &d20)
			recordKill(by: source.country, against: destination.country)
			earnPrestige(destination.stats.cost / 16, for: playerIndex(for: source.country))
		}
		units[src] = source
		units[dst] = destination
		events.append(.fire(src, dst, dmg, destination.hp))
	}

	private mutating func recordKill(by attacker: Country, against defender: Country) {
		statistics[playerIndex(for: attacker)].unitsKilled += 1
		statistics[playerIndex(for: defender)].unitsLost += 1
	}

	func combatStats(src: UID, dst: UID, defMod: Int8, visibleOnly: Bool = false) -> (atk: Int8, def: Int8) {
		let (source, destination) = (units[src], units[dst])
		let aLR: Int8 = aura(.leadership, country: source.country, at: position[src], visibleOnly: visibleOnly) ? 1 : 0
		let aRC: Int8 = aura(.recon, country: source.country, at: position[src], visibleOnly: visibleOnly) ? 1 : 0
		let dLR: Int8 = aura(.leadership, country: destination.country, at: position[dst], visibleOnly: visibleOnly) ? 1 : 0
		let dRC: Int8 = aura(.recon, country: destination.country, at: position[dst], visibleOnly: visibleOnly) ? 1 : 0
		let radar: Int8 = destination.isAir && aura(.radar, country: source.country, at: position[src], visibleOnly: visibleOnly) ? 2 : 0
		let atk = Int8(source.atk(destination)) + aRC + aLR + radar
		let def = Int8(destination.def(source)) + defMod + dRC + dLR
		return ((source.ammo > 0 ? atk : atk / 2), def)
	}

	func defenderMod(defender dst: UID, attacker src: UID, ranged: Bool, visibleOnly: Bool = false) -> Int8 {
		let (su, du) = (units[src], units[dst])
		let (sp, dp) = (position[src], position[dst])
		let dxy = dp - sp
		let dt = map[dp]

		let mountaineer: Int8 = dt.isHighground
			? (du[.mountaineer] ? 2 : 0) - (su[.mountaineer] ? 1 : 0) : 0
		let mhtn: Int8 = su[.mhtn] && (dxy.x == 0 || dxy.y == 0) ? 1 : 0
		let diag: Int8 = su[.diag] && (abs(dxy.x) == abs(dxy.y)) ? 1 : 0

		return Int8(du.entDef) + dt.def(du.type) + (ranged ? 0 : dt.closeCombat(du.type))
			+ mountaineer
			- mhtn - diag
			- encirclement(id: dst, visibleOnly: visibleOnly)
	}

	func unitCanHit(_ src: UID, _ dst: UID) -> Bool {
		let su = units[src]
		let du = units[dst]
		let sp = position[src]
		let dp = position[dst]
		return sp.stepDistance(to: dp) <= su.rng * 2 + 1 && su.atk(du) > 0
	}

	func defensiveSupport(defender: UID, attacker: UID, visibleOnly: Bool = false) -> UID {
		let source = units[attacker]
		let target = units[defender]
		guard source.isAir ? !target.isAA : !source.isArt && !target.isAir else { return .none }

		for xy in position[defender].n8 {
			let uid = uidAt(xy)
			guard !offMap(unit: uid), !visibleOnly || vision[playerIndex][xy] else { continue }
			let unit = units[uid]
			if unit.country.team == target.country.team, unit.ammo > 0,
			   source.isAir ? unit.isAA : unit.isArt {
				return uid
			}
		}
		return .none
	}

	/// The armed enemy AA covering the earliest tile of `route`, and that index.
	func aaOverwatch(along route: borrowing CArray<16, XY>, team: Team) -> (k: Int, uid: UID)? {
		var k = -1
		var uid = UID.none
		for i in units.indices where units[i].alive {
			let u = units[i]
			guard u.country.team != team, u.isAA, u[.overwatch],
				  u.airAtk > 0, u.ammo > 0, !offMap(unit: i.uid) else { continue }
			let p = position[i]
			let reach = Int(u.rng) * 2 + 1
			for j in route.indices.reversed() where j > k {
				if p.stepDistance(to: route[j]) <= reach {
					(k, uid) = (j, i.uid)
					break
				}
			}
		}
		return uid == .none ? nil : (k, uid)
	}

	private func aura(_ skills: Skills, country: Country, at xy: XY, visibleOnly: Bool) -> Bool {
		aura(country: country, at: xy, visibleOnly: visibleOnly) { $0[skills] }
	}

	private func aura(_ traits: Traits, country: Country, at xy: XY, visibleOnly: Bool) -> Bool {
		aura(country: country, at: xy, visibleOnly: visibleOnly) { $0[traits] }
	}

	private func aura(country: Country, at xy: XY, visibleOnly: Bool, has: (Unit) -> Bool) -> Bool {
		let id = uidAt(xy)
		if id != .none, !visibleOnly || isVisible(id), units[id].country == country, has(units[id]) {
			return true
		}
		return neighbors(at: xy).contains { id in
			(!visibleOnly || isVisible(id)) && units[id].country == country && has(units[id])
		}
	}

	private func encirclement(id: UID, visibleOnly: Bool) -> Int8 {
		let team = units[id].country.team
		let enemies = position[id.index].n4.reduce(into: 0 as Int8) { r, xy in
			let other = uidAt(xy)
			guard other != .none, !visibleOnly || isVisible(other) else { return }
			r += units[other].country.team != team ? 1 : 0
		}
		return max(0, enemies - 1)
	}

	private mutating func retreat(unit id: UID, from xy: XY, into events: inout [Event]) {
		let p = position[id]
		let mv = moves(for: id)
		let anchor = p + p - xy
		var pos: XY? = nil
		var bestD = Int.max
		for t in mv.moves.indices where mv.moves[t] > 0 {
			let d = anchor.manhattanDistance(to: t)
			if d < bestD { bestD = d; pos = t }
		}
		guard let pos, unitAt(pos) == nil else { return }

		place(id, at: pos)
		units[id].ent = 0
		var path = CArray<16, XY>(head: p, tail: .zero)
		path.add(pos)
		events.append(.move(id, Path(count: path.count, path: path.mem)))
		if cargo[id.index] != .none {
			events.append(.move(cargo[id], Path(count: path.count, path: path.mem)))
		}
	}

	/// Deterministic damage prediction on the live `Duel` curve without touching
	/// `d20`. With `visibleOnly` it is the AI's preview — hidden aura,
	/// encirclement, and support units contribute nothing. `defMod` overrides
	/// the defender modifier (support fire strikes back at 0, matching `fire`).
	func estimateDamage(
		attacker: UID,
		defender: UID,
		defMod override: Int8? = nil,
		visibleOnly: Bool = false
	) -> UInt8 {
		let (a, d) = (units[attacker], units[defender])
		let defMod = override ?? defenderMod(
			defender: defender, attacker: attacker, ranged: a.isArt, visibleOnly: visibleOnly
		)
		let (atk, def) = combatStats(src: attacker, dst: defender, defMod: defMod, visibleOnly: visibleOnly)
		return Duel(
			atk: atk,
			def: def,
			hp: a.hp,
			crit: a[.crit],
			evasion: d[.evasion]
		).expected()
	}
}
