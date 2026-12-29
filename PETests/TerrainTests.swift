import Testing
import SpriteKit
import CORE
import GFX
@testable import PE

extension PETests {
	@Test func battlefieldRows() throws {
		let scene = TACScene(size: CGSize(width: 512, height: 320))
		let nodes = try #require(scene.nodes)
		let rows = nodes.map.rows
		let set = TerrainTiles.shared.tileSet
		#expect(scene.children.count { $0 is SKTileMapNode } == 63)
		#expect(rows.count == 63 && set.type == .grid)
		#expect(set.tileGroups.count == 152)
		#expect(rows.reduce(0) { $0 + $1.numberOfColumns * $1.numberOfRows } == 1024)
		for (layer, row) in rows.enumerated() {
			#expect(row.tileSet === set && row.numberOfRows == 1)
			#expect(row.numberOfColumns == 32 - abs(layer - 31))
			#expect(row.tileSize == .tile3D && row.anchorPoint == .footprint)
		}
		let map = BattleMap<Terrain>(seed: 0)
		for xy in map.indices {
			let row = rows[xy.x - xy.y + 31]
			let column = min(xy.x, xy.y)
			let center = row.centerOfTile(atColumn: column, row: 0) + row.position
			#expect(center == xy.point + CGPoint(x: 0, y: 16))
			let tile = TerrainTiles.shared[map[xy], xy.tileVariant]
			#expect(row.tileDefinition(atColumn: column, row: 0)?.textures.first === tile.normalTexture)
			let hit = nodes.map.tile(at: map.point(at: xy), in: map)
			#expect(hit == .tile(xy))
		}

		nodes.camera.position = XY(27,4).point
		scene.didFinishUpdate()
		#expect(rows[43].isHidden && !rows[44].isHidden)
		nodes.camera.position = XY(29,9).point
		nodes.camera.setScale(1.7)
		scene.didFinishUpdate()
		#expect(rows[33].isHidden && !rows[34].isHidden)
		nodes.camera.setScale(4)
		scene.didFinishUpdate()
		#expect(!rows[33].isHidden && !rows[43].isHidden)
	}

	@Test func titleDiorama() throws {
		let title = MenuNodes.makeTitle()
		let board = try #require(title.children.first { !($0 is PixelTextNode) })
		let sprites = board.children.compactMap { $0 as? SKSpriteNode }
		let hill = TerrainTiles.shared[.hill, .first].normalTexture
		let ground = try #require(sprites.first { $0.texture === hill })
		#expect(sprites.contains { $0.position == ground.position + CGPoint(x: 0, y: 4) })
		#expect(sprites.contains { $0.texture === TerrainTiles.shared[.bridgeWE, .first].normalTexture })
	}

	private func pixels(_ texture: SKTexture) throws -> Data {
		let image = texture.cgImage()
		try #require(image.width == 64 && image.height == 64)
		let rgba = CGImage.draw(size: .tile3D) { ctx in
			ctx.draw(image, in: CGRect(origin: .zero, size: .tile3D))
		}
		return try #require(rgba.dataProvider?.data) as Data
	}

	@Test func lightSurfaceNoise() throws {
		for terrain in [Terrain.field, .river, .forest, .hill, .mountain] {
			var samples = Set<[UInt8]>()
			for variant in Tiles.Variant.allCases {
				let rgba = try pixels(TerrainTiles.shared[terrain, variant].normalTexture)
				let patch = (41..<47).flatMap { y in
					(27..<37).map { x in rgba[(y * 64 + x) * 4] }
				}
				let range = Int(try #require(patch.max())) - Int(try #require(patch.min()))
				#expect(1...9 ~= range)
				#expect(samples.insert(patch).inserted)
			}
		}
	}

	@Test func shadedTiles() throws {
		for terrain in [Terrain.city, .bridgeSN, .mountain, .forest, .hill] {
			let tile = TerrainTiles.shared[terrain, .first]
			let fog = try #require(tile.shaded.rules.first?.tileDefinitions.first?.textures.first)
			let normal = try pixels(tile.normalTexture)
			let shaded = try pixels(fog)
			let matches = normal.indices.allSatisfy { i in
				if i % 4 == 3 { return normal[i] == shaded[i] }
				return abs(Int(normal[i]) / 2 - Int(shaded[i])) <= 1
			}
			#expect(matches, "Fog preserves the silhouette and halves the color of \(terrain)")
		}
	}

	@Test func groundPicking() throws {
		let nodes = MapNodes(root: SKNode(), size: 32)
		var map = BattleMap<Terrain>(zero: .field)
		let xy = XY(15,15)
		for terrain in Terrain.allCases {
			let offset: CGFloat = switch terrain {
			case .mountain: 8
			case .hill: 4
			default: 0
			}
			#expect(terrain.point(at: xy) == xy.point + CGPoint(x: 0, y: offset))
		}
		map[xy] = .mountain
		for point in [CGPoint(x: 0, y: 22), CGPoint(x: 29, y: 6.5), CGPoint(x: 6, y: -10.5)] {
			let hit = nodes.tile(at: xy.point + point, in: map)
			#expect(hit == .tile(xy))
		}
		let outside = nodes.tile(at: CGPoint(x: -33, y: 0), in: map)
		#expect(outside == nil)

		let canvas = Canvas.fantasy
		let base = Tiles.surface(on: canvas)
		let center = canvas.project(Volume.center)
		let decorations: [(Terrain, Model)] = [
			(.city, FantasyTerrain.city(variant: xy.tileVariant)),
			(.bridgeWE, FantasyTerrain.bridge(along: .x)),
			(.bridgeSN, FantasyTerrain.bridge(along: .y))
		]
		for (terrain, model) in decorations {
			let art = Renderer.fantasy.render(model)
			map[xy] = .field
			guard let i = art.alpha.indices.first(where: { art.alpha[$0] > 0 && base.alpha[$0] == 0 }) else {
				#expect(zip(art.alpha, base.alpha).allSatisfy { $0 <= $1 }, "\(terrain) stays inside the tile footprint")
				continue
			}
			let point = xy.point + CGPoint(
				x: CGFloat(i % canvas.width) + 0.5 - CGFloat(center.x),
				y: CGFloat(center.y) - CGFloat(i / canvas.width) - 0.5
			)
			let below = nodes.tile(at: point, in: map)
			#expect(below != nil && below != .tile(xy))
			map[xy] = terrain
			let through = nodes.tile(at: point, in: map)
			#expect(through == below)
		}
	}

	@Test func lightingAndVisibility() throws {
		let scene = TACScene(size: CGSize(width: 800, height: 480))
		let nodes = try #require(scene.nodes)
		let home = XY(4,4), away = XY(27,27)
		var map = BattleMap<Terrain>(zero: .field)
		map[home] = .city
		map[away] = .city
		let players = [
			Player(id: .one, race: .human, type: .human), Player(id: .two, race: .elf, type: .human)
		]
		var state = TACState(map: map, players: players, cities: [(home,.one),(away,.two)],
			units: [.init(model: .archer, owner: .one), .init(model: .warden, owner: .two)])
		var ui = UIState()
		func group(_ xy: XY) -> SKTileGroup? {
			nodes.map.rows[xy.x - xy.y + 31].tileGroup(atColumn: min(xy.x, xy.y), row: 0)
		}
		let local = TerrainTiles.shared[.city, home.tileVariant]
		let enemy = TerrainTiles.shared[.city, away.tileVariant]
		nodes.reload(state)
		#expect(group(home) === local.normal && group(away) === enemy.shaded)
		ui.selectable = SetXY([away])
		nodes.update(state, ui)
		#expect(group(home) === local.shaded && group(away) === enemy.normal)
		#expect(nodes.units[0]?.isHidden == false && nodes.units[1]?.isHidden == true)
		ui.selectable = nil
		nodes.update(state, ui)
		#expect(group(home) === local.normal && group(away) === enemy.shaded)
		_ = state.reduce(.end)
		nodes.update(state, ui)
		#expect(group(home) === local.shaded && group(away) === enemy.normal)
		#expect(nodes.units[0]?.isHidden == true && nodes.units[1]?.isHidden == false)
		nodes.reload(.empty)
		let backdrop = BattleMap<Terrain>(seed: 0)
		#expect(group(home) === TerrainTiles.shared[backdrop[home], home.tileVariant].normal)
		nodes.reload(state)
		#expect(group(home) === local.shaded && group(away) === enemy.normal)
	}

	@Test func raisedUnitsAndSelection() throws {
		let start = XY(8,8), bridge = XY(9,8), peak = XY(9,9)
		var map = BattleMap<Terrain>(zero: .field)
		map[start] = .hill
		map[bridge] = .bridgeWE
		map[peak] = .mountain
		let state = TACState(map: map, players: Scenario().players, cities: [],
			units: [.init(model: .spearman, owner: .one)], homes: [.one: start])
		let scene = TACScene(size: CGSize(width: 800, height: 480))
		let nodes = try #require(scene.nodes)
		nodes.reload(state)
		let ui = UIState(cursor: peak, camera: peak, selectedUnit: 0.uid)
		nodes.update(state, ui)
		let unit = try #require(nodes.units[0])
		#expect(unit.position == start.point + CGPoint(x: 0, y: 4))
		#expect(nodes.map.selection.position == unit.position && !nodes.map.selection.isHidden)
		#expect(nodes.map.cursor.position == peak.point + CGPoint(x: 0, y: 8))
		let shadow = try #require(unit.body?.children.first)
		#expect(shadow.convert(.zero, to: scene) == unit.position)
		var path = Path(count: 3, path: .init(repeating: start))
		path.path[1] = bridge
		path.path[2] = peak
		nodes.finish(.move(0.uid, path), state)
		#expect(unit.position == nodes.map.cursor.position)
		#expect(abs(unit.zPosition - nodes.map.zPosition(at: peak)) < 0.0001)
		path.path[0] = peak
		path.count = 2
		nodes.finish(.retreat(0.uid, path), state)
		#expect(unit.position == bridge.point)
		#expect(abs(unit.zPosition - nodes.map.zPosition(at: bridge)) < 0.0001)
	}
}
