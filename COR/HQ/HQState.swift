public struct HQState: ~Copyable {
	public var player: Player
	public var units: [16 of Unit]

	public init(player: Player, units: [16 of Unit]) {
		self.player = player
		self.units = units
	}
}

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

	mutating func complete(_ state: inout TACState) {
		guard !state.isFinished else { return }
		let country = player.country
		player.prestige.increment(by: state.winner == player.country.team ? 600 : 0)
		units = state.survivingRoster(for: country)
		state.isFinished = true
	}

	var country: Country { player.country }

	var shop: [Unit] { Shop(country: country, tier: player.tier).units }

	func upgrades(at xy: XY) -> [Unit] {
		guard let (_, unit) = units[xy] else { return [] }
		return Shop(country: country, tier: player.tier).upgrades(for: unit)
	}
}
