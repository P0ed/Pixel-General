import SpriteKit
import CORE
import GFX

private enum TileSurface: CaseIterable {
	case field, forest, rough, mountain, water

	var color: SKColor {
		switch self {
		case .field: .fieldSurface
		case .forest: .forestSurface
		case .rough: .roughSurface
		case .mountain: .mountainSurface
		case .water: .waterSurface
		}
	}

	var elevation: Int {
		switch self {
		case .rough: 1
		case .mountain: 2
		default: 0
		}
	}
}

extension XY {

	var tileVariant: Tiles.Variant {
		let variants = Tiles.Variant.allCases
		var d20 = D20(seed: UInt64(x + y * 127))
		return variants[d20() % variants.count]
	}
}

extension Terrain {

	fileprivate var tileSurface: TileSurface {
		switch self {
		case .forest: .forest
		case .hill: .rough
		case .mountain: .mountain
		case .river, .bridgeWE, .bridgeSN: .water
		default: .field
		}
	}

	var groundElevation: Int { tileSurface.elevation }

	func point(at xy: XY) -> CGPoint {
		let level = isBridge ? 1 : groundElevation
		return xy.point + CGPoint(x: 0, y: CGFloat(Float(level) * Tiles.step * Canvas.fantasy.scale))
	}

	fileprivate var decoration: Model? {
		switch self {
		case .river, .field, .forest, .hill, .mountain, .city: nil
		case .bridgeWE: FantasyTerrain.bridge(along: .x)
		case .bridgeSN: FantasyTerrain.bridge(along: .y)
		case .roadNW: FantasyTerrain.road([.yMinus, .xMinus])
		case .roadNE: FantasyTerrain.road([.yMinus, .xPlus])
		case .roadWE: FantasyTerrain.road([.xMinus, .xPlus])
		case .roadSN: FantasyTerrain.road([.yPlus, .yMinus])
		case .roadSW: FantasyTerrain.road([.yPlus, .xMinus])
		case .roadSE: FantasyTerrain.road([.yPlus, .xPlus])
		case .roadTE: FantasyTerrain.road([.xMinus, .yPlus, .yMinus])
		case .roadTN: FantasyTerrain.road([.xPlus, .xMinus, .yPlus])
		case .roadTW: FantasyTerrain.road([.xPlus, .yPlus, .yMinus])
		case .roadTS: FantasyTerrain.road([.xPlus, .xMinus, .yMinus])
		case .roadX: FantasyTerrain.road(GFX.Direction.allCases)
		}
	}
}

@MainActor
struct TerrainTiles {
	static let shared = TerrainTiles()

	@MainActor struct Pair {
		let normalTexture: SKTexture
		let normal: SKTileGroup
		let shaded: SKTileGroup

		init(sheet: SKTexture, terrain: Terrain, variant: Tiles.Variant) {
			func group(_ texture: SKTexture) -> SKTileGroup {
				texture.filteringMode = .nearest
				return SKTileGroup(tileDefinition: SKTileDefinition(texture: texture, size: .tile3D))
			}
			let cell = CGSize(width: 1 / CGFloat(Terrain.allCases.count), height: 0.5 / CGFloat(Tiles.Variant.allCases.count))
			let rect = TerrainTiles.rect(terrain, variant, cell: cell)
			normalTexture = SKTexture(rect: rect, in: sheet)
			normal = group(normalTexture)
			shaded = group(SKTexture(rect: rect.offsetBy(dx: 0, dy: cell.height), in: sheet))
		}
	}

	let tileSet: SKTileSet
	private let tiles: [[Pair]]
	private let masks: [[UInt8]]

	subscript(_ terrain: Terrain, _ variant: Tiles.Variant) -> Pair {
		tiles[Int(terrain.rawValue)][variant.rawValue]
	}

	func contains(_ terrain: Terrain, x: Int, y: Int) -> Bool {
		masks[terrain.groundElevation][y * Canvas.fantasy.width + x] != 0
	}

	private init() {
		let renderer = Renderer.tile.on(.fantasy)
		let slabs = (0...2).map { level in
			let model = Tiles.base(elevation: level)
			return (fill: renderer.fill(model), grid: renderer.edges(model).cgImage!)
		}
		masks = slabs.map { $0.fill.alpha }

		let size = CGSize(
			width: CGSize.tile3D.width * CGFloat(Terrain.allCases.count),
			height: CGSize.tile3D.height * CGFloat(Tiles.Variant.allCases.count * 2)
		)
		let sheet = SKTexture(cgImage: .draw(size: size) { ctx in
			Self.draw(in: ctx, slabs: slabs)
		})
		sheet.filteringMode = .nearest
		tiles = Terrain.allCases.map { terrain in
			Tiles.Variant.allCases.map { Pair(sheet: sheet, terrain: terrain, variant: $0) }
		}
		let groups = tiles.joined().flatMap { [$0.normal, $0.shaded] }
		tileSet = SKTileSet(tileGroups: groups, tileSetType: .grid)
	}

	private static func rect(_ terrain: Terrain, _ variant: Tiles.Variant, cell: CGSize) -> CGRect {
		let origin = CGPoint(x: CGFloat(terrain.rawValue) * cell.width, y: CGFloat(2 * variant.rawValue) * cell.height)
		return CGRect(origin: origin, size: cell)
	}

	private static func draw(in sheet: CGContext, slabs: [(fill: Bitmap, grid: CGImage)]) {
		let variants = Tiles.Variant.allCases
		let noise = variants.map(lightNoise)
		let rect = CGRect(origin: .zero, size: .tile3D)
		for surface in TileSurface.allCases {
			let slab = slabs[surface.elevation]
			let fill = slab.fill.cgImage!.tinted(surface.color.cgColor)!
			let ground = noise.map { grain in
				ImageBuffer.tile.draw { ctx in
					ctx.draw(fill, in: rect)
					ctx.setBlendMode(.sourceAtop)
					ctx.draw(grain, in: rect)
					ctx.setBlendMode(.normal)
					ctx.draw(slab.grid, in: rect)
				}
			}
			for terrain in Terrain.allCases where terrain.tileSurface == surface {
				let decoration = terrain.decoration.flatMap { Renderer.fantasy.image($0) }
				for variant in variants {
					let base = ground[variant.rawValue]
					let art = terrain == .city ? Renderer.fantasy.image(FantasyTerrain.city(variant: variant)) : decoration
					let image = ImageBuffer.tile.draw { ctx in
						ctx.draw(base, in: rect)
						if let art { ctx.draw(art, in: rect) }
					}
					let normal = Self.rect(terrain, variant, cell: rect.size)
					let fog = normal.offsetBy(dx: 0, dy: rect.height)
					sheet.draw(image, in: normal)
					sheet.draw(image, in: fog)
					sheet.setBlendMode(.sourceAtop)
					sheet.setFillColor(SKColor.black.withAlphaComponent(0.5).cgColor)
					sheet.fill(fog)
					sheet.setBlendMode(.normal)
				}
			}
		}
	}

	private static func lightNoise(_ variant: Tiles.Variant) -> CGImage {
		var d20 = D20(seed: variant.rawValue * 2)
		var noise = Bitmap(canvas: .fantasy)
		for y in (0..<noise.height).reversed() {
			for x in 0..<noise.width {
				noise[x,y] = (0, UInt8((d20.uniform() * 0.033 * 255).rounded()))
			}
		}
		return noise.cgImage!
	}
}
