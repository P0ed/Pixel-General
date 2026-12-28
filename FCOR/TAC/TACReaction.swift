@frozen public enum Action: Equatable {
	case move(UID, XY)
	case face(UID, Facing)
	case attack(UID, UID)
	case rest(UID)
	case purchase(UnitModel, at: XY)
	case end
	case abandon
}

@frozen public enum Event {
	case spawn(UID)
	case move(UID, Path)
	case face(UID, Facing)
	case fire(UID, UID, UInt8, UInt8)
	case firstStrike(XY)
	case support(UID)
	case retreat(UID, Path)
	case update(UID)
	case end
}

public extension TACState {
	static let totalUnitLimit = 48

	func canFace(_ id: UID) -> Bool { canAct(id) && !units[id].facingLocked }

	func replacements(for id: UID) -> (hp: UInt8, cost: UInt16)? {
		guard canAct(id), units[id].untouched else { return nil }
		let u = units[id], xy = position[id]
		let limit: UInt8 = settlements[xy] && control[xy] == player.id ? 5 : 3
		var hp = min(limit, u.maxHP - u.hp)
		while hp > 0 {
			let cost = UInt16(hp) * u.stats.cost / 32
			if cost <= player.prestige { return (hp, cost) }
			hp -= 1
		}
		return nil
	}

	func shopUnits(at xy: XY) -> [Unit] {
		guard !isFinished, settlements[xy], control[xy] == player.id, unitsMap[xy] == .none,
			!engaged(at: xy, team: player.team),
			units.count(where: { $0.alive && $0.owner == player.id }) < Self.totalUnitLimit else { return [] }
		return player.race.models.map { Unit(model: $0, owner: player.id, level: player.baseLevel) }
	}

	mutating func reduce(_ action: Action) -> [Event] {
		guard !isFinished else { return [] }
		var events: [Event] = []
		switch action {
		case .attack(let src, let dst):
			guard canAttack(src: src, dst: dst) else { return [] }
			attack(src: src, dst: dst, into: &events)
		case .move(let id, let xy): move(unit: id, to: xy, into: &events)
		case .face(let id, let facing):
			guard canFace(id), units[id].facing != facing else { return [] }
			units[id].facing = facing
			events.append(.face(id, facing))
		case .rest(let id):
			guard let heal = replacements(for: id) else { return [] }
			let loss = heal.hp * (units[id].lvl + 1)
			units[id].hp += heal.hp
			units[id].exp.decrement(by: loss)
			units[id].mp = 0
			units[id].ap = 0
			units[id].facingLocked = true
			spendPrestige(heal.cost)
			events.append(.update(id))
		case .purchase(let model, let xy):
			guard var unit = shopUnits(at: xy).first(where: { $0.model == model }),
				player.prestige >= unit.stats.cost else { return [] }
			unit.mp = 0
			unit.ap = 0
			unit.facingLocked = true
			spendPrestige(unit.stats.cost)
			statistics[playerIndex].unitsBuilt += 1
			events.append(.spawn(deploy(unit, at: xy)))
			refreshVision()
		case .end: endTurn(into: &events)
		case .abandon:
			isFinished = true
			events.append(.end)
		}
		return events
	}
}
