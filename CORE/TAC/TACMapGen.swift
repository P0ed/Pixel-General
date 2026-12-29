import GameplayKit

public extension Map<32, Terrain> {

	init(seed: Int, players _: Int = 4, density: Int = 1, spawns: [XY] = []) {
		self = Map(zero: .field)
		var cells = Set<XY>()
		let starts = spawns.compactMap { cell -> XY? in
			guard (0..<4).contains(cell.x), (0..<4).contains(cell.y), cells.insert(cell).inserted else { return nil }
			return cell.cellCenter(size: size)
		}
		generate(seed: seed, targets: SettlementTargets(density), starts: starts)
		shapeRoads()
	}

	internal init(scenario: Scenario) {
		self = Map(zero: .field)
		_ = generate(scenario: scenario)
	}

	internal mutating func generate(scenario: Scenario) -> [XY] {
		let corners = Array(Scenario.spawnOptions)
		let occupied = scenario.resolvedSpawnPoints
		var homes: [XY] = []
		let targets = SettlementTargets(scenario.cityLevel)
		if scenario.symmetric {
			let edges: [Edge] = [.right, .top]
			var quarter = Map<16, Terrain>(zero: .field)
			let home = quarter.generate(seed: scenario.seed, targets: targets.quarter,
				starts: [Scenario.quarterCity], reserving: edges)[0]
			for edge in edges { quarter.extendRoads(to: edge) }
			for corner in corners {
				for xy in quarter.indices { self[Scenario.inCorner(corner, tile: xy)] = quarter[xy] }
				homes.append(Scenario.inCorner(corner, tile: home))
			}
		} else {
			let starts = corners.map { Scenario.inCorner($0, tile: Scenario.quarterCity) }
			homes = generate(seed: scenario.seed, targets: targets, starts: starts)
		}
		shapeRoads()
		return occupied.map { homes[corners.firstIndex(of: $0)!] }
	}

}

private struct SettlementTargets {
	var settlements, pairs, triples: Int

	init(_ density: Int) {
		(settlements, pairs, triples) = ([
			(20, 4, 0), (26, 6, 2), (40, 8, 3), (54, 10, 4)
		] as [4 of _])[min(3, max(0, density))]
	}

	var quarter: Self {
		var result = self
		result.settlements = (settlements + 2) / 4
		result.pairs = (pairs + 2) / 4
		result.triples = (triples + 2) / 4
		return result
	}
}

extension Map where Element == Terrain {

	@discardableResult
	fileprivate mutating func generate(
		seed: Int,
		targets: SettlementTargets,
		starts: [XY],
		reserving edges: [Edge] = []
	) -> [XY] {
		let noiseSize = SIMD2<Int32>(Int32(size), Int32(size))
		let seed = Int32(truncatingIfNeeded: seed)
		let height = GKNoiseMap.height(size: noiseSize, seed: seed)
		let humidity = GKNoiseMap.humidity(size: noiseSize, seed: seed &+ 1)
		var d20 = D20(seed: Int(seed))

		var mainland = SetXY.empty
		for xy in indices {
			self[xy] = Terrain(height: height.value(at: xy.simd), humidity: humidity.value(at: xy.simd))
			mainland[xy] = true
		}
		for edge in edges {
			forEachEdge(edge) { xy in mainland[xy] = false }
		}
		var spawnSites = starts.isEmpty ? [] : inlandSpawnSites
		placeRivers(height: height, d20: &d20, spawnSites: &spawnSites)
		let homes = starts.map { start in
			let city = spawnSites.min { $0.manhattanDistance(to: start) < $1.manhattanDistance(to: start) }!
			self[city] = .city
			return city
		}
		let cities = placeCities(d20: &d20, mainland: mainland, tiles: targets.settlements,
			pairs: targets.pairs, triples: targets.triples, reserved: homes)
		connectCities(cities: cities.map { $0[0] })
		return homes
	}

	var inlandSpawnSites: [XY] {
		indices.filter { xy in
			!xy.s9.contains { !contains($0) || self[$0].isRiver || self[$0].isBridge }
		}
	}

	internal var cityFootprints: [[XY]] {
		var visited = SetXY.empty
		var cities: [[XY]] = []
		for xy in indices where self[xy] == .city && !visited[xy] {
			cities.append(flood(from: [xy], visited: &visited) { self[$0] == .city })
		}
		return cities
	}

	private func flood(from seeds: [XY], visited: inout SetXY, passable: (XY) -> Bool) -> [XY] {
		var tiles = [] as [XY]
		for seed in seeds where !visited[seed] && passable(seed) {
			visited[seed] = true
			tiles.append(seed)
		}
		var head = 0
		while head < tiles.count {
			let neighbors = tiles[head].n4
			head += 1
			for i in neighbors.indices {
				let p = neighbors[i]
				guard contains(p), !visited[p], passable(p) else { continue }
				visited[p] = true
				tiles.append(p)
			}
		}
		return tiles
	}

	private mutating func placeRivers(height: GKNoiseMap, d20: inout D20, spawnSites: inout [XY]) {
		let riversCount = max(1, count / 288)
			+ (count >= 576 ? Int.random(in: 0 ... 1, using: &d20) : 0)
		var mouths = [] as [XY]

		(0 ..< riversCount).forEach { idx in
			guard
				let preferredEdge = Edge.allCases.randomElement(using: &d20),
				let (edge, source) = riverSource(
					preferredEdge: preferredEdge,
					height: height,
					d20: &d20,
					apart: mouths
				)
			else { return }

			let salt = d20.next()
			let meander = GKNoiseMap.meander(
				size: SIMD2<Int32>(Int32(size), Int32(size)),
				seed: Int32(truncatingIfNeeded: salt)
			)
			var mouth = nil as XY?
			if idx == 0 || d20() >= 8 {
				let across = d20() < 14
					? edge.opposite
					: Edge.allCases.filter { e in e != edge && e != edge.opposite }
						.randomElement(using: &d20) ?? edge.opposite
				mouth = riverMouth(on: across, height: height, d20: &d20, apart: mouths, across: source)
					?? riverMouth(on: edge.opposite, height: height, d20: &d20, apart: mouths, across: source)
				guard mouth != nil else { return }
			}

			let path = shortestPath(
				from: [source],
				reached: { xy in mouth.map { m in xy == m } ?? self[xy].isRiver },
				cost: { _, xy in riverStep(to: xy, mouth: mouth, height: height, meander: meander, salt: salt) }
			)
			guard let path else { return }
			if !spawnSites.isEmpty {
				var flooded = SetXY.empty
				for tile in path { tile.s9.forEach { flooded[$0] = true } }
				let remaining = spawnSites.filter { !flooded[$0] }
				guard !remaining.isEmpty else { return }
				spawnSites = remaining
			}
			path.forEach { xy in self[xy] = .river }
			mouths.append(source)
			mouth.map { m in mouths.append(m) }
		}
	}

	private func riverSource(
		preferredEdge: Edge,
		height: GKNoiseMap,
		d20: inout D20,
		apart mouths: [XY]
	) -> (Edge, XY)? {
		let edges = [preferredEdge] + Edge.allCases.filter { $0 != preferredEdge }
		for edge in edges {
			if let source = riverMouth(on: edge, height: height, d20: &d20, apart: mouths) {
				return (edge, source)
			}
		}
		return nil
	}

	private func riverMouth(
		on edge: Edge,
		height: GKNoiseMap,
		d20: inout D20,
		apart mouths: [XY],
		across source: XY? = nil
	) -> XY? {
		var best = nil as XY?
		(0 ..< 3).forEach { _ in
			let t = Int.random(in: size / 6 ... size - 1 - size / 6, using: &d20)
			let p = onEdge(edge, t)
			guard
				hasNoRivers(at: p),
				mouths.allSatisfy({ xy in xy.stepDistance(to: p) >= size / 2 }),
				source.map({ xy in xy.manhattanDistance(to: p) >= size - 1 }) ?? true,
				best.map({ xy in height.value(at: p.simd) < height.value(at: xy.simd) }) ?? true
			else { return }
			best = p
		}
		return best
	}

	private func onEdge(_ edge: Edge, _ t: Int) -> XY {
		switch edge {
		case .bottom: XY(t, 0)
		case .left: XY(0, t)
		case .top: XY(t, size - 1)
		case .right: XY(size - 1, t)
		}
	}

	private func riverStep(to xy: XY, mouth: XY?, height: GKNoiseMap, meander: GKNoiseMap, salt: UInt64) -> UInt32? {
		guard contains(xy), !self[xy].isSettlement else { return nil }
		if self[xy].isRiver { return mouth == nil ? 1 : nil }
		let near = !hasNoRivers(at: xy)
		if near, mouth != nil { return nil }
		let macro = lowpass(height, at: xy)
		let local = height.value(at: xy.simd)
		let lift = max(0, min(2, 0.75 * macro + 0.25 * local + 1))
		let bend = max(0, min(2, meander.value(at: xy.simd) + 1))
		var cost = UInt32(3 + lift * lift * 16 + bend * bend * 24) + wiggle(xy, salt)
		if near { cost += 40 }
		if edge(at: xy) != nil, xy != mouth { cost += 40 }
		return cost
	}

	private func lowpass(_ height: GKNoiseMap, at xy: XY) -> Float {
		xy.s9.reduce(into: 0 as Float) { acc, p in
			acc += height.value(at: p.clamped(size).simd)
		} / 9
	}

	private func wiggle(_ xy: XY, _ salt: UInt64) -> UInt32 {
		var mix = D20(seed: salt &+ UInt64(bitPattern: Int64(xy.y &* size &+ xy.x)))
		return UInt32(mix.next() & 3)
	}

	private func hasNoRivers(at xy: XY) -> Bool {
		xy.n8.firstMap { xy in self[xy].isRiver ? .some(xy) : .none } == .none
	}

	private mutating func placeCities(
		d20: inout D20,
		mainland: SetXY,
		tiles: Int,
		pairs: Int,
		triples: Int,
		reserved: [XY]
	) -> [[XY]] {
		let centerTarget = tiles - pairs - 2 * triples

		var cols = 1
		while cols * (cols + 1) < centerTarget { cols += 1 }
		let rows = (centerTarget + cols - 1) / cols
		let minSpacing = max(2, size / 8)

		let margin = 1
		let span = size - 2 * margin
		let jitterSteps = 1 << 53
		let scale = 100 * Int128(jitterSteps)
		func coordinate(in cell: Int, outOf count: Int, using d20: inout D20) -> Int {
			let draw = Int.random(in: 0 ... jitterSteps, using: &d20)
			let jitter = 15 * Int128(jitterSteps) + 70 * Int128(draw)
			let offset = (Int128(cell) * scale + jitter) * Int128(span)
			return margin + Int(offset / (Int128(count) * scale))
		}

		func isCityLand(_ p: XY) -> Bool {
			mainland[p]
			&& !self[p].isRiver
			&& !self[p].isSettlement
			&& self[p] != .mountain
		}

		func isCitySite(_ p: XY, awayFrom cities: [[XY]], except current: Int? = nil) -> Bool {
			isCityLand(p) && !cities.indices.contains { i in
				i != current && cities[i].contains { $0.stepDistance(to: p) < minSpacing }
			}
		}

		var cities = reserved.map { [$0] }

		func fillCitySites(upTo target: Int) {
			guard cities.count < target else { return }
			for xy in indices where cities.count < target && isCitySite(xy, awayFrom: cities) {
				cities.append([xy])
			}
		}

		for i in 0 ..< centerTarget where cities.count < centerTarget {
			let gx = i % cols
			let gy = i / cols
			let center = XY(
				coordinate(in: gx, outOf: cols, using: &d20),
				coordinate(in: gy, outOf: rows, using: &d20)
			)
			if isCitySite(center, awayFrom: cities) {
				cities.append([center])
			} else if let nearby = center.n36.firstMap({ isCitySite($0, awayFrom: cities) ? $0 : nil }) {
				cities.append([nearby])
			}
		}

		fillCitySites(upTo: centerTarget)

		var remaining = tiles - cities.count
		for (districts, target) in [(3, triples), (2, pairs)] {
			var grown = 0
			for i in cities.indices.dropFirst(reserved.count) where grown < target && cities[i].count == 1 {
				var footprint = cities[i]
				var head = 0
				while head < footprint.count && footprint.count < districts {
					for p in footprint[head].n4 where footprint.count < districts {
						if !footprint.contains(p), isCitySite(p, awayFrom: cities, except: i) {
							footprint.append(p)
						}
					}
					head += 1
				}
				guard footprint.count == districts else { continue }
				cities[i] = footprint
				remaining -= districts - 1
				grown += 1
			}
		}

		if remaining > 0 { fillCitySites(upTo: cities.count + remaining) }
		for city in cities {
			for xy in city { self[xy] = .city }
		}
		return cities
	}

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

	private func stepCost(to: XY, from l: XY) -> UInt32? {
		let crossing = to.x == l.x ? Terrain.bridgeSN : .bridgeWE
		if self[l].isBridge, self[l] != crossing { return nil }
		let t = self[to]
		if t.isBridge { return t == crossing ? 1 : nil }
		if t.hasRoad { return 1 }
		switch t {
		case .field: return 4
		case .forest: return 6
		case .hill: return 10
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

	fileprivate mutating func extendRoads(to edge: Edge) {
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

	private func shortestPath(
		from starts: [XY],
		reached: (XY) -> Bool,
		cost: (XY, XY) -> UInt32?
	) -> [XY]? {
		var dist = Map<size, UInt32>(zero: .max)
		var prev = Map<size, UInt16>(zero: 0)
		guard let goal = dijkstra(from: starts, reached: reached, cost: cost, dist: &dist, prev: &prev)
		else { return nil }

		var path = [goal]
		var head = goal
		while prev[head] != 0 {
			let packed = prev[head]
			let idx = Int(packed) - 1
			head = XY(idx % size, idx / size)
			path.append(head)
		}
		return path
	}

	private func distances(from start: XY) -> Map<size, UInt32> {
		var dist = Map<size, UInt32>(zero: .max)
		var prev = Map<size, UInt16>(zero: 0)
		_ = dijkstra(
			from: [start],
			reached: { _ in false },
			cost: { from, to in stepCost(to: to, from: from) },
			dist: &dist,
			prev: &prev
		)
		return dist
	}

	private func dijkstra(
		from starts: [XY],
		reached: (XY) -> Bool,
		cost: (XY, XY) -> UInt32?,
		dist: inout Map<size, UInt32>,
		prev: inout Map<size, UInt16>
	) -> XY? {
		var heap = starts.map { (distance: UInt32(0), point: $0) }
		for start in starts { dist[start] = 0 }

		func siftUp(_ from: Int) {
			var i = from
			while i > 0 {
				let parent = (i - 1) / 2
				if heap[parent].distance <= heap[i].distance { break }
				heap.swapAt(parent, i)
				i = parent
			}
		}
		func siftDown(_ from: Int) {
			var i = from
			while true {
				let l = 2 * i + 1, r = 2 * i + 2
				var m = i
				if l < heap.count, heap[l].distance < heap[m].distance { m = l }
				if r < heap.count, heap[r].distance < heap[m].distance { m = r }
				if m == i { break }
				heap.swapAt(m, i)
				i = m
			}
		}

		while let (distance, point) = heap.first {
			let last = heap.removeLast()
			if !heap.isEmpty {
				heap[0] = last
				siftDown(0)
			}
			if distance != dist[point] { continue }
			if reached(point) { return point }

			let n4 = point.n4
			for i in n4.indices {
				let nb = n4[i]
				guard contains(nb), let w = cost(point, nb) else { continue }
				let nd = distance + w
				if nd < dist[nb] {
					dist[nb] = nd
					prev[nb] = UInt16(point.y * size + point.x + 1)
					heap.append((nd, nb))
					siftUp(heap.count - 1)
				}
			}
		}
		return nil
	}
}

public extension Edge {

	var opposite: Edge {
		switch self {
		case .bottom: .top
		case .left: .right
		case .top: .bottom
		case .right: .left
		}
	}
}

public extension Map {

	func edge(at xy: XY) -> Edge? {
		if xy.y == 0 {
			.bottom
		} else if xy.x == 0 {
			.left
		} else if xy.y == size - 1 {
			.top
		} else if xy.x == size - 1 {
			.right
		} else {
			.none
		}
	}
}

public extension XY {

	var simd: SIMD2<Int32> {
		SIMD2<Int32>(Int32(x), Int32(y))
	}
}

extension Terrain {

	init(height: Float, humidity: Float) {
		self = switch height {
		case -0.5 ..< 0.3: humidity > 0.5 ? .forest : .field
		case 0.3 ..< 0.7: humidity > height ? .forest : .hill
		case 0.7 ..< 0.85: .hill
		case 0.85...: .mountain
		default: .field
		}
	}
}

extension GKNoiseMap {

	private static func map(size: SIMD2<Int32>, source: GKNoiseSource) -> GKNoiseMap {
		GKNoiseMap(
			GKNoise(source),
			size: .one,
			origin: .zero,
			sampleCount: size,
			seamless: false
		)
	}

	static func height(size: SIMD2<Int32>, seed: Int32) -> GKNoiseMap {
		.map(size: size, source: GKPerlinNoiseSource(
			frequency: 12.0,
			octaveCount: 6,
			persistence: 0.47,
			lacunarity: 1.5,
			seed: seed
		))
	}

	static func meander(size: SIMD2<Int32>, seed: Int32) -> GKNoiseMap {
		.map(size: size, source: GKPerlinNoiseSource(
			frequency: 5.0,
			octaveCount: 2,
			persistence: 0.5,
			lacunarity: 2.0,
			seed: seed
		))
	}

	static func humidity(size: SIMD2<Int32>, seed: Int32) -> GKNoiseMap {
		.map(size: size, source: GKVoronoiNoiseSource(
			frequency: 6.8,
			displacement: 1.0,
			distanceEnabled: false,
			seed: seed
		))
	}
}
