@frozen public enum HQAction {
	case swap(Int, Int)
	case purchase(UnitModel, slot: Int)
	case sell(Int)
	case upgrade(Int, UnitModel)
}

public extension HQState {

	mutating func reduce(_ action: HQAction) {
		switch action {
		case .purchase(let model, let slot): purchase(model, slot: slot)
		case .sell(let idx): sell(idx)
		case .swap(let src, let dst): swap(src, dst)
		case .upgrade(let idx, let model): upgrade(idx, model)
		}
	}

	private mutating func purchase(_ model: UnitModel, slot: Int) {
		guard units.indices.contains(slot), !units[slot].alive,
		      var unit = shop.first(where: { $0.model == model }),
		      player.prestige >= unit.stats.cost else { return }

		unit.reset()
		player.prestige.decrement(by: unit.stats.cost)
		units[slot] = unit
	}

	private mutating func upgrade(_ idx: Int, _ model: UnitModel) {
		guard units.indices.contains(idx) else { return }
		let current = units[idx]
		guard current.alive,
		      Shop(country: country)
			.upgrades(for: current).contains(where: { $0.model == model })
		else { return }

		let cost = current.upgradeCost(to: model)
		guard player.prestige >= cost else { return }

		player.prestige.decrement(by: cost)
		units[idx] = current.upgraded(to: model)
	}

	private mutating func sell(_ idx: Int) {
		guard units.indices.contains(idx), units[idx].alive else { return }
		player.prestige.increment(by: units[idx].stats.cost / 2)
		units[idx] = .empty
	}

	private mutating func swap(_ src: Int, _ dst: Int) {
		guard units.indices.contains(src), units.indices.contains(dst) else { return }
		let u = units[src]
		units[src] = units[dst]
		units[dst] = u
	}
}
