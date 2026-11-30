public extension HQState {

	static func new(country: Country) -> HQState {
		HQState(
			player: Player(country: country, type: .human),
			units: .init(
				head: modifying(.base(country)) { base in
					base.modifyEach { u in u.reset() }
				},
				tail: .empty
			)
		)
	}

	mutating func complete(_ state: borrowing TACState) {
		let country = player.country
		player.prestige.increment(by: state.winner == player.country.team ? 600 : 0)
		units = state.survivingRoster(for: country)
	}
}
