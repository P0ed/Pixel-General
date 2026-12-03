import Foundation
import COR

extension UserDefaults {

	private static var version: Int { 4 }

	var version: Int {
		get { integer(forKey: "version") }
		set { set(newValue, forKey: "version") }
	}

	var slot: Int {
		get { integer(forKey: "slot") }
		set { set(newValue, forKey: "slot") }
	}

	func loadGame(slot: Int? = nil) -> Game {
		let slot = slot ?? self.slot
		if version != Self.version {
			#bundle.bundleIdentifier.map(removePersistentDomain)
			version = Self.version
		}
		self.slot = slot
		return data(forKey: "game-\(slot)").flatMap(decode)
			?? Game(hq: .new(country: .default), tac: .empty)
	}

	func save(_ game: borrowing Game) {
		set(encode(game), forKey: "game-\(slot)")
	}

	var settings: Settings {
		get { data(forKey: "settings").flatMap(decode) ?? Settings() }
		set { set(encode(newValue), forKey: "settings") }
	}
}

struct Game: ~Copyable {
	var hq: HQState
	var tac: TACState
}

@MainActor
func saveGame() {
	UserDefaults.standard.save(game)
}
