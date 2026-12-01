import SpriteKit
import COR

extension MenuItem {

	static var prefs: MenuItem {
		.push(icon: .settings, status: "Settings", menu: {
			Menu(
				display: .items([]),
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
