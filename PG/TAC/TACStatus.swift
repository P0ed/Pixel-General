import COR

extension TACState {

	@MainActor
	func status(_ ui: borrowing UIState) -> Status {
		if isFinished {
			Status(flag: game.hq.country.flag)
		} else if player.type == .ai {
			Status(flag: player.country.flag)
		} else if ui.selectedUnit != .none {
			Status(
				text: units[ui.selectedUnit].status(
					friendly: units[ui.selectedUnit].country.team == player.country.team,
					cargo: cargo[ui.selectedUnit] != .none
						? units[cargo[ui.selectedUnit]].typeDescription
						: nil
				),
				flag: units[ui.selectedUnit].country.flag
			)
		} else {
			Status(
				text: "day \(day)\n\(map[ui.cursor])",
				flag: control[ui.cursor].flag
			)
		}
	}
}
