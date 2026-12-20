extension AI {
	final class CoastCache {
		var coast: Coast?
	}

	final class Coast {
		let land: BattleMap<Int>
		let sea: BattleMap<Int>
		private let islandsBySea: [Int: Set<Int>]
		let shores: [(water: XY, beach: XY)]

		init(_ map: borrowing BattleMap<Terrain>) {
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

		private static func regions(_ map: borrowing BattleMap<Terrain>, includes: (Terrain) -> Bool) -> BattleMap<Int> {
			var result = BattleMap<Int>(zero: 0)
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

extension TACState {
	func disembark(_ ai: borrowing AI.Plan) -> Action? {
		var bestTransport: UID = .none
		var bestTile = XY.zero
		var bestScore = Int.min

		ai.roster.forEach { _, transport in
			let cargoID = cargo[transport.index]
			guard cargoID != .none, !offMap(unit: transport), units[transport][.transport] else { return }
			let goal = ai.target[cargoID.index]
			let close = position[transport].stepDistance(to: goal) <= 7
			let n4 = position[transport].n4
			for i in n4.indices where canDisembark(unit: transport, to: n4[i]) {
				let xy = n4[i]
				let capture = map[xy] == .city && control[xy].team != country.team
				if units[transport].type == .cargo, let coast = ai.coast {
					guard coast.land[xy] == coast.land[goal], map[xy].moveCost(units[cargoID]) <= units[cargoID].mov else { continue }
				} else if !close && !capture { continue }
				var score = -xy.stepDistance(to: goal) * 20
				if capture { score += 5_000 }
				score += movementTileScore(xy, for: cargoID, toward: goal, ai: ai)
				if score > bestScore {
					bestScore = score
					bestTransport = transport
					bestTile = xy
				}
			}
		}
		return bestTransport == .none ? nil : .disembark(bestTransport, bestTile)
	}

	func embark(_ ai: borrowing AI.Plan) -> Action? {
		for i in ai.order.indices {
			let uid = ai.order[i]
			let u = units[uid]
			let passenger = ai.passenger[uid.index]
			if passenger != .none, canEmbark(unit: passenger, transport: uid) {
				return .embark(passenger, uid)
			}
			guard !ai.rendezvous[uid], !offMap(unit: uid), u.transportable, u.canMove, cargo[uid] == .none else { continue }
			let goal = ai.target[uid.index]
			guard position[uid].stepDistance(to: goal) >= Int(u.mov) * 6 + 5 else { continue }
			let n4 = position[uid].n4
			for k in n4.indices {
				let transport = unitsMap[n4[k]]
				guard transport != .none, units[transport].type != .cargo,
					  canEmbark(unit: uid, transport: transport) else { continue }
				if units[transport].isLand, let coast = ai.coast, coast.land[position[uid]] != coast.land[goal] { continue }
				return .embark(uid, transport)
			}
		}
		return nil
	}
}
