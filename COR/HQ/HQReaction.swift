@frozen public enum HQAction {
	case swap(Int, Int)
	case purchase(Int, Int)
	case sell(Int)
	case upgrade(Int, UnitModel)
}

public extension HQState {

	mutating func reduce(_ action: HQAction) {
		switch action {
		case .purchase(let t, let idx): purchase(t, idx)
		case .sell(let idx): sell(idx)
		case .swap(let src, let dst): swap(src, dst)
		case .upgrade(let idx, let model): upgrade(idx, model)
		}
	}

	private mutating func purchase(_ t: Int, _ idx: Int) {
		let u = shop[t]
		let cost = u.stats.cost
		guard player.prestige >= cost, !units[idx].alive else { return }

		let unit = modifying(u) { u in u.reset() }
		player.prestige.decrement(by: cost)
		units[idx] = unit
	}

	private mutating func upgrade(_ idx: Int, _ model: UnitModel) {
		let current = units[idx]
		guard current.alive,
		      Shop(country: country, tier: player.tier)
			.upgrades(for: current).contains(where: { $0.model == model })
		else { return }

		let cost = current.upgradeCost(to: model)
		guard player.prestige >= cost else { return }

		player.prestige.decrement(by: cost)
		units[idx] = current.upgraded(to: model)
	}

	private mutating func sell(_ idx: Int) {
		player.prestige.increment(by: units[idx].stats.cost / 2)
		units[idx].hp = 0x0
	}

	private mutating func swap(_ src: Int, _ dst: Int) {
		let u = units[src]
		units[src] = units[dst]
		units[dst] = u
	}
}
