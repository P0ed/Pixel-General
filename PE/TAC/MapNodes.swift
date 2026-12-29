import SpriteKit
import CORE
import GFX

@MainActor
struct MapNodes {
	let rows: [SKTileMapNode]
	let cursor: SKSpriteNode
	let selection: SKSpriteNode
	private let size: Int

	init(root: SKNode, size: Int) {
		self.size = size
		let tiles = TerrainTiles.shared.tileSet
		rows = (1 - size ..< size).map { d in
			let row = SKTileMapNode(tileSet: tiles, columns: size - abs(d), rows: 1, tileSize: .tile3D)
			row.enableAutomapping = false
			row.anchorPoint = .footprint
			row.position = CGPoint(
				x: CGFloat(size - 1) * CGSize.tile.width / 2,
				y: CGFloat(-d) * CGSize.tile.height / 2
			)
			row.zPosition = CGFloat(d + size - 1)
			root.addChild(row)
			return row
		}

		func addCursor(_ texture: SKTexture) -> SKSpriteNode {
			let sprite = SKSpriteNode(texture: texture)
			sprite.anchorPoint = .footprint
			root.addChild(sprite)
			return sprite
		}
		cursor = addCursor(.cursor)
		selection = addCursor(.selection)
		selection.isHidden = true
	}

	func tile(at point: CGPoint, in map: borrowing BattleMap<Terrain>) -> Input? {
		let width = Canvas.fantasy.width
		for layer in rows.indices.reversed() {
			let frame = rows[layer].frame
			guard frame.contains(point) else { continue }
			let x = Int(point.x - frame.minX)
			let y = Canvas.fantasy.height - 1 - Int(point.y - frame.minY)
			let column = x / width
			let d = layer - size + 1
			let xy = XY(column + max(d, 0), column + max(-d, 0))
			if TerrainTiles.shared.contains(map[xy], x: x % width, y: y) { return .tile(xy) }
		}
		return nil
	}

	private func layer(at xy: XY) -> Int { xy.x - xy.y + size - 1 }

	func setTile(_ terrain: Terrain, at xy: XY, lit: Bool) {
		let tile = TerrainTiles.shared[terrain, xy.tileVariant]
		rows[layer(at: xy)].setTileGroup(lit ? tile.normal : tile.shaded, forColumn: min(xy.x, xy.y), row: 0)
	}

	func zPosition(at xy: XY) -> CGFloat {
		CGFloat(layer(at: xy)) + 0.6
	}

	func update(cursor: XY, selected: XY?, in map: borrowing BattleMap<Terrain>) {
		self.cursor.position = map.point(at: cursor)
		self.cursor.zPosition = zPosition(at: cursor) + 0.1
		selection.isHidden = selected == nil
		if let selected {
			selection.position = map.point(at: selected)
			selection.zPosition = zPosition(at: selected) + 0.15
		}
	}
}

extension Map where Element == Terrain {
	func point(at xy: XY) -> CGPoint {
		self[xy].point(at: xy)
	}
}
