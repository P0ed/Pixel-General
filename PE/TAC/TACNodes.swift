import SpriteKit
import CORE

@MainActor
final class TacticalNodes {
	weak var scene: TACScene?
	let camera = SKCameraNode()
	let map: MapNodes
	let sprites = SKNode()
	var units: [192 of SKNode?] = .init(repeating: nil)
	var lit = SetXY.empty
	var overlayKey: OverlayKey?

	enum OverlayKey: Equatable {
		case terrain
		case team(UInt32)
		case owner(UInt32)
		case facing(XY, Facing, Bool)
	}

	init(scene: TACScene, tac: borrowing TACState) {
		self.scene = scene
		map = MapNodes.make(
			root: scene,
			size: tac.map.size,
			decorations: .decorations,
			overlay: .overlay
		)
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
		overlayKey = nil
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
			map.setTile(from: terrain, at: xy)
		}
	}

	func update(_ state: borrowing TACState, _ ui: borrowing UIState) {
		updateView(state, ui)
		updateOverlayIfNeeded(state: state, ui: ui)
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
			selected: ui.selectedUnit == .none ? nil : state.position[ui.selectedUnit]
		)
	}

	private func updateOverlayIfNeeded(state: borrowing TACState, ui: borrowing UIState) {
		let key: OverlayKey
		switch ui.mapMode {
		case .terrain: key = .terrain
		case .team: key = .team(state.turn)
		case .owner: key = .owner(state.turn)
		case .facing:
			let target = state.uidAt(ui.cursor)
			let id = state.showsUnit(target) ? target : ui.selectedUnit
			if state.showsUnit(id) {
				let stab = ui.selectedUnit != .none && id != ui.selectedUnit && state.units[ui.selectedUnit][.backstab]
				key = .facing(state.position[id], state.units[id].facing, stab)
			} else { key = .terrain }
		}
		state.units.forEachAlive { i, _ in units[i]?.isHidden = !state.showsUnit(i.uid) }
		let lit = ui.selectable ?? state.visibleToHuman
		let changed = overlayKey != key
		guard changed || self.lit != lit else { return }
		for xy in state.map.indices where changed || self.lit[xy] != lit[xy] {
			let overlay: TileOverlay = switch key {
			case .team: state.team(state.control[xy]).map(TileOverlay.team) ?? .none
			case .owner: .owner(state.control[xy])
			case .facing(let center, let facing, let stab) where xy != center && xy.stepDistance(to: center) <= 3:
				switch facing.direction(from: xy - center, backstab: stab) {
				case .front: .front
				case .side: .side
				case .rear: .rear
				case .ranged: .none
				}
			default: lit[xy] ? .none : .fog
			}
			map.setOverlay(overlay, at: xy)
		}
		self.lit = lit
		overlayKey = key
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
