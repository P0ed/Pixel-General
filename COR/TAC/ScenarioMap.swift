import Foundation

public struct ScenarioMap: Sendable {
	public enum Tile: Character, CaseIterable, Sendable {
		case field = ".", forest = "f", rough = "h", mountain = "^", trenches = "t"
		case sea = "~", river = "r", bridgeWE = "-", bridgeSN = "|", road = "+"
		case city = "C", airfield = "A", port = "P", first = "1", second = "2"

		public var colorRGB: UInt32 {
			switch self {
			case .field: 0xDAD79E
			case .forest: 0x538155
			case .rough: 0xB4976E
			case .mountain: 0x72655E
			case .trenches: 0x795133
			case .sea: 0x426F9E
			case .river: 0x60A4D9
			case .bridgeWE, .bridgeSN: 0x95532D
			case .road: 0xFFF4D8
			case .city: 0x483732
			case .airfield: 0xFFFFFF
			case .port: 0x5C466F
			case .first: 0xD64630
			case .second: 0x244DC1
			}
		}

		public var terrain: Terrain {
			switch self {
			case .field: .field
			case .forest: .forest
			case .rough: .rough
			case .mountain: .mountain
			case .trenches: .trenches
			case .sea: .sea
			case .river: .river
			case .bridgeWE: .bridgeWE
			case .bridgeSN: .bridgeSN
			case .road: .roadX
			case .city, .first, .second: .city
			case .airfield: .airfield
			case .port: .port
			}
		}
	}

	public struct Invalid: LocalizedError {
		public let message: String
		public var errorDescription: String? { message }

		init(_ message: String) { self.message = message }
	}

	public struct Draft: Equatable, Sendable {
		public var name: String
		private var tiles = Array(repeating: Tile.field, count: 64 * 64)

		public init(name: String = "") {
			self.name = name
		}

		public init(text: String) throws {
			var lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
			if lines.last?.isEmpty == true { lines.removeLast() }
			guard lines.count == 65 else { throw Invalid("Expected a name and 64 rows.") }
			name = String(lines[0])
			for (row, line) in lines.dropFirst().enumerated() {
				guard line.count == 64 else { throw Invalid("Row \(row + 1) must contain 64 tiles.") }
				for (column, symbol) in line.enumerated() {
					guard let tile = Tile(rawValue: symbol) else {
						throw Invalid("Unknown tile ‘\(symbol)’ at row \(row + 1), column \(column + 1).")
					}
					self[XY(column, 63 - row)] = tile
				}
			}
		}

		public subscript(xy: XY) -> Tile {
			get { tiles[xy.y * 64 + xy.x] }
			set { tiles[xy.y * 64 + xy.x] = newValue }
		}

		public mutating func paint(_ tile: Tile, at xy: XY) {
			if tile == .first || tile == .second {
				for i in tiles.indices where tiles[i] == tile { tiles[i] = .city }
			}
			self[xy] = tile
		}

		fileprivate var terrain: Map<64, Terrain> {
			var map = Map<64, Terrain>(zero: .field)
			for xy in map.indices { map[xy] = self[xy].terrain }
			return map
		}
	}

	public let draft: Draft
	public let starts: [XY]
	public var name: String { draft.name }

	public init(text: String) throws {
		try self.init(Draft(text: text))
	}

	public init(_ draft: Draft) throws {
		guard !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
			  !draft.name.contains(where: \.isNewline) else { throw Invalid("Enter a single-line map name.") }
		let map = draft.terrain
		let starts = try [Tile.first, .second].map { marker in
			let sites = map.indices.filter { draft[$0] == marker }
			guard sites.count == 1 else { throw Invalid("Place exactly one starting city \(marker.rawValue).") }
			return sites[0]
		}
		guard map.indices.count(where: { map[$0].isSettlement }) <= 128 else {
			throw Invalid("At most 128 city, airfield and port tiles are supported.")
		}
		guard !map.cityFootprints.contains(where: { $0.contains(starts[0]) && $0.contains(starts[1]) }) else {
			throw Invalid("The starting cities overlap. Separate their districts.")
		}
		for (seat, home) in starts.enumerated() {
			guard home.n4.contains({ map[$0] == .airfield }) else {
				throw Invalid("Starting city \(seat + 1) needs an adjacent airfield.")
			}
		}
		for xy in map.indices {
			let neighbors = xy.n4
			switch map[xy] {
			case .port:
				guard neighbors.contains({ map[$0].isSea }),
					  neighbors.contains({ map[$0] == .city }) else {
					throw Invalid("Port at \(xy) must touch both a city and the sea.")
				}
			case .bridgeWE, .bridgeSN:
				let axis = map[xy] == .bridgeWE ? 0 : 1
				for i in neighbors.indices {
					let tile = map[neighbors[i]]
					let valid = i % 2 == axis ? tile.isRoad || tile == .city : tile.isRiver || tile == map[xy]
					guard valid else { throw Invalid("Bridge at \(xy) must cross a river between two roads or cities.") }
				}
			default: break
			}
		}
		var reached = SetXY.empty
		_ = map.flood(from: [starts[0]], visited: &reached) { map[$0].hasRoad }
		if let city = map.indices.first(where: { map[$0] == .city && !reached[$0] }) {
			throw Invalid("City at \(city) needs a road to starting city 1.")
		}
		guard map.indices.count(where: { !map[$0].isWater && map[$0] != .mountain }) >= 2 * TACState.totalUnitLimit else {
			throw Invalid("Leave enough land for both armies to deploy.")
		}
		self.draft = draft
		self.starts = starts
	}

	public var terrain: Map<64, Terrain> {
		var map = draft.terrain
		map.shapeRoads()
		return map
	}

	public var text: String {
		var result = name + "\n"
		for y in (0..<64).reversed() {
			for x in 0..<64 { result.append(draft[XY(x, y)].rawValue) }
			result.append("\n")
		}
		return result
	}

	public static let bundled: [ScenarioMap] = {
		let files = Bundle.module.urls(forResourcesWithExtension: "pgmap", subdirectory: "Scenarios") ?? []
		return files.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { url in
			do {
				return try ScenarioMap(text: String(contentsOf: url, encoding: .utf8))
			} catch {
				print("Skipping \(url.lastPathComponent) — \(error.localizedDescription)")
				return nil
			}
		}
	}()
}
