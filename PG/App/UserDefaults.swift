import Foundation
import COR

extension UserDefaults {

	private static var version: Int { 3 }

	var version: Int {
		get { integer(forKey: "version") }
		set { set(newValue, forKey: "version") }
	}

	var slot: Int {
		get { integer(forKey: "slot") }
		set { set(newValue, forKey: "slot") }
	}

	private func checkVersion() {
		if version != Self.version {
			#bundle.bundleIdentifier.map(removePersistentDomain)
			version = Self.version
		}
	}

	func load() -> HQState {
		checkVersion()
		return data(forKey: "hq-\(slot)")
			.flatMap { data in decode(data) } ?? .new(country: .default)
	}

	func save(_ state: borrowing HQState) {
		set(encode(state), forKey: "hq-\(slot)")
	}

	func load() -> TACState {
		checkVersion()
		return data(forKey: "tac-\(slot)")
			.flatMap { data in decode(data) } ?? .empty
	}

	func save(_ state: borrowing TACState) {
		set(encode(state), forKey: "tac-\(slot)")
	}

	var settings: Settings {
		get { data(forKey: "settings").flatMap(decode) ?? Settings() }
		set { set(encode(newValue), forKey: "settings") }
	}
}

private struct Save: ~Copyable {
	public var hq: HQState
	public var tac: TACState
}

@MainActor
func loadGame(slot: Int = UserDefaults.standard.slot) {
	UserDefaults.standard.slot = slot
	hq = UserDefaults.standard.load()
	tac = UserDefaults.standard.load()
}

@MainActor
func saveGame() {
	UserDefaults.standard.save(clone(hq))
	UserDefaults.standard.save(clone(tac))
}
