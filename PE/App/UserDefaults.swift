import Foundation
import CORE

extension UserDefaults {
	var slot: Int {
		get { integer(forKey: "slot") }
		set { set(newValue, forKey: "slot") }
	}

	func occupied(_ slot: Int) -> Bool { data(forKey: "skirmish-\(slot)") != nil }

	func load(_ slot: Int) -> Game? {
		guard let data = data(forKey: "skirmish-\(slot)"), let state: TACState = decode(data) else { return nil }
		self.slot = slot
		return Game(tac: state)
	}

	func save(_ game: borrowing Game) {
		guard game.tac.players.count >= 2 else { return }
		set(encode(game.tac), forKey: "skirmish-\(slot)")
	}

	var settings: Settings {
		get {
			let sound = object(forKey: "volume") as? Int ?? 1
			let speed = object(forKey: "speed") as? Int ?? 1
			return Settings(soundLevel: UInt8(clamping: sound) % 3, animationSpeed: UInt8(clamping: speed) % 4)
		}
		set {
			set(Int(newValue.soundLevel), forKey: "volume")
			set(Int(newValue.animationSpeed), forKey: "speed")
		}
	}
}

struct Game: ~Copyable {
	var tac: TACState
}

@MainActor
func saveGame() { defaultsStore.save(game) }
