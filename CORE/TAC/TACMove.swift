public extension TACState {

	func uidAt(_ xy: XY) -> UID { unitsMap[xy] }

	func unitAt(_ xy: XY) -> Unit? {
		let uid = uidAt(xy)
		return uid == .none ? nil : units[uid]
	}

	func moves(for uid: UID, target: XY? = nil) -> Moves {
		reachable(for: uid, target: target, retreat: false)
	}

	internal func reachable(for uid: UID, target: XY? = nil, retreat: Bool) -> Moves {
		guard !offMap(unit: uid) else { return Moves(start: .zero) }
		var mov = Moves(start: position[uid])
		let unit = units[uid]

		guard retreat || unit.canMove, map.contains(mov.start) else { return mov }

		let ownTeam = team(unit.owner)
		let visible = retreat ? .full : vision[playerIndex(for: unit.owner)]

		var occupied = SetXY.empty
		var enemies = SetXY.empty
		units.forEachAlive { i, other in
			let xy = position[i]
			guard visible[xy], !offMap(unit: i.uid) else { return }
			occupied[xy] = true
			if team(other.owner) != ownTeam {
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

	internal mutating func move(unit uid: UID, to target: XY, into events: inout [Event]) {
		guard canMove(unit: uid) else { return }
		let moves = moves(for: uid, target: target)
		let route = moves.route(to: target)
		guard !route.isEmpty else { return }

		var pos = moves.start
		var interruption: UID = .none
		for k in route.indices.reversed() {
			let xy = route[k]
			if let other = unitAt(xy) {
				if team(other.owner) != player.team {
					interruption = uidAt(xy)
					break
				}
			} else {
				pos = xy
			}
		}
		units[uid].mp = 0
		if pos != moves.start {
			let path = moves.path(to: pos)
			var revealed = SetXY.empty
			for k in 1..<path.count {
				spot(at: path[k], radius: units[uid].spot, into: &revealed)
			}
			for i in players.indices where players[i].team == player.team {
				vision[i].formUnion(revealed)
			}
			let step = pos - path[path.count - 2]
			units[uid].facing = units[uid].facing.toward(step)
			units[uid].facingLocked = false
			place(uid, at: pos)
			events.append(.move(uid, path))
			events.append(.face(uid, units[uid].facing))
		} else {
			events.append(.update(uid))
		}
		if interruption != .none {
			for i in players.indices where players[i].team == player.team {
				vision[i][position[interruption]] = true
			}
			if canAttack(src: uid, dst: interruption) {
				attack(src: uid, dst: interruption, surprise: true, into: &events)
			}
		}
	}

	internal mutating func retreat(unit id: UID, from xy: XY, into events: inout [Event]) {
		let p = position[id]
		let mv = reachable(for: id, retreat: true)
		let anchor = p + p - xy
		var pos: XY?
		var best = Int.max
		for t in mv.moves.indices where mv[t] && t.stepDistance(to: xy) > p.stepDistance(to: xy) {
			let d = anchor.manhattanDistance(to: t)
			if d < best { best = d; pos = t }
		}
		guard let pos else { return }
		place(id, at: pos)
		events.append(.retreat(id, mv.path(to: pos)))
	}
}

public struct Moves: ~Copyable {
	public var start: XY
	public var moves: BattleMap<UInt8>
	fileprivate var previous = BattleMap<XY>(zero: .zero)

	public subscript(_ xy: XY) -> Bool { moves[xy] != 0 }

	func path(to target: XY) -> Path {
		let route = route(to: target)
		var path = CArray<16, XY>(head: start, tail: .zero)
		for k in route.indices.reversed() { path.add(route[k]) }
		return Path(count: path.count, path: path.mem)
	}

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
