import Foundation
import COR

extension UserDefaults {
	var slot: Int {
		get { min(3, max(0, integer(forKey: "slot"))) }
		set { if (0..<4).contains(newValue) { set(newValue, forKey: "slot") } }
	}

	func loadGame(slot: Int? = nil) -> Game {
		if let slot { self.slot = slot }
		var selected: Game?
		for i in 0..<4 {
			let key = "game-\(i)"
			guard object(forKey: key) != nil else { continue }
			guard let data = data(forKey: key), let restored = try? Game(snapshot: data) else {
				removeObject(forKey: key)
				continue
			}
			if i == self.slot { selected = consume restored }
		}
		if let selected { return selected }
		return Game(country: .default)
	}

	func save(_ game: borrowing Game) {
		if let data = try? game.snapshot() { set(data, forKey: "game-\(slot)") }
	}

	var settings: Settings {
		get {
			func value(_ key: String, maximum: UInt8) -> UInt8 {
				guard let n = object(forKey: key) as? UInt8, n <= maximum else { return 1 }
				return n
			}
			return Settings(soundLevel: value("soundLevel", maximum: 2), animationSpeed: value("animationSpeed", maximum: 3))
		}
		set {
			set(newValue.soundLevel, forKey: "soundLevel")
			set(newValue.animationSpeed, forKey: "animationSpeed")
		}
	}
}
