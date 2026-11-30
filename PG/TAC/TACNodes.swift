import SpriteKit
import COR

@MainActor
final class TacticalNodes {
	weak var scene: TACScene?
	var camera: SKCameraNode
	var map: MapNodes
	var units: [192 of SKNode?]
	var lit: SetXY
	var overlayKey: OverlayKey?

	enum OverlayKey: Equatable {
		case terrain
		case team(UInt32)
		case country(UInt32)
		case supply(SupplySources, MoveType)
	}

	init(scene: TACScene, tac: borrowing TACState) {
		let map = Self.addMap(root: scene, state: tac)
		self.scene = scene
		self.camera = Self.addCamera(root: scene)
		self.map = map
		self.lit = tac.litTiles(ui: scene.ui)
		self.units = .init(
			head: tac.units.map { i, u in
				guard u.alive else { return nil }
				let sprite = u.sprite
				let xy = tac.position[i]
				sprite.position = tac.map.point(at: xy)
				sprite.zPosition = map.zPosition(at: xy)
				sprite.isHidden = !tac.showsUnit(i.uid)
				scene.addChild(sprite)
				return sprite
			},
			tail: nil
		)
	}

	private static func addMap(root: SKNode, state: borrowing TACState) -> MapNodes {
		let map = MapNodes.make(
			root: root,
			size: state.map.size,
			decorations: .decorations,
			overlay: .overlay
		)
		state.map.indices.forEach { xy in
			map.setTile(from: state.map, at: xy)
		}
		return map
	}

	private static func addCamera(root: SKNode) -> SKCameraNode {
		let camera = SKCameraNode()
		root.addChild(camera)
		(root as? SKScene)?.camera = camera
		return camera
	}

	func updateUnits(_ state: borrowing TACState) {
		state.units.forEachAlive { i, u in
			units[i]?.update(hp: u.hp)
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

	func addUnit(_ uid: UID, node: SKNode) {
		scene?.addChild(node)
		units[uid] = node
	}

	func removeUnit(_ uid: UID) {
		units[uid]?.removeFromParent()
		units[uid] = .none
	}
}

@MainActor
extension TACState {

	func auto(ui: borrowing UIState) -> Bool {
		!isFinished && (tac.player.type == .ai || ui.autoBattle)
	}

	func litTiles(ui: borrowing UIState) -> SetXY {
		isFinished ? .full : ui.selectable ?? visibleToHuman
	}

	func showsUnit(_ uid: UID) -> Bool {
		isFinished ? !offMap(unit: uid) : isVisibleToHuman(uid)
	}
}
