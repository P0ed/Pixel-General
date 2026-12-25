public extension TACState {

	func uidAt(_ xy: XY) -> UID { unitsMap[xy] }

	func unitAt(_ xy: XY) -> Unit? {
		let uid = uidAt(xy)
		return uid == .none ? nil : units[uid]
	}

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

	mutating func move(unit uid: UID, to target: XY, into events: inout [Event]) {
		guard canMove(unit: uid) else { return }

		let moves = moves(for: uid, target: target)
		let route = moves.route(to: target)
		guard !route.isEmpty else { return }

		let team = units[uid].country.team
		let overwatch = units[uid].isAir ? aaOverwatch(along: route, team: team) : nil

		var pos = moves.start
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
		for k in route.indices.reversed() {
			vision[playerIndex].formUnion(vision(at: route[k], spot: units[uid].spot))
			if route[k] == pos { break }
		}

		place(uid, at: pos)
		units[uid].mp.decrement()
		units[uid].ent = 0
		if !units[uid].canAttackAfterMove {
			units[uid].ap = 0
		}

		if pos != moves.start {
			var path = CArray<16, XY>(head: moves.start, tail: .zero)
			for k in route.indices.reversed() {
				path.add(route[k])
				if route[k] == pos { break }
			}
			events.append(.move(uid, Path(count: path.count, path: path.mem)))
			if cargo[uid.index] != .none {
				events.append(.move(cargo[uid.index], Path(count: path.count, path: path.mem)))
			}
		}

		if interruptor != .none, units[interruptor].country.team != team {
			attack(src: uid, dst: interruptor, surprise: true, into: &events)
		}
		if overwatcher != .none {
			units[overwatcher][.overwatch] = false
			vision[playerIndex][position[overwatcher]] = true
			fire(src: overwatcher, dst: uid, defMod: 0, into: &events)
		}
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
	public var moves: Map<64, UInt8>
	fileprivate var previous = Map<64, XY>(zero: .zero)

	public subscript(_ xy: XY) -> Bool { moves[xy] != 0 }

	/// The path to `target`, ordered target → start (exclusive). Empty when
	/// `target` is unreachable.
	public func route(to target: XY) -> CArray<16, XY> {
		var route = CArray<16, XY>(tail: .zero)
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

public struct Path {
	public var count: Int
	public var path: [16 of XY]

	public init(count: Int, path: [16 of XY]) {
		self.count = count
		self.path = path
	}

	public subscript(i: Int) -> XY {
		path[i]
	}

	public func contains(_ xy: XY) -> Bool {
		contains { $0 == xy }
	}

	public func contains(_ predicate: (XY) -> Bool) -> Bool {
		for i in 0..<count {
			if predicate(path[i]) {
				return true
			}
		}
		return false
	}

	public func reduce<Result>(
		into result: Result,
		_ fold: (inout Result, XY) -> Void
	) -> Result {
		var result = result
		for i in 0..<count {
			fold(&result, path[i])
		}
		return result
	}
}
