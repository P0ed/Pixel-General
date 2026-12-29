public struct Scenario {
	public static var spawnOptions: [4 of XY] {
		[XY(0, 3), XY(3, 3), XY(0, 0), XY(3, 0)]
	}

	public var players: [Player] {
		didSet {
			for i in spawns.indices where !players.indices.contains(i) || !players[i].alive {
				spawns[i] = nil
			}
		}
	}
	public var symmetry: Bool
	public var spawns: [4 of XY?]
	public var cityLevel: Int
	public var seed: Int

	public init(
		players: [Player] = [.init(id: .one, race: .human, type: .human), .init(id: .two, race: .elf)],
		spawns: [4 of XY?] = .init(repeating: nil),
		cityLevel: Int = 0, seed: Int = 0, symmetry: Bool = false
	) {
		self.players = players
		self.symmetry = symmetry
		self.spawns = spawns
		self.cityLevel = cityLevel
		self.seed = seed
	}

	public var symmetric: Bool { symmetry && players.count(where: { $0.alive }) != 3 }

	public var valid: Bool {
		let active = players.filter(\.alive)
		return players.count <= 4 && !active.contains { $0.id == .none }
			&& Set(active.map(\.id)).count == active.count && Set(active.map(\.team)).count >= 2
	}

	public func makeSim() -> TACState { TACState(new: self) }

	public func availableSpawns(for seat: Int) -> [XY] {
		Array(Self.spawnOptions).filter { option in
			!players.indices.contains { i in i != seat && players[i].alive && spawns[i] == option }
		}
	}

	var startingUnits: [Unit] {
		players.filter(\.alive).flatMap { player in
			let models = player.race.models
			return [0, 1, 2, 0, 1, 2, 3, 4, 0, 1, 2, 0, 1, 2, 3, 4].map {
				Unit(model: models[$0], owner: player.id, level: player.baseLevel)
			}
		}
	}

	var resolvedSpawnPoints: [XY] {
		var d20 = D20(seed: seed)
		var pool = Array(Self.spawnOptions)
		let selected: [XY?] = players.indices.filter { players[$0].alive }.map { i in
			guard let pick = spawns[i], let index = pool.firstIndex(of: pick) else { return nil }
			return pool.remove(at: index)
		}
		pool.shuffle(using: &d20)
		return selected.map { $0 ?? pool.removeFirst() }
	}

	static var quarterCity: XY { XY(4, 4) }

	static func inCorner(_ corner: XY, tile: XY) -> XY {
		XY(corner.x == 0 ? tile.x : 31 - tile.x, corner.y == 0 ? tile.y : 31 - tile.y)
	}
}

public extension XY {

	func cellCenter(size: Int) -> XY {
		let width = size / 4
		return XY(x * width + width / 2, y * width + width / 2)
	}
}
