struct PortSite {
	var port: XY
	var city: XY
	var ground: Terrain
}

extension Map where Element == Terrain {
	var inlandSpawnSites: [XY] {
		indices.filter { xy in
			!xy.s9.contains { !contains($0) || self[$0].isWater || self[$0].isBridge }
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

	func portSites(mainland: SetXY, home: XY, target: Int) -> [PortSite] {
		let spacing = max(2, size / 8)
		func isOpen(_ xy: XY) -> Bool {
			mainland[xy] && !self[xy].isWater && !self[xy].isSettlement
		}

		var candidates: [PortSite] = []
		for port in indices where isOpen(port) {
			let neighbors = port.n4
			guard !neighbors.contains({ !contains($0) || self[$0].isRiver }),
				neighbors.indices.count(where: { self[neighbors[$0]].isSea }) == 1 else { continue }
			for city in neighbors where isOpen(city) && city.stepDistance(to: home) >= spacing {
				guard city.n4.contains({ xy in xy != port && isOpen(xy) && self[xy] != .mountain }) else { continue }
				candidates.append(PortSite(port: port, city: city, ground: self[port]))
			}
		}
		func select(from candidates: [PortSite], sites: inout [PortSite]) -> Bool {
			if sites.count == target { return true }
			let centers = [home] + sites.map(\.port)
			let ranked = candidates.map { site in
				(site: site, distance: centers.map { site.port.stepDistance(to: $0) }.min()!)
			}.sorted { $0.distance > $1.distance }.map(\.site)
			for (index, site) in ranked.enumerated() {
				let available = ranked.dropFirst(index + 1).filter { other in
					site.port.manhattanDistance(to: other.port) > 1
					&& site.port.manhattanDistance(to: other.city) > 1
					&& site.city.manhattanDistance(to: other.port) > 1
					&& site.city.stepDistance(to: other.city) >= spacing
				}
				sites.append(site)
				if select(from: available, sites: &sites) { return true }
				sites.removeLast()
			}
			return false
		}

		var sites: [PortSite] = []
		let complete = select(from: candidates, sites: &sites)
		precondition(complete)
		return sites
	}

	mutating func placeCities(
		d20: inout D20,
		mainland: SetXY,
		tiles: Int,
		pairs: Int,
		triples: Int,
		reserved: [XY] = [],
		spreadAcrossIsland: Bool = false
	) -> [[XY]] {
		let centerTarget = tiles - pairs - 2 * triples

		var cols = 1
		while cols * (cols + 1) < centerTarget { cols += 1 }
		let rows = (centerTarget + cols - 1) / cols
		let minSpacing = max(2, size / 8)

		let margin = 1
		let span = size - 2 * margin
		// Keep the same 53-bit draw, then place the city 15–85% across its cell.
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
			&& !self[p].isWater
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
			if spreadAcrossIsland {
				let districts = cities.flatMap { $0 }
				var sites = indices.filter { isCityLand($0) && hasNoSeaNeighbors(at: $0) }.map { xy in
					(xy: xy, distance: districts.map { xy.stepDistance(to: $0) }.min() ?? .max)
				}
				while cities.count < target, let best = sites.max(by: { $0.distance < $1.distance }),
					best.distance >= minSpacing {
					let region = sites.filter { best.xy.stepDistance(to: $0.xy) < $0.distance }
					let centroid = XY(
						region.reduce(0) { $0 + $1.xy.x } / region.count,
						region.reduce(0) { $0 + $1.xy.y } / region.count
					)
					let center = region.filter { $0.distance >= minSpacing }.min {
						$0.xy.stepDistance(to: centroid) < $1.xy.stepDistance(to: centroid)
					}!.xy
					cities.append([center])
					for j in sites.indices {
						sites[j].distance = min(sites[j].distance, sites[j].xy.stepDistance(to: center))
					}
				}
			} else {
				for xy in indices where cities.count < target && isCitySite(xy, awayFrom: cities) {
					cities.append([xy])
				}
			}
		}

		for i in 0 ..< centerTarget where !spreadAcrossIsland && cities.count < centerTarget {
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

	mutating func placeAirfields(
		near cities: [[XY]], target: Int, d20: inout D20
	) {
		var remaining = target
		let districts = cities.flatMap { $0 }
		guard remaining > 0 else { return }
		let sites = cities.shuffled(using: &d20)
		for city in sites where remaining > 0 {
			guard !city.contains(where: { hasAirfield(near: $0) }) else { continue }
			if city.contains(where: { placeAirfield(near: $0, d20: &d20) }) {
				remaining -= 1
			}
		}
		// If few footprints have clear ground, use other open sites nearby.
		while remaining > 0, districts.contains(where: { placeAirfield(near: $0, d20: &d20, clearing: true) }) {
			remaining -= 1
		}
	}

	private func hasAirfield(near city: XY) -> Bool {
		city.n4.contains { ap in contains(ap) && self[ap] == .airfield }
	}

	private mutating func placeAirfield(
		near city: XY,
		d20: inout D20,
		clearing: Bool = false
	) -> Bool {
		var candidates = city.n4.compactMap { p in
			contains(p) && self[p] == .field ? p : nil
		}
		if clearing, candidates.isEmpty {
			candidates = city.n4.compactMap { p in
				contains(p) && [.forest, .rough].contains(self[p]) ? p : nil
			}
		}
		guard let ap = candidates.randomElement(using: &d20) else { return false }
		self[ap] = .airfield
		return true
	}
}
