import UIKit
import SpriteKit
import COR

@MainActor
final class CameraController {
	private var pan: CGPoint = .zero
	private(set) var tracking = false
	private var panOrigin: CGPoint?
	private var panTranslation: CGPoint?

	func move(_ input: Input, ui: inout UIState, size: Int) -> Bool {
		switch input {
		case .direction(let direction?, let modifiers) where modifiers.contains(.right):
			switch direction {
			case .up: ui.scale = min(3, ui.scale + 1)
			case .down: ui.scale = max(1, ui.scale - 1)
			case .left, .right: break
			}
		case .direction(let direction?, let modifiers) where modifiers.contains(.left):
			ui.camera = ui.camera.diagonal(direction).clamped(size)
		case .scale(let value): ui.scale = value
		case .pan(let offset): ui.camera = ui.camera.panned(by: offset, size: size)
		default: return false
		}
		return true
	}

	func handlePan(_ gesture: UIPanGestureRecognizer, scene: TACScene) {
		guard let view = gesture.view, let camera = scene.camera else { return }
		switch gesture.state {
		case .began:
			camera.removeAction(forKey: SKAction.cameraPositionKey)
			panOrigin = camera.position
			pan = .zero
			panTranslation = .zero
			tracking = true
		case .changed:
			guard let panOrigin, let panTranslation else { return }
			let translation = gesture.translation(in: view)
			pan = pan + cameraOffset(for: translation - panTranslation, camera: camera)
			self.panTranslation = translation
			camera.position = panOrigin + pan
		case .ended, .cancelled, .failed:
			guard panOrigin != nil, let panTranslation else { return }
			let velocity = gesture.state == .ended ? gesture.velocity(in: view) : .zero
			let remaining = gesture.translation(in: view) - panTranslation
			let projectedOffset = pan + cameraOffset(
				for: remaining + velocity * 0.18,
				camera: camera
			)
			let dxy = gridOffset(for: projectedOffset)
			let speed = cameraOffset(for: velocity, camera: camera).length
			scene.apply(.pan(dxy))

			let target = scene.ui.camera.point
			camera.removeAction(forKey: SKAction.cameraPositionKey)
			let distance = (target - camera.position).length
			let duration = min(0.45, max(0.12, distance / max(speed, 200) * 2))
			let move = SKAction.move(to: target, duration: duration)
			move.timingMode = .easeOut
			camera.run(
				.sequence([move, .run { [weak self] in self?.finishCameraPan() }]),
				withKey: SKAction.cameraPositionKey
			)
		default:
			break
		}
	}

	private func cameraOffset(for translation: CGPoint, camera: SKCameraNode) -> CGPoint {
		CGPoint(
			x: -translation.x * camera.xScale,
			y: translation.y * camera.yScale
		)
	}

	private func gridOffset(for point: CGPoint) -> XY {
		func component(_ value: CGFloat) -> Int {
			Int(min(CGFloat(Int8.max), max(CGFloat(Int8.min), value.rounded())))
		}
		let x = point.x / CGSize.tile.width
		let y = point.y / CGSize.tile.height
		return XY(component(x - y), component(x + y))
	}

	private func finishCameraPan() {
		pan = .zero
		panOrigin = nil
		panTranslation = nil
		tracking = false
	}
}
