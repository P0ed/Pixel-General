import SpriteKit

@MainActor
func View() -> SKView {
	let view = PixelView()
	view.ignoresSiblingOrder = true
	return view
}

final class PixelView: SKView {

	override func layoutSubviews() {
		super.layoutSubviews()
		guard !bounds.isEmpty else { return }
		let scale = min(2, bounds.width / 544, bounds.height / 376)
		let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
		if let scene {
			scene.size = size
		} else {
			presentScene(TACScene(size: size))
		}
	}
}
