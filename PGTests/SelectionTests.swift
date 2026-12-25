import Testing
@testable import COR

@MainActor
struct SelectionTests {
	@Test func rejectedActionsLeaveSelectionAlone() {
		var battle = Game(hq: .new(country: .ned), tac: .xs)
		let actor = battle.tac.spawn(battle.hq.units[0], at: XY(1, 1))
		var ui = UIState()
		ui.selectedUnit = actor
		for action in [Action.attack(.none, actor), .move(192.uid, .zero), .embark(actor, 192.uid)] {
			let events = battle.reduce(action, ui: &ui)
			#expect(events.isEmpty)
			#expect(ui.selectedUnit == actor)
		}
	}

	@Test func selectingIdenticalUnitsUsesTheirIDs() {
		var unit = Unit(model: .jaeger, country: .ned)
		unit.reset()
		let state = TACState(map: .init(zero: .field), players: [Player()], cities: [], units: [unit, unit])
		var ui = UIState()
		_ = state.apply(.tile(state.position[0]), ui: &ui)
		#expect(ui.selectedUnit == 0.uid)
		_ = state.apply(.tile(state.position[1]), ui: &ui)
		#expect(ui.selectedUnit == 1.uid)
		_ = state.apply(.tile(state.position[1]), ui: &ui)
		#expect(ui.selectedUnit == .none)
	}
}
