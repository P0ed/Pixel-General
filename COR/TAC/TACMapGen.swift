import GameplayKit

public extension Map<64, Terrain> {

	init(seed: Int, density: Int = 1, spawns: [XY] = []) {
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
		if scenario.symmetry || scenario.mapType == .island {
			var d20 = D20(seed: scenario.seed)
			let joinedEdges: [Edge] = [.right, .top]
			let coast = scenario.mapType == .island
				? IslandShape.pick(seed: scenario.seed).coastline(size: size, seed: scenario.seed)
				: nil
			for (i, corner) in corners.enumerated() {
				var quarter = Map<32, Terrain>(zero: .field)
				let seed = i == 0 ? scenario.seed : Int(truncatingIfNeeded: d20.next())
				let land = coast.map { island in
					SetXY(quarter.indices.filter { island[Scenario.inCorner(corner, tile: $0)] })
				}
				let sites = quarter.generate(
					seed: seed, targets: targets.quarter,
					starts: [Scenario.quarterCity],
					islandLand: land, reserving: joinedEdges
				)
				if scenario.symmetry {
					for edge in joinedEdges { quarter.extendRoads(to: edge) }
				}
				for destination in scenario.symmetry ? corners : [corner] {
					copyQuarter(quarter, to: destination, restoring: occupied.contains(destination) ? [] : sites.ports)
					homes.append(Scenario.inCorner(destination, tile: sites.homes[0]))
				}
				if scenario.symmetry { break }
			}
			if !scenario.symmetry {
				connectCities(cities: homes)
			}
		} else {
			let starts = corners.map { Scenario.inCorner($0, tile: Scenario.quarterCity) }
			homes = generate(seed: scenario.seed, targets: targets, starts: starts).homes
		}
		shapeRoads()
		return occupied.map { homes[corners.firstIndex(of: $0)!] }
	}

	private mutating func copyQuarter(
		_ quarter: borrowing Map<32, Terrain>, to corner: XY, restoring portGround: [PortSite]
	) {
		for xy in quarter.indices {
			self[Scenario.inCorner(corner, tile: xy)] = quarter[xy]
		}
		for site in portGround {
			self[Scenario.inCorner(corner, tile: site.port)] = site.ground
		}
	}
}

private struct SettlementTargets {
	var settlements: Int
	var airfields: Int
	var pairs: Int
	var triples: Int
	var portsPerPlayer: Int

	init(_ density: Int) {
		(settlements, airfields, pairs, triples, portsPerPlayer) = ([
			(24, 4, 4, 0, 1),
			(32, 6, 6, 2, 2),
			(48, 8, 8, 3, 3),
			(64, 10, 10, 4, 4)
		] as [4 of _]) [min(3, max(0, density))]
	}

	var quarter: Self {
		var result = self
		result.settlements /= 4
		result.airfields = (airfields + 2) / 4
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
		islandLand: SetXY? = nil,
		reserving edges: [Edge] = []
	) -> (homes: [XY], ports: [PortSite]) {
		let noiseSize = SIMD2<Int32>(Int32(size), Int32(size))
		let seed = Int32(truncatingIfNeeded: seed)
		let height = GKNoiseMap.height(size: noiseSize, seed: seed)
		let humidity = GKNoiseMap.humidity(size: noiseSize, seed: seed &+ 1)
		var d20 = D20(seed: Int(seed))

		var mainland: SetXY
		if let islandLand {
			mainland = islandLand
			for xy in indices {
				self[xy] = islandLand[xy] ? landTerrain(at: xy, height: height, humidity: humidity) : .sea
			}
		} else {
			mainland = generateTerrain(height: height, humidity: humidity)
		}
		for edge in edges {
			forEachEdge(edge) { xy in mainland[xy] = false }
		}
		var spawnSites = starts.isEmpty ? [] : inlandSpawnSites
		placeRivers(height: height, d20: &d20, spawnSites: &spawnSites)
		let homes = starts.map { start in
			let city = spawnSites.min { $0.manhattanDistance(to: start) < $1.manhattanDistance(to: start) }!
			let airfield = XY(city.x, city.y + (start.y < size / 2 ? 1 : -1))
			self[city] = .city
			self[airfield] = .airfield
			airfield.n4.forEach { mainland[$0] = false }
			return city
		}
		let ports = islandLand == nil ? [] : portSites(mainland: mainland, home: homes[0], target: targets.portsPerPlayer)
		for site in ports {
			self[site.port] = .port
			site.port.n4.forEach { mainland[$0] = false }
		}
		let cities = placeCities(
			d20: &d20, mainland: mainland, tiles: targets.settlements - targets.airfields,
			pairs: targets.pairs, triples: targets.triples, reserved: homes + ports.map(\.city),
			spreadAcrossIsland: islandLand != nil
		)
		placeAirfields(near: cities, target: targets.airfields - homes.count, d20: &d20)
		connectCities(cities: cities.map { $0[0] })
		return (homes, ports)
	}
}
