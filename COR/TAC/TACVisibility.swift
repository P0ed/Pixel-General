public extension TACState {
	func vision(for id: UID) -> SetXY {
		vision(at: position[id], spot: units[id].spot)
	}

	func vision(at pos: XY, spot: UInt8) -> SetXY {
		.make { v in
			v[pos] = true
			switch spot {
			case 3: pos.n36.forEach { xy in v[xy] = true }
			default: pos.n20.forEach { xy in v[xy] = true }
			}
		}
	}

	func vision(for country: Country) -> SetXY {
		var v = units.reduceAlive(into: SetXY.empty) { v, i, u in
			if u.country.team == country.team { v.formUnion(vision(for: i.uid)) }
		}
		settlements.forEach { xy in
			guard control[xy].team == country.team else { return }
			v[xy] = true
			xy.n8.forEach { xy in v[xy] = true }
		}
		return v
	}

	internal mutating func refreshVision() {
		for i in players.indices {
			vision[i] = vision(for: players[i].country)
		}
	}

	func isVisible(_ id: UID) -> Bool {
		!offMap(unit: id) && vision[playerIndex][position[id]]
	}

	func isVisibleToHuman(_ id: UID) -> Bool {
		!offMap(unit: id) && isVisibleToHuman(position[id])
	}

	func isVisibleToHuman(_ xy: XY) -> Bool {
		players.indices.contains { i in players[i].type == .human && vision[i][xy] }
	}

	var visibleToHuman: SetXY {
		players.reduce(into: .empty) { r, i, p in
			p.type == .human ? r.combine(vision[i]) : ()
		}
	}
}
