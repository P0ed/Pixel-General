public extension TACState {

	func moves(for uid: UID, target: XY? = nil) -> Moves {
		guard !offMap(unit: uid) else { return Moves(start: .zero) }
		var mov = Moves(start: position[uid])
		let unit = units[uid]

		guard unit.canMove, map.contains(mov.start) else { return mov }

		let team = unit.country.team
		let visible = vision[playerIndex]

		var occupied = SetXY.empty
		var enemies = SetXY.empty
		units.forEachAlive { i, other in
			let xy = position[i]
			guard visible[xy], !offMap(unit: i.uid) else { return }
			occupied[xy] = true
			if other.country.team != team && other.isAir == unit.isAir && other.isNaval == unit.isNaval {
				enemies[xy] = true
			}
		}
		if let target, !map.contains(target) || occupied[target] { return mov }

		let budget = min(0xF, unit.mov) * 2 + 1
		var frontier = [32 of [XY]](repeating: [])
		frontier[Int(budget)].append(mov.start)
		mov.moves[mov.start] = budget

		for remaining in (1...budget).reversed() {
			for from in frontier[Int(remaining)] where mov.moves[from] == remaining {
				var adjacentEnemies: UInt8 = 0
				for xy in from.n8 where enemies[xy] { adjacentEnemies += 1 }
				for xy in from.n8 {
					guard map.contains(xy), !enemies[xy] else { continue }
					let diagonal = from.x != xy.x && from.y != xy.y
					if diagonal && adjacentEnemies > 0 { continue }
					let cost = map[xy].moveCost(unit) * (diagonal ? 3 : 2) + adjacentEnemies
					guard cost < remaining else { continue }
					let left = remaining - cost
					guard left > mov.moves[xy] else { continue }
					mov.moves[xy] = left
					mov.previous[xy] = from
					if left > 1 { frontier[Int(left)].append(xy) }
				}
			}
		}
		occupied.forEach { mov.moves[$0] = 0 }
		return mov
	}

	func canMove(unit uid: UID) -> Bool {
		canAct(uid) && units[uid].canMove
	}

	@inline(never)
	private func route(for uid: UID, to target: XY) -> Route {
		moves(for: uid, target: target).route(to: target)
	}

	internal mutating func move(unit uid: UID, to target: XY, into events: inout [Event]) {
		let interruptor = advanceUnit(uid, to: target, into: &events)
		if interruptor != .none {
			attack(src: uid, dst: interruptor, surprise: true, into: &events)
		}
	}

	// Surprise combat can trigger retreat pathfinding. Release the movement stack frame first.
	@inline(never)
	private mutating func advanceUnit(_ uid: UID, to target: XY, into events: inout [Event]) -> UID {
		guard canMove(unit: uid) else { return .none }

		let start = position[uid]
		let route = route(for: uid, to: target)
		guard !route.isEmpty else { return .none }

		let team = units[uid].country.team
		let overwatch = units[uid].isAir ? aaOverwatch(along: route, team: team) : nil

		var pos = start
		var interruptor: UID = .none
		var overwatcher: UID = .none
		for k in route.indices.reversed() {
			let xy = route[k]
			let tid = uidAt(xy)
			if tid != .none {
				let u = units[tid]
				if u.country.team != team, !vision[playerIndex][position[tid.index]] {
					interruptor = tid
					break
				}
			} else {
				pos = xy
			}
			if let overwatch, overwatch.k == k {
				overwatcher = overwatch.uid
				break
			}
		}
		var path = Path(from: start)
		for k in route.indices.reversed() {
			path.append(route[k])
			vision[playerIndex].formUnion(vision(at: route[k], spot: units[uid].spot))
			if route[k] == pos { break }
		}

		place(uid, at: pos)
		units[uid].mp.decrement()
		units[uid].ent = 0
		if !units[uid].canAttackAfterMove {
			units[uid].ap = 0
		}

		if pos != start { emitMove(uid, path: path, into: &events) }

		if overwatcher != .none {
			units[overwatcher][.overwatch] = false
			vision[playerIndex][position[overwatcher]] = true
			fire(src: overwatcher, dst: uid, defMod: 0, into: &events)
		}
		return interruptor
	}
}

/// Reachable tiles of one unit, as movement budget leftovers per tile.
///
/// Consumers scan `moves.indices` in its fixed row-major order and break score
/// ties by iteration order — deliberately never through a `Set<XY>`: Swift
/// seeds `Set`/`Dictionary` hashing with a per-process random value, so a set
/// walk would make the battle (and `TacticalPerformanceTests`)
/// non-deterministic across launches.
public struct Moves: ~Copyable {
	public var start: XY
	public var moves: BattleMap<UInt8>
	fileprivate var previous = BattleMap<XY>(zero: .zero)

	public subscript(_ xy: XY) -> Bool { moves[xy] != 0 }

	/// The path to `target`, ordered target → start (exclusive). Empty when
	/// `target` is unreachable.
	func route(to target: XY) -> Route {
		var route = Route(tail: .zero)
		guard moves[target] != 0 else { return route }

		var pos = target
		while pos != start {
			route.add(pos)
			if route.isFull {
				route.erase()
				return route
			}
			pos = previous[pos]
		}
		return route
	}
}

public extension Moves {

	init(start: XY) {
		self.start = start
		moves = .init(zero: 0)
	}

	var setXY: SetXY {
		.make { set in
			for xy in moves.indices where moves[xy] > 0 {
				set[xy] = true
			}
		}
	}
}
