import SpriteKit
import COR

extension MenuButton {

	static var prefs: Self {
		.push(icon: .settings, status: "Settings", menu: {
			Menu(
				leftButtons: [
					.back,
					.space,
					.space,
					.space,
				],
				rightButtons: [
					.toggle(icon: .sound(settings.soundLevel), status: "Volume") {
						settings.toggleSound()
					},
					.toggle4(initial: settings.animationSpeed, status: "Animation speed") {
						settings.animationSpeed = $0
					},
					.space,
					.space,
				]
			)
		})
	}
}
