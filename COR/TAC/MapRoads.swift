extension Map where Element == Terrain {
	/// Cities join a road network shaped the way real ones grow: a minimum
	/// spanning forest over terrain-aware travel costs links every reachable
	/// city without redundant spaghetti, short links carve first so longer
	/// routes reuse them as trunks, and a few extra edges then close the
	/// worst detours into loops.
	internal mutating func connectCities(cities: [XY]) {
		guard cities.count > 1 else { return }

		let costs = travelCosts(between: cities)
		var carved = [] as [(a: Int, b: Int)]
		spanningEdges(costs: costs)
			.sorted { lhs, rhs in (lhs.w, lhs.a, lhs.b) < (rhs.w, rhs.a, rhs.b) }
			.forEach { e in
				if connect(cities[e.a], cities[e.b]) { carved.append((e.a, e.b)) }
			}
		detourEdges(costs: costs, carved: carved).forEach { e in
			_ = connect(cities[e.a], cities[e.b])
		}
	}

	/// Cheapest travel cost between every pair of cities on the pristine
	/// (pre-road) map, from one Dijkstra flood per city. `.max` marks pairs
	/// with no route at all — opposite banks of an unbridgable river — that
	/// no road should attempt.
	private func travelCosts(between cities: [XY]) -> [[UInt32]] {
		var costs = Array(
			repeating: Array(repeating: UInt32.max, count: cities.count),
			count: cities.count
		)
		cities.indices.forEach { i in costs[i][i] = 0 }
		cities.indices.dropLast().forEach { i in
			let dist = distances(from: cities[i])
			(i + 1 ..< cities.count).forEach { j in
				costs[i][j] = dist[cities[j]]
				costs[j][i] = dist[cities[j]]
			}
		}
		return costs
	}

	/// Prim's minimum spanning forest over the travel-cost matrix. When
	/// rivers split the map each side grows its own tree, so every city
	/// still joins the cheapest network available to it.
	private func spanningEdges(costs: [[UInt32]]) -> [(a: Int, b: Int, w: UInt32)] {
		let n = costs.count
		var linkW = Array(repeating: UInt32.max, count: n)
		var linkTo = Array(repeating: -1, count: n)
		var inTree = Array(repeating: false, count: n)
		var edges = [] as [(a: Int, b: Int, w: UInt32)]
		linkW[0] = 0

		(0 ..< n).forEach { _ in
			guard let u = (0 ..< n)
				.filter({ i in !inTree[i] })
				.min(by: { a, b in linkW[a] < linkW[b] })
			else { return }
			if linkTo[u] >= 0 {
				edges.append((linkTo[u], u, linkW[u]))
			}
			inTree[u] = true
			(0 ..< n).forEach { v in
				if !inTree[v], costs[u][v] < linkW[v] {
					linkW[v] = costs[u][v]
					linkTo[v] = u
				}
			}
		}
		return edges
	}

	/// Non-tree city pairs whose route through the carved network runs far
	/// longer than a direct road, worst first — the loops real networks grow
	/// once trunks exist. Network distances run over the abstract carved
	/// graph (Floyd–Warshall over the city centers), refreshed after each
	/// pick so one new link can cure several detours.
	private func detourEdges(
		costs: [[UInt32]],
		carved: [(a: Int, b: Int)]
	) -> [(a: Int, b: Int)] {
		let n = costs.count
		let far = UInt32.max / 2
		var net = Array(repeating: Array(repeating: far, count: n), count: n)
		(0 ..< n).forEach { i in net[i][i] = 0 }

		func relax() {
			(0 ..< n).forEach { k in
				(0 ..< n).forEach { i in
					(0 ..< n).forEach { j in
						net[i][j] = min(net[i][j], net[i][k] + net[k][j])
					}
				}
			}
		}
		carved.forEach { e in
			net[e.a][e.b] = costs[e.a][e.b]
			net[e.b][e.a] = net[e.a][e.b]
		}
		relax()

		var extras = [] as [(a: Int, b: Int)]
		(0 ..< max(1, n / 5)).forEach { _ in
			var pick = nil as (a: Int, b: Int)?
			var worstDistance: UInt64 = 9
			var worstDirect: UInt64 = 5
			(0 ..< n).forEach { i in
				(i + 1 ..< n).forEach { j in
					guard costs[i][j] < .max, net[i][j] < far else { return }
					let distance = UInt64(net[i][j])
					let direct = UInt64(costs[i][j])
					if distance * worstDirect > worstDistance * direct {
						worstDistance = distance
						worstDirect = direct
						pick = (i, j)
					}
				}
			}
			guard let pick else { return }
			extras.append(pick)
			net[pick.a][pick.b] = costs[pick.a][pick.b]
			net[pick.b][pick.a] = net[pick.a][pick.b]
			relax()
		}
		return extras
	}

	public mutating func shapeRoads() {
		var neighbors = [false, false, false, false] as [4 of Bool]
		for xy in indices {
			if self[xy].isRoad {
				let n4 = xy.n4
				for i in n4.indices {
					neighbors[i] = self[n4[i]].hasRoad
				}
				if let road = Self.road(neighbors) {
					self[xy] = road
				}
			} else if self[xy].isBridge {
				let n4 = xy.n4
				let westEast = [n4[0], n4[2]].allSatisfy { self[$0].isRiver || self[$0] == .bridgeSN }
				let southNorth = [n4[1], n4[3]].allSatisfy { self[$0].isRiver || self[$0] == .bridgeWE }
				if westEast, !southNorth {
					self[xy] = .bridgeSN
				} else if southNorth, !westEast {
					self[xy] = .bridgeWE
				}
			}
		}
	}

	private static func road(_ neighbors: [4 of Bool]) -> Terrain? {
		// East, North, West, South
		switch (neighbors[0], neighbors[1], neighbors[2], neighbors[3]) {
		case (false, true, false, _), (false, false, false, true): .roadSN
		case (true, false, _, false), (false, false, true, false): .roadWE
		case (true, true, false, false): .roadNE
		case (true, false, false, true): .roadSE
		case (false, true, true, false): .roadNW
		case (false, false, true, true): .roadSW
		case (false, true, true, true): .roadTE
		case (true, false, true, true): .roadTN
		case (true, true, false, true): .roadTW
		case (true, true, true, false): .roadTS
		case (true, true, true, true): .roadX
		default: .none
		}
	}

	private func bridgableRiver(at r: XY, from l: XY) -> Bool {
		guard self[r].isRiver, self[l].isBridgable else { return false }
		let step = r - l
		let n4 = r.n4
		guard self[r + step].isBridgable else { return false }
		return step.x == 0
			? self[n4[0]].isRiver && self[n4[2]].isRiver
			: self[n4[1]].isRiver && self[n4[3]].isRiver
	}

	/// Cost of stepping onto `to` from `l`, or `nil` if impassable. Roads and
	/// cities are nearly free, open ground is cheap, and forest/hills cost
	/// progressively more so a route only carves through them when there's no
	/// gentler way around. Rivers are passable solely where a bridge fits.
	func stepCost(to: XY, from l: XY) -> UInt32? {
		let crossing = to.x == l.x ? Terrain.bridgeSN : .bridgeWE
		if self[l].isBridge, self[l] != crossing { return nil }
		let t = self[to]
		if t.isBridge { return t == crossing ? 1 : nil }
		if t.hasRoad { return 1 }
		switch t {
		case .field: return 4
		case .forest: return 6
		case .rough: return 10
		default: return bridgableRiver(at: to, from: l) ? 8 : nil
		}
	}

	private mutating func connect(_ start: XY, _ end: XY) -> Bool {
		guard let path = shortestPath(
			from: [start],
			reached: { xy in xy == end },
			cost: { from, to in stepCost(to: to, from: from) }
		) else { return false }
		carveRoad(path)
		return true
	}

	mutating func extendRoads(to edge: Edge) {
		let roads = indices.filter { self[$0].isRoad || self[$0] == .city }
		if let path = shortestPath(
			from: roads,
			reached: { xy in
				(edge == .right ? xy.x : xy.y) == size - 1 && !self[xy].isRiver && !self[xy].isBridge
			},
			cost: { from, to in stepCost(to: to, from: from) }
		) {
			carveRoad(path)
		}
	}

	private mutating func carveRoad(_ path: [XY]) {
		for (i, xy) in path.enumerated() where !self[xy].isSettlement && !self[xy].isBridge {
			if self[xy].isRiver {
				self[xy] = path[i + 1].x == xy.x ? .bridgeSN : .bridgeWE
			} else {
				self[xy] = .roadX
			}
		}
	}
}
