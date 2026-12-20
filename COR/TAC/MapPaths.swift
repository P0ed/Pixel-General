extension Map where Element == Terrain {
	/// Dijkstra over 4-neighbors from `starts` until a tile satisfying
	/// `reached` is finalized, following `cost(from, to)` (`nil` =
	/// impassable). Returns the path including both endpoints.
	func shortestPath(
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

	/// Travel cost from `start` to every tile over `stepCost` terrain,
	/// flooded to exhaustion; `.max` = unreachable.
	func distances(from start: XY) -> Map<size, UInt32> {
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

	/// Core of `shortestPath`/`distances`: relaxes `dist`/`prev` outward
	/// from `start` and returns the first finalized tile satisfying
	/// `reached`, or `nil` once the flood exhausts.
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
