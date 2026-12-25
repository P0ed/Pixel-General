import SpriteKit

extension Menu {
	static var preferences: Menu {
		Menu(rightButtons: [
			.init(.sound(settings.soundLevel), "Volume", .sound),
			.init(.toggle4(settings.animationSpeed), "Animation speed", .speed),
			.space, .space,
		])
	}
}
