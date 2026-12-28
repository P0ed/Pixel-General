import CoreGraphics
import Foundation
import GFX
import ImageIO
import UniformTypeIdentifiers

enum UnitSheet {

	static func png(scale: Int, columns: Int, shapes: [Units.Shape] = Units.Shape.allCases, title: String = "Unit sprites") throws -> Data {
		try render(scale: scale, columns: columns, shapes: shapes.map { ($0.name, $0.model) }, title: title, fantasy: false)
	}

	static func fantasy(scale: Int, columns: Int) throws -> Data {
		try render(scale: scale, columns: columns, shapes: Fantasy.allCases.map { ($0.rawValue, $0.model) },
			title: "Pixel Fantasy", fantasy: true)
	}

	private static func render(scale: Int, columns: Int, shapes: [(name: String, model: Model)], title: String, fantasy: Bool) throws -> Data {
		let renderer = fantasy ? Renderer.fantasy : .unit
		let teams: [UInt32] = [0xE44532, 0x3882FF, 0x249C61, 0xF9B322]
		let facings = fantasy ? 4 : 2
		let rows = (shapes.count + columns - 1) / columns
		let longestName = shapes.map { $0.name.count }.max() ?? 0
		let labelWidth = (longestName + 2) * PixelFont.width + 24
		let faceWidth = max(128, labelWidth, renderer.canvas.width * scale)
		let cardWidth = faceWidth * facings
		let cardHeight = renderer.canvas.height * scale + 32
		let width = columns * cardWidth
		let height = rows * cardHeight + 64
		guard let context = CGContext(
			data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
			space: CGColorSpaceCreateDeviceRGB(),
			bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
		) else { throw UnitSheetError.rendering }

		context.setFillColor(CGColor(gray: 0.86, alpha: 1))
		context.fill(CGRect(x: 0, y: 0, width: width, height: height))
		context.interpolationQuality = .none
		let titleScale = title.count * PixelFont.width * 2 <= width - 32 ? 2 : 1
		text(title, x: 16, top: height - 12, scale: titleScale, in: context)
		text("\(shapes.count) shapes · \(facings) facings · \(scale)×", x: 16, top: height - 40, in: context)

		for (index, shape) in shapes.enumerated() {
			let column = index % columns
			let row = index / columns
			let x = column * cardWidth
			let y = height - 64 - (row + 1) * cardHeight
			context.setFillColor(CGColor(gray: (column + row).isMultiple(of: 2) ? 0.77 : 0.82, alpha: 1))
			context.fill(CGRect(x: x + 2, y: y + 2, width: cardWidth - 4, height: cardHeight - 4))

			let model = shape.model
			for facing in 0 ..< facings {
				let faceX = x + facing * faceWidth
				let suffix = fantasy ? ["E", "N", "W", "S"][facing] : (facing == 0 ? "→" : "←")
				let label = "\(shape.name) \(suffix)"
				text(label, x: faceX + 12, top: y + cardHeight - 10, in: context)
				let oriented = fantasy ? model.rotated(Turn.allCases[facing]) : (facing == 0 ? model : model.mirrored())
				guard let image = renderer.image(oriented, team: teams[facing]) else {
					throw UnitSheetError.rendering
				}
				context.draw(image, in: CGRect(
					x: faceX + (faceWidth - image.width * scale) / 2, y: y,
					width: image.width * scale, height: image.height * scale
				))
			}
		}

		guard let image = context.makeImage() else { throw UnitSheetError.rendering }
		let data = NSMutableData()
		guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
			throw UnitSheetError.encoding
		}
		CGImageDestinationAddImage(destination, image, nil)
		guard CGImageDestinationFinalize(destination) else { throw UnitSheetError.encoding }
		return data as Data
	}

	private static func text(_ string: String, x: Int, top: Int, scale: Int = 1, in context: CGContext) {
		context.setFillColor(CGColor(gray: 0.2, alpha: 1))
		for (column, character) in string.enumerated() {
			let glyph = PixelFont.glyphs[character] ?? PixelFont.glyphs["?"]!
			for row in 0 ..< glyph.height {
				for pixel in 0 ..< glyph.width where glyph[pixel, row].alpha != 0 {
					context.fill(CGRect(
						x: x + (column * glyph.width + pixel) * scale,
						y: top - (row + 1) * scale,
						width: scale, height: scale
					))
				}
			}
		}
	}
}
