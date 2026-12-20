import Foundation

private enum SnapshotError: Error { case invalid }

public extension Game {
	func snapshot() throws -> Data {
		let encoder = PropertyListEncoder()
		encoder.outputFormat = .binary
		return try encoder.encode(Snapshot(self))
	}

	init(snapshot data: Data) throws {
		guard data.count <= 1_000_000, data.starts(with: "bplist00".utf8) else { throw SnapshotError.invalid }
		let snapshot = try PropertyListDecoder().decode(Snapshot.self, from: data)
		try snapshot.validate()
		self.init(
			hq: HQState(player: snapshot.player, units: .init(head: snapshot.roster, tail: .empty)),
			tac: TACState(restoring: snapshot)
		)
	}
}

private struct Snapshot: Codable {
	struct Piece: Codable {
		let unit: Unit
		let position: XY
		let cargo: UID
		let deployed: Bool
	}

	let version: Int
	let player: Player
	let roster: [Unit]
	let size: Int
	let terrain: [Terrain]
	let control: [Country]
	let players: [Player]
	let statistics: [Statistics]
	let vision: [[UInt64]]
	let pieces: [Piece]
	let turn: UInt32
	let seed: UInt64
	let objective: Objective
	let result: BattleResult?

	init(_ game: borrowing Game) {
		version = 1
		player = game.hq.player
		roster = Array(game.hq.units)
		size = game.tac.map.size
		terrain = game.tac.map.indices.map { game.tac.map[$0] }
		control = game.tac.map.indices.map { game.tac.control[$0] }
		players = game.tac.players.map { _, player in player }
		statistics = game.tac.players.indices.map { game.tac.statistics[$0] }
		vision = game.tac.players.indices.map { game.tac.vision[$0].rows }
		pieces = game.tac.units.map { i, unit in
			Piece(unit: unit, position: game.tac.position[i], cargo: game.tac.cargo[i], deployed: !game.tac.offMap(unit: i.uid))
		}
		turn = game.tac.turn
		seed = game.tac.d20.seed
		objective = game.tac.objective
		result = game.tac.result
	}

	func validate() throws {
		guard version == 1, size == 64, terrain.count == size * size, control.count == terrain.count,
		      terrain.count(where: { $0.isSettlement }) <= 128,
		      roster.count == 16, player.country != .none, player.alive, player.type == .human,
		      roster.allSatisfy({ $0 == .empty || ($0.valid && $0.country == player.country && $0.alive && !$0[.aux]) }),
		      (1...4).contains(players.count), pieces.count <= 192,
		      statistics.count == players.count, vision.count == players.count,
		      vision.allSatisfy({ $0.count == size }), turn < UInt32.max - 4,
		      players.allSatisfy({ $0.baseLevel <= 3 && $0.incomeMultiplier <= 14 })
		else { throw SnapshotError.invalid }

		let countries = Set(players.map(\.country))
		let idle = players.count == 1 && players[0].country == .none
		guard countries.count == players.count, control.allSatisfy({ $0 == .none || countries.contains($0) }),
		      idle ? pieces.isEmpty && result == nil && !players[0].alive && turn == 0
		           : !countries.contains(.none) && players[0].country == player.country,
		      idle || result != nil || players[Int(turn) % players.count].alive
		else { throw SnapshotError.invalid }
		if let defender = objective.defender, defender == .none { throw SnapshotError.invalid }
		if case .victory(let team) = result, team == .none || !players.contains(where: { $0.country.team == team }) {
			throw SnapshotError.invalid
		}

		for country in countries {
			let roster = pieces.filter { $0.unit.alive && $0.unit.country == country }
			guard roster.count <= TACState.totalUnitLimit,
			      roster.count(where: { !$0.unit[.aux] }) <= TACState.coreUnitLimit
			else { throw SnapshotError.invalid }
		}

		var occupied = Set<XY>()
		for (i, piece) in pieces.enumerated() {
			let unit = piece.unit
			guard unit.valid, countries.contains(unit.country), piece.position.clamped(size) == piece.position,
			      !piece.deployed || (unit.alive && occupied.insert(piece.position).inserted)
			else { throw SnapshotError.invalid }
			if piece.deployed {
				let tile = terrain[piece.position.y * size + piece.position.x]
				guard unit.isAir || (unit.isNaval ? tile.isSea || tile == .port : !tile.isSea)
				else { throw SnapshotError.invalid }
			}
			if piece.cargo == .none {
				guard piece.deployed == unit.alive else { throw SnapshotError.invalid }
			} else {
				guard unit.alive, pieces.indices.contains(piece.cargo.index) else { throw SnapshotError.invalid }
				let other = pieces[piece.cargo.index]
				guard other.cargo == i.uid, other.deployed != piece.deployed, other.position == piece.position,
				      !piece.deployed || unit.canCarry(other.unit)
				else { throw SnapshotError.invalid }
			}
		}
	}
}

private extension Unit {
	var valid: Bool {
		model != .none && hp <= maxHP && ap <= maxAP && mp <= maxMP && ammo <= maxAmmo
			&& ent <= 64 && bits.rawValue < 16 && skills.rawValue < 256
	}
}

private extension TACState {
	init(restoring snapshot: Snapshot) {
		map = .init(zero: .field)
		control = .init(zero: .none)
		unitsMap = .init(zero: .none)
		players = .init(head: snapshot.players, tail: .none)
		statistics = .init(head: snapshot.statistics, tail: .init())
		vision = .init(head: snapshot.vision.map(SetXY.init(rows:)), tail: .empty)
		units = .init(head: snapshot.pieces.map(\.unit), tail: .empty)
		position = .init(head: snapshot.pieces.map(\.position), tail: .zero)
		cargo = .init(head: snapshot.pieces.map(\.cargo), tail: .none)
		turn = snapshot.turn
		d20 = D20(seed: snapshot.seed)
		objective = snapshot.objective
		result = snapshot.result
		for (i, xy) in map.indices.enumerated() {
			map[xy] = snapshot.terrain[i]
			control[xy] = snapshot.control[i]
		}
		indexSettlements()
		for i in units.indices where snapshot.pieces[i].deployed { unitsMap[position[i]] = i.uid }
	}
}
