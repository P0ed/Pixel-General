public extension TACState {
	func uidAt(_ xy: XY) -> UID { unitsMap[xy] }

	func unitAt(_ xy: XY) -> Unit? {
		let uid = uidAt(xy)
		return uid == .none ? nil : units[uid]
	}

	internal mutating func indexSettlements() {
		settlements = .empty
		for xy in map.indices where map[xy].isSettlement {
			settlements[xy] = true
		}
	}

	func hasBuildings(near id: UID) -> Bool {
		let u = units[id]
		return position[id.index].c5.contains { xy in
			map[xy].isSettlement
			&& control[xy] == u.country
			&& (map[xy] == .airfield) == u.isAir
		}
	}

	func neighbors(at position: XY) -> CArray<8, UID> {
		let n8 = position.n8
		var result = CArray<8, UID>(tail: .none)
		for i in n8.indices {
			let uid = unitsMap[n8[i]]
			if uid != .none { result.add(uid) }
		}
		return result
	}

	internal func canAct(_ id: UID) -> Bool {
		!isFinished && !offMap(unit: id) && units[id].country == country
	}

	func offMap(unit id: UID) -> Bool {
		!units.indices.contains(id.index) || !units[id].alive || unitsMap[position[id]] != id
	}
}
