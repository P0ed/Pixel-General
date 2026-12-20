import GameplayKit

extension Map where Element == Terrain {
	mutating func generateTerrain(
		height: GKNoiseMap,
		humidity: GKNoiseMap
	) -> SetXY {
		indices.forEach { xy in
			self[xy] = landTerrain(at: xy, height: height, humidity: humidity)
		}
		return reduceIslands()
	}

	func landTerrain(
		at xy: XY,
		height: GKNoiseMap,
		humidity: GKNoiseMap
	) -> Terrain {
		Terrain(
			height: height.value(at: xy.simd),
			humidity: humidity.value(at: xy.simd)
		)
	}

	/// 4-connected component of `passable` tiles grown from `seeds`, extending
	/// `visited` with every tile reached.
	func flood(from seeds: [XY], visited: inout SetXY, passable: (XY) -> Bool) -> [XY] {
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

	/// The largest contiguous landmass is the mainland. Other components are
	/// islands: tiny ones are submerged to keep the coast readable, while any
	/// larger retained islands are left out of the mask returned to settlement
	/// placement.
	private mutating func reduceIslands() -> SetXY {
		var visited = SetXY.empty
		var landmasses = [] as [[XY]]
		for start in indices where !self[start].isSea && !visited[start] {
			landmasses.append(flood(from: [start], visited: &visited) { !self[$0].isSea })
		}
		guard let mainlandIndex = landmasses.indices.max(by: { a, b in
			landmasses[a].count < landmasses[b].count
		}) else { return .empty }

		let minimumIslandArea = max(6, count / 96)
		for index in landmasses.indices
			where index != mainlandIndex && landmasses[index].count < minimumIslandArea {
			landmasses[index].forEach { xy in self[xy] = .sea }
		}
		return SetXY(landmasses[mainlandIndex])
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
		case 0.3 ..< 0.7: humidity > height ? .forest : .rough
		case 0.7 ..< 0.85: .rough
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
