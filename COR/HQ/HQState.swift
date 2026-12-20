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

	var country: Country { player.country }

	var shop: [Unit] { Shop(country: country).units }
}
