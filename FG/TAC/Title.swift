import SpriteKit
import FCOR
import GFX

extension MenuNodes {
	static func makeTitle() -> SKNode {
		let root = SKNode()
		root.zPosition = 1
		func caption(_ text: String, y: CGFloat, scale: CGFloat = 1) {
			let label = PixelTextNode()
			label.zPosition = 20
			label.text = text
			label.anchorPoint = CGPoint(x: 0.5, y: 0.5)
			label.setScale(scale)
			label.position.y = y
			root.addChild(label)
		}
		caption("PIXEL FANTASY", y: 115, scale: 3)
		let board = SKNode()
		board.setScale(itemSize.width / CGSize.tile.width)
		root.addChild(board)
		let ground: [[Terrain]] = [
			[.forest, .river, .hill],
			[.roadWE, .bridgeWE, .roadWE],
			[.field, .river, .forest]
		]
		let figures: [[UnitModel?]] = [
			[.pyromancer, nil, .warden],
			[.knight, nil, .stagRider],
			[.spearman, nil, .longbowman]
		]
		for y in 0..<3 {
			for x in 0..<3 {
				let xy = XY(x-1,y-1)
				let tile = ground[y][x]
				let image = ImageBuffer.tile.draw { ctx in
					ctx.drawTile(tile.tileSurface.image())
					ctx.drawTile(tile.decoration().map(CGImage.decoration))
					ctx.drawTile(.frame)
				}
				let texture = SKTexture(cgImage: image)
				texture.filteringMode = .nearest
				let base = SKSpriteNode(texture: texture)
				base.anchorPoint = .footprint
				base.position = xy.point
				base.zPosition = CGFloat(3+x-y)
				board.addChild(base)
				if let model = figures[y][x] {
					let hero = SKSpriteNode(texture: .figure(model, x == 0 ? .east : .west))
					hero.anchorPoint = .footprint
					hero.color = x == 0 ? Team.red.color : Team.blue.color
					hero.colorBlendFactor = 0.28
					hero.position = xy.point
					hero.zPosition = base.zPosition + 10
					board.addChild(hero)
				}
			}
		}
		caption("A  New skirmish     S  Load game", y: -94)
		caption("D  Settings         F  Help     ", y: -116)
		return root
	}
}
