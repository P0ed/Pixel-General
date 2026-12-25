import SpriteKit

@MainActor
func View() -> SKView {
	let view = PixelView()
	view.ignoresSiblingOrder = true
	return view
}

/// Keeps the presented scene at a fixed 2× zoom: the scene is resized to
/// half the view's point size, so one scene unit maps to exactly two points
/// and pixel art stays sharp at any window size.
final class PixelView: SKView {

	override func layoutSubviews() {
		super.layoutSubviews()
		guard !bounds.isEmpty else { return }
		let size = CGSize(width: bounds.width / 2.0, height: bounds.height / 2.0)
		if let scene {
			scene.size = size
		} else {
			presentScene(TACScene(size: size))
		}
	}
}
