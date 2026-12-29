import Foundation

public func ø<each A>(_ x: repeat each A) {}

public func modifying<A>(_ value: A, _ transform: (inout A) -> Void) -> A {
	var value = value
	transform(&value)
	return value
}

// This raw snapshot requires TACState and every nested field to stay free of heap references.
public func encode(_ value: borrowing TACState) -> Data {
	withUnsafePointer(to: value) { ptr in
		unsafe Data(bytes: ptr, count: MemoryLayout<TACState>.size)
	}
}

public func decode(_ data: Data) -> TACState? {
	guard data.count == MemoryLayout<TACState>.size else { return nil }
	return withUnsafeTemporaryAllocation(
		byteCount: MemoryLayout<TACState>.size,
		alignment: MemoryLayout<TACState>.alignment
	) { ap in
		unsafe data.withUnsafeBytes { (p: UnsafeRawBufferPointer) in
			unsafe ap.baseAddress!.copyMemory(from: p.baseAddress!, byteCount: MemoryLayout<TACState>.size)
		}
		return unsafe ap.baseAddress!
			.assumingMemoryBound(to: TACState.self)
			.move()
	}
}
