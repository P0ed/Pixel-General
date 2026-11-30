import Foundation
import Testing
@testable import COR

@MainActor
struct GameTests {
	private let home = XY(8, 8)
	private let enemyCity = XY(32, 32)

	private func battle() -> Game {
		var map = Map<64, Terrain>(zero: .field)
		map[home] = .city
		map[enemyCity] = .city
		var tac = TACState(
			map: map, players: [Player(country: .ger), Player(country: .usa, type: .ai)],
			cities: [(home, .ger), (enemyCity, .usa)], units: []
		)
		var infantry = COR.Unit(model: .regular, country: .ger)
		infantry.reset()
		tac.spawn(infantry, at: home)
		var truck = COR.Unit(model: .truck, country: .ger).aux
		truck.reset()
		tac.spawn(truck, at: XY(9, 8))
		infantry.country = .usa
		tac.spawn(infantry, at: XY(32, 31))
		return Game(hq: .new(country: .ger), tac: tac)
	}

	@Test func embarkAndEndTurnUpdateSelection() {
		var game = battle()
		var ui = UIState()
		_ = game.tac.apply(.tile(home), ui: &ui)
		#expect(ui.selectedUnit == 0.uid)
		guard case let .action(embark) = game.tac.apply(.tile(XY(9, 8)), ui: &ui) else {
			Issue.record("Selecting the adjacent truck should embark the infantry")
			return
		}
		_ = game.reduce(embark, ui: &ui)
		#expect(game.tac.cargo[1] == 0.uid)
		#expect(ui.selectedUnit == 1.uid)
		#expect(ui.selectable == game.tac.moves(for: 1.uid).setXY)

		_ = game.reduce(.end, ui: &ui)
		#expect(ui.selectedUnit == .none)
		#expect(ui.selectable == nil)
		let aiTurn = game.tac.auto(ui: ui)
		#expect(aiTurn)
		let destination = XY(32, 30)
		game.tac.vision[0][destination] = true
		_ = game.reduce(.move(2.uid, destination), ui: &ui)
		#expect(ui.camera == destination)
	}

	enum Outcome: CaseIterable { case victory, defeat, abandon }

	@Test(arguments: Outcome.allCases)
	func battleCompletionSurvivesReload(outcome: Outcome) throws {
		let suite = UUID().uuidString
		let defaults = try #require(UserDefaults(suiteName: suite))
		defer { defaults.removePersistentDomain(forName: suite) }
		defaults.version = 3
		var game = battle()
		game.tac.units[0].hp = 3
		game.tac.units[0].exp = 12
		switch outcome {
		case .victory: game.tac.place(0.uid, at: enemyCity)
		case .defeat:
			game.tac.place(0.uid, at: XY(8, 9))
			game.tac.place(2.uid, at: home)
		case .abandon: break
		}
		let prestige = game.hq.player.prestige
		var ui = UIState(selectedUnit: 0.uid, selectable: .full, autoBattle: true)
		let events = game.reduce(outcome == .abandon ? .abandon : .end, ui: &ui)
		let ended = events.contains { if case .end = $0 { true } else { false } }
		#expect(ended == (outcome != .abandon))
		let finished = game.tac.isFinished
		#expect(finished)
		#expect(ui.selectedUnit == .none)
		#expect(ui.selectable == nil)
		let autoBattle = ui.autoBattle
		#expect(!autoBattle)

		defaults.save(game)
		var loaded = defaults.loadGame()
		let finishedAfterLoad = loaded.tac.isFinished
		let autoAfterLoad = loaded.tac.auto(ui: ui)
		#expect(finishedAfterLoad)
		#expect(!autoAfterLoad)
		#expect(loaded.hq.units[0].exp == 12)
		#expect(loaded.hq.units[0].fullHP)
		#expect(loaded.hq.units[1] == .empty)
		#expect(loaded.hq.player.prestige == prestige + (outcome == .victory ? 600 : 0))
		let before = encode(loaded)
		#expect(loaded.reduce(.end, ui: &ui).isEmpty)
		#expect(encode(loaded) == before)
	}

	@Test func loadUsesTheLatestCompleteSaveInTheSelectedSlot() throws {
		struct Slot: ~Copyable {
			var hq: HQState
			var tac: TACState
		}
		let suite = UUID().uuidString
		let defaults = try #require(UserDefaults(suiteName: suite))
		defer { defaults.removePersistentDomain(forName: suite) }
		defaults.version = 3
		var original = battle()
		original.hq.player.prestige = 700
		original.tac.turn = 4
		let packed = encode(Slot(hq: clone(original.hq), tac: clone(original.tac)))
		defaults.set(packed, forKey: "slot-1")
		defaults.set(packed, forKey: "slot-2")
		original.hq.player.prestige = 333
		original.tac.turn = 9
		defaults.set(encode(original.hq), forKey: "hq-2")
		defaults.set(encode(original.tac), forKey: "tac-2")
		defaults.set(encode(original.hq), forKey: "hq-1")

		var first = defaults.loadGame(slot: 1)
		#expect(first.hq.player.prestige == 700)
		#expect(first.tac.turn == 4)
		first.tac.turn += 1
		defaults.save(first)
		var second = defaults.loadGame(slot: 2)
		#expect(defaults.slot == 2)
		#expect(second.hq.player.prestige == 333)
		#expect(second.tac.turn == 9)
		second.tac.turn += 1
		defaults.save(second)
		#expect(defaults.loadGame().tac.turn == 10)
		#expect(defaults.loadGame(slot: 1).tac.turn == 5)
	}
}
