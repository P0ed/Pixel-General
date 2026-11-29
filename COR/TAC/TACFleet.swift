extension AI {

	final class Coast {
		let land: Map<64, Int>
		let sea: Map<64, Int>
		private let islandsBySea: [Int: Set<Int>]
		let shores: [(water: XY, beach: XY)]

		init(_ map: borrowing Map<64, Terrain>) {
			land = Self.regions(map) { !$0.isSea }
			sea = Self.regions(map) { $0.isSea || $0 == .port }
			var shores = [(XY, XY)]()
			var islands = [Int: Set<Int>]()
			for water in map.indices where sea[water] != 0 {
				for beach in water.n4 where map.contains(beach) && land[beach] != 0 && !map[beach].isWater {
					shores.append((water, beach))
					islands[sea[water], default: []].insert(land[beach])
				}
			}
			self.shores = shores
			islandsBySea = islands
		}

		private static func regions(_ map: borrowing Map<64, Terrain>, includes: (Terrain) -> Bool) -> Map<64, Int> {
			var result = Map<64, Int>(zero: 0)
			var region = 0
			var queue = [XY]()
			for start in map.indices where result[start] == 0 && includes(map[start]) {
				region += 1
				result[start] = region
				queue.removeAll(keepingCapacity: true)
				queue.append(start)
				var i = 0
				while i < queue.count {
					for next in queue[i].n8 where map.contains(next) && result[next] == 0 && includes(map[next]) {
						result[next] = region
						queue.append(next)
					}
					i += 1
				}
			}
			return result
		}

		func sailingDistances(to target: XY) -> [Int]? {
			guard sea[target] != 0 else { return nil }
			var distances = Array(repeating: -1, count: sea.count)
			var queue = [target]
			distances[target.y * sea.size + target.x] = 0
			var i = 0
			while i < queue.count {
				let p = queue[i]
				let distance = distances[p.y * sea.size + p.x] + 1
				for xy in p.n8 where sea[xy] != 0 {
					let index = xy.y * sea.size + xy.x
					if distances[index] == -1 {
						distances[index] = distance
						queue.append(xy)
					}
				}
				i += 1
			}
			return distances
		}

		func hasLanding(from ship: XY, toward goal: XY) -> Bool {
			islandsBySea[sea[ship]]?.contains(land[goal]) == true
		}
	}
}

extension TACState {

	func planFleet(_ ai: inout AI.Plan) {
		guard let coast = ai.coast else { return }
		for i in ai.roster.indices {
			let ship = ai.roster[i]
			let unit = units[ship]
			guard unit.isNaval, ai.role[ship.index] != .retreat else { continue }
			if unit.type == .cargo {
				assignTransport(ship, coast: coast, ai: &ai)
			} else {
				ai.target[ship.index] = warshipTarget(ship, coast: coast, ai: ai)
			}
		}
	}

	func navalPurchaseAdjustment(_ unit: Unit, at port: XY, ai: borrowing AI.Plan) -> Int? {
		guard unit.isNaval, let coast = ai.coast else { return 0 }
		let sea = coast.sea[port]
		let transports = ai.roster.count { units[$0].type == .cargo && coast.sea[position[$0]] == sea }
		if unit.type == .cargo {
			let waiting = ai.roster.count { uid in
				units[uid].isLand && !offMap(unit: uid) && (ai.role[uid.index] == .attack || ai.role[uid.index] == .hunt)
					&& coast.land[position[uid]] == coast.land[port]
					&& coast.land[ai.target[uid.index]] != coast.land[port]
					&& coast.hasLanding(from: port, toward: ai.target[uid.index])
			}
			return waiting > transports * 4 ? 800 : nil
		}
		let escorts = ai.roster.count { units[$0].isNaval && units[$0].type != .cargo && coast.sea[position[$0]] == sea }
		let threats = ai.enemies.count { units[$0].isNaval && coast.sea[position[$0]] == sea }
		return min(2, threats + transports) * 150 - escorts * 350
	}

	private func warshipTarget(_ ship: UID, coast: AI.Coast, ai: borrowing AI.Plan) -> XY {
		let origin = position[ship]
		let unit = units[ship]
		var target = ai.target[ship.index]
		var closest = Int.max
		for j in ai.enemies.indices {
			let enemy = ai.enemies[j]
			let p = position[enemy]
			guard units[enemy].isNaval, coast.sea[p] == coast.sea[origin], unit.atk(units[enemy]) > 0 else { continue }
			let distance = origin.stepDistance(to: p)
			if distance < closest {
				closest = distance
				target = p
			}
		}
		if closest == Int.max {
			let goal = target
			for shore in coast.shores where coast.sea[shore.water] == coast.sea[origin] {
				let distance = shore.water.stepDistance(to: goal) * 4 + origin.stepDistance(to: shore.water)
				if distance < closest {
					closest = distance
					target = shore.water
				}
			}
		}
		return target
	}

	private func assignTransport(_ ship: UID, coast: AI.Coast, ai: inout AI.Plan) {
		let origin = position[ship]
		let aboard = cargo[ship]
		var passenger = aboard
		if aboard == .none {
			var closest = Int.max
			for j in ai.roster.indices {
				let id = ai.roster[j]
				let p = position[id]
				let goal = ai.target[id.index]
				guard units[id].isLand, !offMap(unit: id), cargo[id] == .none, !ai.rendezvous[id],
					  ai.role[id.index] == .attack || ai.role[id.index] == .hunt,
					  coast.land[p] != coast.land[goal], coast.hasLanding(from: origin, toward: p),
					  coast.hasLanding(from: origin, toward: goal) else { continue }
				let distance = p.stepDistance(to: origin)
				if distance < closest { closest = distance; passenger = id }
			}
		}
		ai.target[ship.index] = origin
		guard passenger != .none else { return }
		let goal = aboard == .none ? position[passenger] : ai.target[passenger.index]
		var best = Int.max
		for shore in coast.shores where coast.sea[shore.water] == coast.sea[origin] && coast.land[shore.beach] == coast.land[goal] {
			let occupant = unitsMap[shore.beach]
			let berth = unitsMap[shore.water]
			guard occupant == passenger || occupant == .none || !isVisible(occupant),
				  berth == ship || berth == .none || !isVisible(berth),
				  map[shore.beach].moveCost(units[passenger]) <= units[passenger].mov else { continue }
			let score = shore.beach.stepDistance(to: goal) * 3 + shore.water.stepDistance(to: origin)
			if score < best {
				best = score
				ai.target[ship.index] = shore.water
				if aboard == .none { ai.target[passenger.index] = shore.beach }
			}
		}
		if best != Int.max, aboard == .none {
			ai.passenger[ship.index] = passenger
			ai.rendezvous[passenger] = true
		}
	}
}
