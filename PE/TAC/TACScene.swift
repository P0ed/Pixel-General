import SpriteKit
import UIKit
import CORE

final class TACScene: SKScene {
	private let hid = HIDController()

	private var isPresented = false
	private var processing = false
	private var pending: Input?
	private(set) var pan: CGPoint = .zero
	private(set) var cameraTracking = false
	private var panOrigin: CGPoint?
	private var panTranslation: CGPoint?
	private var menus = MenuController(finished: game.tac.isFinished)
	private(set) var menuState: Menu?
	var itemTouch: Int?
	var pressedSlot: MenuAction? { didSet { didSetPressedSlot(oldValue) } }
	var chordModifier: InputModifiers?
	private var menuButtonRects: [(slot: MenuAction, rect: CGRect)] = []
	private var hoveredSlot: MenuAction? { didSet { if menuState != nil, hoveredSlot != oldValue { updateStatus() } } }
	private(set) var ui = UIState(camera: TacticalNodes.mapCenter) { didSet { didSetState() } }
	private var ai = AI.heuristic
	var nextSeed = { Int.random(in: 0..<Int.max) }
	private(set) var baseNodes: BaseNodes?
	private(set) var nodes: TacticalNodes?
	private var enterBackground: Any?
	private var panRecognizer: UIPanGestureRecognizer?
	private var hoverRecognizer: UIHoverGestureRecognizer?

	override func sceneDidLoad() {
		backgroundColor = .sceneBackground
		scaleMode = .aspectFit

		enterBackground = NotificationCenter.default.addMainActorObserver(
			forName: UIApplication.didEnterBackgroundNotification,
			using: { [weak self] _ in
				if let self, isPresented { saveGame() }
			}
		)
		nodes = TacticalNodes(scene: self, tac: game.tac)

		baseNodes = makeBaseNodes()
		baseNodes?.layout(size: size)

		hid.send = { [weak self] input in self?.pressInput(input) }
		hid.up = { [weak self] input in self?.releaseInput(input) }

		didSetState()
		updateMenu()
	}

	isolated deinit {
		if let enterBackground { NotificationCenter.default.removeObserver(enterBackground) }
	}

	override func didMove(to view: SKView) {
		isPresented = true
		updateMenuButtonRects()
		controller.keyHandler = { [weak self] key in self?.handle(key: key) ?? false }
		controller.keyUpHandler = { [weak self] key, cancelled in
			self?.handle(keyUp: key, cancelled: cancelled) ?? false
		}

		let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
		pan.minimumNumberOfTouches = 2
		pan.maximumNumberOfTouches = 2
		pan.allowedScrollTypesMask = .all
		view.addGestureRecognizer(pan)
		panRecognizer = pan

		let hover = UIHoverGestureRecognizer(target: self, action: #selector(handleHover(_:)))
		view.addGestureRecognizer(hover)
		hoverRecognizer = hover
		advance()
	}

	override func willMove(from view: SKView) {
		isPresented = false
		if let panRecognizer { view.removeGestureRecognizer(panRecognizer) }
		if let hoverRecognizer { view.removeGestureRecognizer(hoverRecognizer) }
		panRecognizer = nil
		hoverRecognizer = nil
	}

	override func didChangeSize(_ oldSize: CGSize) {
		baseNodes?.layout(size: size)
		updateMenuButtonRects()
	}

	override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
		guard let touch = touches.first else { return }
		processTouch(at: touch.location(in: self))
	}

	override func update(_ currentTime: TimeInterval) {
		if let chordModifier, !chordModifier.isKeyDown { cancelPress() }
		guard isPresented, !processing, menuState == nil, settings.animationSpeed == 3,
			game.tac.auto(ui: ui), let nodes else { return }
		processing = true
		for _ in 0..<32 {
			guard game.tac.auto(ui: ui), let action = ai(game.tac) else { break }
			let events = game.reduce(action, ui: &ui)
			for event in events { nodes.finish(event, game.tac) }
			if action == .end { saveGame() }
		}
		processing = false
		didSetState()
	}

	override func didFinishUpdate() {
		nodes?.updateViewport(size: size)
	}

	override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
		guard let touch = touches.first else { return }
		releaseTouch(at: touch.location(in: self))
	}

	override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
		cancelPress()
	}

	func apply(_ input: Input) {
		guard isPresented else { return }
		if let menuState {
			let slot = menus.navigate(input, count: menuState.itemCount)
			let effect = slot.map { menus.perform(menuState[$0].command, seed: nextSeed()) } ?? .none
			switch effect {
			case .none: break
			case .tactical(let action): react(.action(action))
			case .auto:
				ui.selectedUnit = .none
				ui.selectable = nil
				ui.autoBattle.toggle()
				ai = AI.heuristic
			case .main:
				saveGame()
				game.tac = .empty
				reloadGame()
			case .reload: reloadGame()
			}
			updateMenu()
			advance()
		} else if processing, case .pan = input {
			_ = game.tac.apply(input, ui: &ui)
		} else if processing {
			pending = input
		} else {
			react(game.tac.apply(input, ui: &ui))
		}
	}

	private func reloadGame() {
		pending = nil
		finishCameraPan()
		clearMenuInput()
		ai = AI.heuristic
		menus = MenuController(finished: game.tac.isFinished)
		nodes?.reload(game.tac)
		var initial = UIState(camera: TacticalNodes.mapCenter)
		if game.tac.players.count >= 2 {
			game.tac.focus(ui: &initial)
			if game.tac.isFinished { menus.showResults() }
		}
		ui = initial
	}

	func showResults() {
		pending = nil
		menus.showResults()
		updateMenu()
	}

	private func react(_ reaction: InputReaction) {
		guard let nodes, !processing else { return }

		switch reaction {
		case .none:
			didSetState()
			advance()
		case .action(let action):
			processing = true
			let events = game.reduce(action, ui: &ui)
			if action == .end || game.tac.isFinished { saveGame() }
			Task {
				for event in events {
					guard isPresented else { return }
					await nodes.process(event, game.tac)
				}
				processing = false
				guard isPresented else { return }
				didSetState()
				advance()
			}
		case .presentation(let intent):
			switch intent {
			case .menu: menus.open(.battle)
			case .shop: menus.open(.recruit(ui.cursor))
			}
			updateMenu()
			advance()
		}
	}

	private func advance() {
		guard isPresented, !processing, menuState == nil else { return }
		if let input = pending {
			pending = nil
			apply(input)
		} else if settings.animationSpeed != 3, let action = game.tac.auto(ui: ui) ? ai(game.tac) : nil {
			react(.action(action))
		}
	}

	private func didSetState() {
		guard let nodes, !processing else { return }
		updateStatus()
		nodes.update(game.tac, ui)
	}

	private func didSetPressedSlot(_ oldValue: MenuAction?) {
		guard pressedSlot != oldValue else { return }
		oldValue.map { slot in baseNodes?.menu.setMenuButton(slot, pressed: false) }
		pressedSlot.map { slot in baseNodes?.menu.setMenuButton(slot, pressed: true) }
	}

	private func clearMenuInput() {
		pressedSlot = nil
		itemTouch = nil
		chordModifier = nil
		menuButtonRects = []
		hoveredSlot = nil
	}

	private func updateMenu() {
		menuState = menus.menu(ui: ui)
		if let menuState, let baseNodes {
			if baseNodes.menu.root.isHidden || baseNodes.menu.isHiding {
				baseNodes.menu.showMenu(menuState)
			} else {
				baseNodes.menu.updateMenu(menuState)
			}
			if menuButtonRects.isEmpty { updateMenuButtonRects() }
		} else {
			clearMenuInput()
			if baseNodes?.menu.root.isHidden == false { baseNodes?.menu.hideMenu() }
		}
		updateStatus()
	}

	private func updateStatus() {
		baseNodes?.updateStatus(
			menuState.map { $0.status(hovering: hoveredSlot) } ?? game.tac.status(ui)
		)
	}

	private func updateMenuButtonRects() {
		guard isPresented, menuState != nil, let baseNodes else { return }
		menuButtonRects = baseNodes.menu.buttonRectsInView(of: self)
	}

	@objc func handleHover(_ gesture: UIHoverGestureRecognizer) {
		guard let view = gesture.view, !menuButtonRects.isEmpty else {
			hoveredSlot = nil
			return
		}
		switch gesture.state {
		case .began, .changed:
			let point = gesture.location(in: view)
			hoveredSlot = menuButtonRects.first { $0.rect.contains(point) }?.slot
		default:
			hoveredSlot = nil
		}
	}

	@objc func handlePan(_ gesture: UIPanGestureRecognizer) {
		guard let view = gesture.view, let camera else { return }
		switch gesture.state {
		case .began:
			camera.removeAction(forKey: SKAction.cameraPositionKey)
			panOrigin = camera.position
			pan = .zero
			panTranslation = .zero
			cameraTracking = true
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
			apply(.pan(dxy))

			let target = ui.camera.point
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
		cameraTracking = false
	}
}
