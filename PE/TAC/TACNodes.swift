import SpriteKit
import CORE

@MainActor
final class TacticalNodes {
	weak var scene: TACScene?
	let camera = SKCameraNode()
	let map: MapNodes
	let sprites = SKNode()
	var units: [192 of SKNode?] = .init(repeating: nil)
	private var lit = SetXY.empty
	private var viewport = CGRect.null

	init(scene: TACScene, tac: borrowing TACState) {
		self.scene = scene
		map = MapNodes(root: scene, size: tac.map.size)
		scene.addChild(sprites)
		scene.addChild(camera)
		scene.camera = camera
		reload(tac)
	}

	func reload(_ state: borrowing TACState) {
		camera.removeAllActions()
		let backdrop = state.players.count < 2
		camera.position = backdrop ? Self.mapCenter.point : .zero
		camera.setScale(1)
		lit = state.visibleToHuman
		map.cursor.isHidden = backdrop
		map.selection.isHidden = true
		if backdrop {
			setTerrain(BattleMap<Terrain>(seed: 0))
		} else {
			setTerrain(state.map)
		}

		sprites.removeAllChildren()
		units = .init(repeating: nil)
		for i in state.units.indices where state.units[i].alive {
			addUnit(i.uid, state)
		}
	}

	static let mapCenter = XY(16, 16)

	private func setTerrain(_ terrain: borrowing BattleMap<Terrain>) {
		for xy in terrain.indices {
			map.setTile(terrain[xy], at: xy, lit: lit[xy])
		}
	}

	func update(_ state: borrowing TACState, _ ui: borrowing UIState) {
		updateView(state, ui)
		state.units.forEachAlive { i, _ in units[i]?.isHidden = !state.showsUnit(i.uid) }
		let lit = ui.selectable ?? state.visibleToHuman
		guard lit != self.lit else { return }
		for xy in state.map.indices where lit[xy] != self.lit[xy] {
			map.setTile(state.map[xy], at: xy, lit: lit[xy])
		}
		self.lit = lit
	}

	func updateViewport(size: CGSize) {
		let width = (size.width - 1) * camera.xScale
		let height = (size.height - 1) * camera.yScale
		let rect = CGRect(x: camera.position.x - width / 2, y: camera.position.y - height / 2, width: width, height: height)
		guard rect != viewport else { return }
		viewport = rect
		// SpriteKit can cache an empty row if it first renders exactly on the viewport boundary.
		for row in map.rows { row.isHidden = rect.intersection(row.frame).isEmpty }
	}

	private func updateView(_ state: borrowing TACState, _ ui: borrowing UIState) {
		let cameraPosition = ui.camera.point
		if scene?.cameraTracking != true, camera.position != cameraPosition {
			camera.run(
				.move(to: cameraPosition, duration: 0.15),
				withKey: SKAction.cameraPositionKey
			)
		}
		let cameraScale = CGFloat(1 << ui.scale) / 2.0
		if camera.xScale != cameraScale {
			camera.run(.scale(to: cameraScale, duration: 0.15))
		}
		guard state.players.count >= 2 else { return }
		map.update(
			cursor: ui.cursor,
			selected: ui.selectedUnit == .none ? nil : state.position[ui.selectedUnit],
			in: state.map
		)
	}

	func addUnit(_ uid: UID, _ state: borrowing TACState) {
		let unit = state.units[uid]
		let sprite = unit.sprite(team: state.team(unit.owner))
		let xy = state.position[uid]
		sprite.position = state.map.point(at: xy)
		sprite.zPosition = map.zPosition(at: xy)
		sprite.isHidden = !state.showsUnit(uid)
		sprites.addChild(sprite)
		units[uid] = sprite
	}

	func removeUnit(_ uid: UID) {
		units[uid]?.removeFromParent()
		units[uid] = .none
	}
}

extension TACState {
	var visibleToHuman: SetXY {
		if isFinished { return .full }
		for offset in 0..<players.count {
			let index = (playerIndex + players.count - offset) % players.count
			if players[index].type == .human { return vision[index] }
		}
		return .full
	}

	func isVisibleToHuman(_ xy: XY) -> Bool { visibleToHuman[xy] }
	func showsUnit(_ id: UID) -> Bool { !offMap(unit: id) && isVisibleToHuman(position[id]) }
}
