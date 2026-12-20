typealias Route = CArray<16, XY>

public struct Path: RandomAccessCollection {
	private var tiles = InlineArray<16, XY>(repeating: .zero)
	public let startIndex = 0
	public private(set) var endIndex = 0

	init(from start: XY, to end: XY? = nil) {
		append(start)
		if let end { append(end) }
	}

	mutating func append(_ xy: XY) {
		tiles[endIndex] = xy
		endIndex += 1
	}

	public subscript(index: Int) -> XY { tiles[index] }
}

extension TACState {
	func emitMove(_ uid: UID, path: Path, into events: inout [Event]) {
		events.append(.move(uid, path))
		if cargo[uid] != .none { events.append(.move(cargo[uid], path)) }
	}
}
