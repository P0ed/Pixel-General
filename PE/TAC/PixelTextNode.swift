import GFX
import SpriteKit

@MainActor
final class PixelTextNode: SKTileMapNode {
	private static let cell = CGSize(width: PixelFont.width, height: PixelFont.height)
	private static let groups = PixelFont.glyphs.mapValues { glyph in
		let texture = SKTexture(cgImage: glyph.cgImage!)
		texture.filteringMode = .nearest
		return SKTileGroup(tileDefinition: SKTileDefinition(texture: texture, size: cell))
	}
	private static let font = SKTileSet(tileGroups: Array(groups.values), tileSetType: .grid)

	private let columns: Int?
	var text = "" {
		didSet {
			guard text != oldValue else { return }
			let lines = PixelFont.lines(text, columns: columns)
			let width = columns ?? max(1, lines.map(\.count).max() ?? 0)
			if numberOfColumns != width { numberOfColumns = width }
			if numberOfRows != lines.count { numberOfRows = lines.count }
			fill(with: nil)

			for (index, line) in lines.enumerated() {
				for (column, character) in line.enumerated() where character != " " {
					let group = Self.groups[character] ?? Self.groups["?"]
					setTileGroup(group, forColumn: column, row: lines.count - 1 - index)
				}
			}
		}
	}

	init(maxWidth: CGFloat? = nil) {
		columns = maxWidth.map { Int($0 / Self.cell.width) }
		super.init(tileSet: Self.font, columns: columns ?? 1, rows: 1, tileSize: Self.cell)
		enableAutomapping = false
		anchorPoint = .zero
	}

	required init?(coder: NSCoder) { fatalError() }
}
