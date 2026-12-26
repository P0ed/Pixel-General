import COR
import SwiftUI

struct MapBoard: View {
	@Binding var map: ScenarioMap.Draft
	let brush: ScenarioMap.Tile
	let showGrid: Bool

	@State private var stroke: ScenarioMap.Draft?
	@State private var previous: XY?
	@State private var hover: XY?

	var body: some View {
		VStack(spacing: 10) {
			GeometryReader { geometry in
				let step = min(geometry.size.width, geometry.size.height) / 64
				Canvas { context, _ in
					draw(stroke ?? map, in: &context, step: step)
				}
				.frame(width: 64 * step, height: 64 * step)
				.contentShape(Rectangle())
				.onContinuousHover { phase in
					switch phase {
					case .active(let point): hover = tile(at: point, step: step)
					case .ended: hover = nil
					}
				}
				.gesture(DragGesture(minimumDistance: 0)
					.onChanged { drag in
						paint(to: tile(at: drag.location, step: step))
					}
					.onEnded { drag in
						paint(to: tile(at: drag.location, step: step))
						if let stroke, stroke != map { map = stroke }
						stroke = nil
						previous = nil
					}
				)
				.position(x: geometry.size.width / 2, y: geometry.size.height / 2)
			}
			HStack {
				Label("North", systemImage: "arrow.up")
				Spacer()
				if let hover {
					Text(verbatim: "\(hover)  \((stroke ?? map)[hover].label)")
						.monospacedDigit()
				}
				Spacer()
				Text("64 × 64")
			}
			.font(.callout)
			.foregroundStyle(.secondary)
		}
	}

	private func tile(at point: CGPoint, step: CGFloat) -> XY {
		let x = min(63, max(0, Int(point.x / step)))
		let y = min(63, max(0, Int(point.y / step)))
		return XY(x, 63 - y)
	}

	private func paint(to xy: XY) {
		guard previous != xy else { return }
		let placingStart = brush == .first || brush == .second
		var draft = placingStart ? map : stroke ?? map
		if let previous, !placingStart {
			var last = previous
			for point in previous.line(to: xy).dropFirst() {
				if (brush == .road || brush == .river), point.x != last.x, point.y != last.y {
					draft.paint(brush, at: XY(point.x, last.y))
				}
				draft.paint(brush, at: point)
				last = point
			}
		} else {
			draft.paint(brush, at: xy)
		}
		previous = xy
		stroke = draft
	}

	private func draw(_ map: ScenarioMap.Draft, in context: inout GraphicsContext, step: CGFloat) {
		func rect(_ xy: XY) -> CGRect {
			CGRect(x: CGFloat(xy.x) * step, y: CGFloat(63 - xy.y) * step, width: step, height: step)
		}
		for row in 0..<64 {
			for column in 0..<64 {
				let xy = XY(column, row)
				let tile = map[xy]
				let frame = rect(xy)
				context.fill(Path(frame), with: .color(tile.color), style: FillStyle(antialiased: false))
				switch tile {
				case .first, .second, .city, .airfield, .port, .bridgeWE, .bridgeSN, .trenches:
					let symbol = Text(String(tile.rawValue))
						.font(.system(size: step * 0.88, weight: .bold, design: .monospaced))
						.foregroundStyle(tile == .airfield ? Color.black : Color.white)
					context.draw(symbol, at: CGPoint(x: frame.midX, y: frame.midY))
				default: break
				}
			}
		}
		if showGrid {
			var lines = Path()
			for i in 0...64 {
				let offset = CGFloat(i) * step
				lines.move(to: CGPoint(x: offset, y: 0))
				lines.addLine(to: CGPoint(x: offset, y: 64 * step))
				lines.move(to: CGPoint(x: 0, y: offset))
				lines.addLine(to: CGPoint(x: 64 * step, y: offset))
			}
			context.stroke(lines, with: .color(.black.opacity(0.18)), lineWidth: 0.6)
		}
		if let hover {
			context.stroke(Path(rect(hover)), with: .color(.black), lineWidth: 2)
			context.stroke(Path(rect(hover)), with: .color(.white), lineWidth: 1)
		}
	}
}
