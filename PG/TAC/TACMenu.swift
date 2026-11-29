import SpriteKit
import COR

extension TacticalNodes {

	func processMenu(_ state: borrowing TACSceneState) {
		guard let scene else { return }
		if state.tac.isFinished {
			scene.showMenu(HQMenu().menu())
			return
		}

		scene.showMenu(Menu(
			leftButtons: [
				.back,
				.space,
				.space,
				.prefs,
			],
			rightButtons: [
				.close(icon: .arrowRight, status: "End turn", action: .end),
				.apply(icon: .prestige1, status: "Prestige: \(state.tac.player.prestige)"),
				.load { [weak scene] in scene?.saveState() },
				.confirm(icon: .HQ, status: "Abandon", action: .abandon, update: { stk, _ in
					stk = [HQMenu().menu()]
				}),
			]
		))
	}
}
