extension TACState {

	static let coreUnitLimit = 16
	static let totalUnitLimit = 48

	public func shopUnits(at xy: XY, aux: Bool = false) -> [Unit] {
		guard !isFinished, map.contains(xy), aux || map[xy] != .port else { return [] }
		let country = country
		let counts = units.reduceAlive(into: (core: 0, total: 0)) { counts, _, unit in
			guard unit.country == country else { return }
			counts.total += 1
			if !unit[.aux] { counts.core += 1 }
		}
		guard counts.total < Self.totalUnitLimit, aux || counts.core < Self.coreUnitLimit else { return [] }

		let offers = purchaseCatalog(at: xy)
		return aux ? offers.map(\.aux) : offers
	}

	func purchaseCatalog(at xy: XY) -> [Unit] {
		let country = country
		guard map[xy].isSettlement, control[xy] == country else { return [] }

		let enemyAdjacent = neighbors(at: xy).contains { id in
			units[id].country.team != country.team && units[id].isLand
		}
		if enemyAdjacent { return [] }

		if map[xy] == .port { return Shop(country: country, tier: 2).navalUnits }
		return Shop(
			country: country,
			tier: 2,
			air: map[xy] == .airfield
		).units
	}

	mutating func buy(_ model: UnitModel, at pos: XY, aux: Bool, into events: inout [Event]) {
		guard unitsMap[pos] == .none, !units.isFull || units.contains({ !$0.alive }),
		      let template = shopUnits(at: pos, aux: aux).first(where: { $0.model == model }),
		      player.prestige >= template.stats.cost else { return }
		let unit = modifying(template) { u in
			u.reset()
			u.mp = 0
			u.ap = 0
			u.lvl += player.baseLevel
		}
		let id = spawn(unit, at: pos)
		spendPrestige(unit.stats.cost)
		statistics[playerIndex].unitsBuilt += 1
		events.append(.spawn(id))
	}
}
