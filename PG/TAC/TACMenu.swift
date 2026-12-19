import SpriteKit
import COR

extension TacticalNodes {

	func processMenu(_ state: borrowing TACState) {
		guard let scene else { return }
		if state.isFinished {
			scene.showMenu(game.menu)
			return
		}

		scene.showMenu(Menu(
			leftButtons: [
				.back,
				.space,
				.help,
				.prefs,
			],
			rightButtons: [
				.close(icon: .endTurn, status: "End turn", action: .end),
				.apply(icon: .prestige1, status: "Prestige: \(state.player.prestige)"),
				.load,
				.confirm(icon: .HQ, status: "Abandon", action: .abandon, update: { stk in
					stk = game.resultsMenus(abandoned: true)
				}),
			]
		))
	}
}
