import GameplayKit

extension Map where Element == Terrain {
	/// Rivers enter and leave at seed-chosen edge points and follow valleys of
	/// a low-passed height field instead of cutting straight across ridges.
	/// Rivers after the first may join an earlier one as a tributary instead
	/// of exiting at an edge; a river whose mouths or path can't be placed is
	/// skipped without cancelling the rest.
	mutating func placeRivers(height: GKNoiseMap, d20: inout D20, spawnSites: inout [XY]) {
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
				mouth = coastalRiverMouth(height: height, apart: mouths, across: source)
				if mouth == nil {
					let across = d20() < 14
						? edge.opposite
						: Edge.allCases.filter { e in e != edge && e != edge.opposite }
							.randomElement(using: &d20) ?? edge.opposite
					mouth = riverMouth(on: across, height: height, d20: &d20, apart: mouths, across: source)
						?? riverMouth(on: edge.opposite, height: height, d20: &d20, apart: mouths, across: source)
				}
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

	/// Tries the seeded edge first, then the remaining edges. Coastal maps can
	/// submerge an entire edge, which should not cancel a river when a valid
	/// inland source exists elsewhere on the map boundary.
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

	/// Lowest-lying of a few random candidates on `edge`, so mouths favor
	/// valleys without starting beside a sea shore. Mouths keep apart from
	/// other rivers' mouths, and an exit must be far enough from its `source`
	/// that the river genuinely crosses the map rather than clipping a corner.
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
				!self[p].isSea, !self[p].isSettlement,
				hasNoSeaNeighbors(at: p),
				hasNoRivers(at: p),
				mouths.allSatisfy({ xy in xy.stepDistance(to: p) >= size / 2 }),
				source.map({ xy in xy.manhattanDistance(to: p) >= size - 1 }) ?? true,
				best.map({ xy in height.value(at: p.simd) < height.value(at: xy.simd) }) ?? true
			else { return }
			best = p
		}
		return best
	}

	/// Lowest coastal land reachable far enough from `source` to form a real
	/// river. The pathfinder may enter this tile as its goal, but shoreline
	/// land is otherwise impassable, making it a terminal river mouth rather
	/// than a route that follows the coast.
	private func coastalRiverMouth(
		height: GKNoiseMap,
		apart mouths: [XY],
		across source: XY
	) -> XY? {
		var best = nil as XY?
		for p in indices where edge(at: p) == nil {
			guard
				!self[p].isSea, !self[p].isSettlement,
				touchesSea(at: p),
				p.n4.contains({ q in contains(q) && !self[q].isSea && hasNoSeaNeighbors(at: q) }),
				hasNoRivers(at: p),
				mouths.allSatisfy({ xy in xy.stepDistance(to: p) >= size / 2 }),
				source.manhattanDistance(to: p) >= size / 2,
				best.map({ xy in height.value(at: p.simd) < height.value(at: xy.simd) }) ?? true
			else { continue }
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

	/// Cost of carving a river through `xy`: low-passed height squared, so
	/// macro ridges repel the river strongly while flat ground is nearly
	/// free, plus a per-river `meander` field that bends the path even where
	/// the terrain is flat, and a penalty for hugging the map border. Shoreline
	/// land is impassable except for the selected terminal mouth, so a river
	/// can meet the sea but cannot run along it. Land next to an existing river
	/// is also impassable so parallel rivers keep a gap — a tributary
	/// (`mouth == nil`) instead pays a penalty there and terminates on the
	/// first river tile it touches.
	private func riverStep(to xy: XY, mouth: XY?, height: GKNoiseMap, meander: GKNoiseMap, salt: UInt64) -> UInt32? {
		guard contains(xy), !self[xy].isSea, !self[xy].isSettlement else { return nil }
		if !hasNoSeaNeighbors(at: xy), mouth.map({ $0 == xy }) != true { return nil }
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

	/// Per-tile jitter hashed from coordinates and a per-river salt — meander
	/// that doesn't depend on RNG draw order, so carving stays reproducible
	/// for a given seed.
	private func wiggle(_ xy: XY, _ salt: UInt64) -> UInt32 {
		var mix = D20(seed: salt &+ UInt64(bitPattern: Int64(xy.y &* 64 &+ xy.x)))
		return UInt32(mix.next() & 3)
	}

	private func hasNoRivers(at xy: XY) -> Bool {
		!xy.n8.contains { self[$0].isRiver }
	}

	func hasNoSeaNeighbors(at xy: XY) -> Bool {
		!xy.n8.contains { p in self[p].isSea }
	}

	private func touchesSea(at xy: XY) -> Bool {
		xy.n4.contains { p in self[p].isSea }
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
