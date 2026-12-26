import GFX
import Testing

struct PixelFontTests {

	@Test func glyphsAreDistinctAndFitTheCell() throws {
		let ascii = (32 ... 126).map { Character(Unicode.Scalar($0)!) }
		let characters = ascii + Array("©ë×—•·★☆↑↓←→")
		var masks = Set<[UInt8]>()
		for character in characters {
			let glyph = try #require(PixelFont.glyphs[character])
			#expect(glyph.width == 6 && glyph.height == 12)
			#expect(glyph.isEmpty == (character == " "))
			#expect(glyph.alpha == glyph.gray)
			#expect(glyph.alpha.allSatisfy { $0 == 0 || $0 == 255 })
			#expect(masks.insert(glyph.alpha).inserted, "Duplicate glyph for \(character)")
			if let bounds = glyph.occupied {
				#expect(bounds.x.upperBound < 5)
				#expect(bounds.y.lowerBound >= 1 && bounds.y.upperBound <= 9)
			}
		}
	}

	@Test func preservesColumnsAndBlankLines() {
		let text = "  SA: 1   HA: 3\n\n★ Tank   ATK  \n"
		#expect(PixelFont.lines(text).joined(separator: "\n") == text)
		#expect(PixelFont.lines(text, columns: 60) == PixelFont.lines(text))
		#expect(PixelFont.lines("") == [""])
	}

	@Test func wrapsAtWordsAndSplitsLongRuns() {
		#expect(PixelFont.lines("one two three", columns: 7) == ["one two", "three"])
		#expect(PixelFont.lines("one two three", columns: 6) == ["one", "two", "three"])
		#expect(PixelFont.lines("1234×6789\n→", columns: 4) == ["1234", "×678", "9", "→"])
	}
}
