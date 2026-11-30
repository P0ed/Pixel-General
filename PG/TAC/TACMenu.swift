import SpriteKit
import COR

extension TacticalNodes {

	func processMenu(_ state: borrowing TACState) {
		guard let scene else { return }
		if state.isFinished {
			scene.showMenu(game.hq.menu())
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
				.close(icon: .arrowRight, status: "End turn", action: .end),
				.apply(icon: .prestige1, status: "Prestige: \(state.player.prestige)"),
				.load,
				.confirm(icon: .HQ, status: "Abandon", action: .abandon, update: { stk, _ in
					stk = [game.hq.menu()]
				}),
			]
		))
	}
}
