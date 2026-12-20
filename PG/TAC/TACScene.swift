import SpriteKit
import UIKit
import COR

final class TACScene: SKScene {
	private let hid = HIDController()

	private var isPresented = false
	private var processing = false
	private var pending: Input?
	private let cameraController = CameraController()
	var cameraTracking: Bool { cameraController.tracking }
	private var menus: MenuController
	private(set) var menuState: Menu?
	var itemTouch: (index: Int, origin: CGPoint)?
	var pressedSlot: MenuAction? { didSet { didSetPressedSlot(oldValue) } }
	var chordModifier: InputModifiers?
	private var menuButtonRects: [(slot: MenuAction, rect: CGRect)] = []
	private var hoveredSlot: MenuAction? { didSet { if hoveredSlot != oldValue { updateStatus() } } }
	private(set) var ui: UIState
	private let ai = AI.heuristic
	private(set) var baseNodes: BaseNodes?
	private(set) var nodes: TacticalNodes?
	private var enterBackground: Any?
	private var panRecognizer: UIPanGestureRecognizer?
	private var hoverRecognizer: UIHoverGestureRecognizer?

	init(ui: consuming UIState = .init(), size: CGSize = .scene, results: Bool = false) {
		self.ui = ui
		menus = MenuController(finished: game.tac.isFinished, results: results)
		super.init(size: size)
	}

	required init?(coder aDecoder: NSCoder) { fatalError() }

	override func sceneDidLoad() {
		backgroundColor = .black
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

		updateState()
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
			let slot = menus.navigate(input, count: menuState.items.count)
			let effect = slot.map { menus.perform(menuState[$0].command) } ?? .none
			updateMenu()
			switch effect {
			case .none: advance()
			case .save: saveGame()
			case .tactical(let action): react(.action(action))
			case .exit:
				saveGame()
				exit(EXIT_SUCCESS)
			case .load(let slot):
				saveGame()
				game = UserDefaults.standard.loadGame(slot: slot)
				PG.view.present(TACScene())
			case .present:
				saveGame()
				PG.view.present(TACScene())
			}
		} else if processing, case .pan = input {
			_ = cameraController.move(input, ui: &ui, size: game.tac.map.size)
		} else if processing {
			pending = input
		} else if cameraController.move(input, ui: &ui, size: game.tac.map.size) {
			react(.none)
		} else {
			react(game.tac.apply(input, ui: &ui))
		}
	}

	private func react(_ reaction: InputReaction) {
		guard let nodes, !processing else { return }

		switch reaction {
		case .none:
			updateState()
			advance()
		case .action(let action):
			processing = true
			let events = game.reduce(action, ui: &ui)
			if game.tac.isFinished { saveGame() }
			Task {
				for event in events {
					guard isPresented else { return }
					await nodes.process(event, game.tac)
				}
				processing = false
				guard isPresented else { return }
				updateState()
				advance()
			}
		case .presentation(let intent):
			nodes.update(game.tac, ui)
			let screen: MenuScreen = switch intent {
			case .menu: game.tac.isFinished ? .hq : .battle
			case .shop: .shop(.settlement(ui.cursor))
			}
			_ = menus.perform(.open(screen))
			updateMenu()
			advance()
		}
	}

	private func advance() {
		guard isPresented, !processing, menuState == nil else { return }
		if let input = pending {
			pending = nil
			apply(input)
		} else if let action = game.tac.auto(ui: ui) ? ai(game.tac) : nil {
			react(.action(action))
		}
	}

	private func updateState() {
		guard let nodes, !processing else { return }
		updateStatus()
		nodes.update(game.tac, ui)
	}

	private func didSetPressedSlot(_ oldValue: MenuAction?) {
		guard pressedSlot != oldValue else { return }
		oldValue.map { slot in baseNodes?.menu.setMenuButton(slot, pressed: false) }
		pressedSlot.map { slot in baseNodes?.menu.setMenuButton(slot, pressed: true) }
	}

	private func updateMenu() {
		menuState = menus.menu
		if let menuState, let baseNodes {
			if baseNodes.menu.root.isHidden || baseNodes.menu.isHiding {
				baseNodes.menu.showMenu(menuState)
				updateMenuButtonRects()
			} else {
				baseNodes.menu.updateMenu(menuState)
			}
		} else {
			pressedSlot = nil
			itemTouch = nil
			chordModifier = nil
			menuButtonRects = []
			hoveredSlot = nil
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
		cameraController.handlePan(gesture, scene: self)
	}
}
