public typealias UnitPool = CArray<192, Unit>

public extension CArray where capacity == 192, Element == Unit {

	@discardableResult
	mutating func insert(_ element: Element) -> Int {
		for i in indices where !self[i].alive {
			self[i] = element
			return i
		}
		defer { add(element) }
		return count
	}

	func forEachAlive(_ body: (Int, Element) -> Void) {
		for i in indices where self[i].alive { body(i, self[i]) }
	}

	func compactMapAlive<A>(_ transform: (Int, Element) -> A?) -> [A] {
		var result = [] as [A]
		for i in indices where self[i].alive {
			if let value = transform(i, self[i]) {
				result.append(value)
			}
		}
		return result
	}

	func reduceAlive<R>(into result: R, _ fold: (inout R, Int, Element) -> Void) -> R {
		var result = result
		for i in indices where self[i].alive {
			fold(&result, i, self[i])
		}
		return result
	}

	func firstMapAlive<A>(_ transform: (Int, Element) -> A?) -> A? {
		for i in indices where self[i].alive {
			if let some = transform(i, self[i]) { return some }
		}
		return nil
	}
}
