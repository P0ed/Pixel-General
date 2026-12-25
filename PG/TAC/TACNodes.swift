import SpriteKit
import COR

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
		case country(UInt32)
		case supply(SupplySources, MoveType)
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
		camera.position = .zero
		camera.setScale(1)
		overlayKey = nil
		for xy in state.map.indices {
			map.setTile(from: state.map, at: xy)
		}

		sprites.removeAllChildren()
		units = .init(repeating: nil)
		for i in state.units.indices where state.units[i].alive {
			addUnit(i.uid, state)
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
		map.update(
			cursor: ui.cursor,
			selected: ui.selectedUnit == .none ? nil : state.position[ui.selectedUnit]
		)
	}

	private func updateOverlayIfNeeded(state: borrowing TACState, ui: borrowing UIState) {
		let type = Self.selectedType(state, ui)
		let key: OverlayKey = switch ui.mapMode {
		case .terrain: .terrain
		case .team: .team(state.turn)
		case .country: .country(state.turn)
		case .supply:
			.supply(
				type.isNaval && state.player.type == .human
					? state.supplySources(for: state.country) : state.humanSupply,
				type.isNaval ? .naval : type.isAir ? .air : .leg
			)
		}

		let lit = state.litTiles(ui: ui)
		let previousLit = self.lit
		let overlayChanged = key != overlayKey
		let litChanged = lit != previousLit
		guard overlayChanged || litChanged else { return }
		self.lit = lit
		overlayKey = key

		if overlayChanged || key == .terrain {
			for xy in state.map.indices where overlayChanged || lit[xy] != previousLit[xy] {
				map.setOverlay(overlay(for: state, at: xy, key: key, lit: lit[xy]), at: xy)
			}
		}
		if litChanged {
			state.units.forEachAlive { i, u in
				units[i]?.isHidden = !state.showsUnit(i.uid)
			}
		}
	}

	private static func selectedType(_ state: borrowing TACState, _ ui: borrowing UIState) -> UnitType {
		guard ui.selectedUnit != .none else { return .inf }
		let unit = state.units[ui.selectedUnit]
		return unit.alive ? unit.type : .inf
	}

	private func overlay(
		for state: borrowing TACState,
		at xy: XY,
		key: OverlayKey,
		lit: Bool
	) -> TileOverlay {
		switch key {
		case .terrain where !lit:
			return .fog
		case .team where state.map[xy] != .sea:
			return .team(state.control[xy].team)
		case .country where state.map[xy] != .sea:
			return .country(state.control[xy])
		case .supply(let supply, let moveType) where state.map[xy] != .sea:
			let value: Int8 = switch moveType {
			case .air: supply.airfields[xy] ? supply.airLevel(at: xy) : .min
			case .naval: supply.ports[xy] ? supply.navalLevel(at: xy) : .min
			default: supply.level(at: xy, terrain: state.map[xy])
			}
			return .level(UInt8(clamping: min(7, value + 3)))
		default:
			return .none
		}
	}

	func addUnit(_ uid: UID, _ state: borrowing TACState) {
		let sprite = state.units[uid].sprite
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

@MainActor
extension TACState {

	func litTiles(ui: borrowing UIState) -> SetXY {
		isFinished ? .full : ui.selectable ?? visibleToHuman
	}

	func showsUnit(_ uid: UID) -> Bool {
		isFinished ? !offMap(unit: uid) : isVisibleToHuman(uid)
	}
}
