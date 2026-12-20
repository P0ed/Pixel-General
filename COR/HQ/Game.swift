public enum BattleResult: Equatable, Codable, Sendable {
	case victory(Team)
	case draw
	case abandoned

	private enum CodingKeys: String, CodingKey {
		case victory = "victory", draw = "draw", abandoned = "abandoned"
	}
}

public struct Game: ~Copyable {
	public private(set) var hq: HQState
	public private(set) var tac: TACState

	public init(country: Country) {
		self.init(hq: .new(country: country), tac: .empty)
	}

	init(hq: consuming HQState, tac: consuming TACState) {
		self.hq = hq
		self.tac = tac
	}

	public mutating func start(_ scenario: Scenario) {
		let active = scenario.players.filter(\.alive)
		guard tac.isFinished, active.first?.country == hq.country, active.count <= 4,
		      Set(active.map(\.country)).count == active.count, !active.contains(where: { $0.country == .none })
		else { return }
		var setup = scenario
		setup.units = hq.units.compactMap { $0.alive ? $0 : nil }
			+ active.dropFirst().flatMap { [Unit].base($0.country, lvl: $0.baseLevel) }
			+ active.flatMap { [Unit].aux($0.country, lvl: $0.baseLevel) }
		tac = TACState(new: setup)
	}

	public mutating func reduce(_ action: HQAction) {
		guard tac.isFinished else { return }
		hq.reduce(action)
	}

	public mutating func reduce(_ action: Action) -> [Event] {
		let events = tac.reduce(action)
		if case .finished(let result) = events.last {
			if result == .victory(hq.country.team) { hq.player.prestige.increment(by: 600) }
			hq.units = tac.survivingRoster(for: hq.country)
		}
		return events
	}
}
