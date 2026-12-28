import FCOR

enum MapMode: UInt8, Hashable {
	case terrain, owner, team, facing
}

@MainActor
struct UIState: ~Copyable {
	var cursor: XY = .zero
	var camera: XY = .zero
	var selectedUnit: UID = .none
	var selectable: SetXY?
	var scale: Int = 1
	var mapMode: MapMode = .terrain
	var autoBattle: Bool = false
}

@MainActor
extension Game {

	mutating func reduce(_ action: Action, ui: inout UIState) -> [Event] {
		guard !tac.isFinished else { return [] }
		let events = tac.reduce(action)

		if action == .end || tac.isFinished {
			ui.selectedUnit = .none
			ui.selectable = nil
			if tac.isFinished { ui.autoBattle = false }
			if tac.player.type == .human && !ui.autoBattle { tac.focus(ui: &ui) }
		} else if !events.isEmpty && !tac.auto(ui: ui) {
			switch action {
			case .move(let id, _), .attack(let id, _):
				ui.selectedUnit = tac.units[id].alive && (tac.units[id].hasActions || tac.canFace(id)) ? id : .none
				if case .move = action { ui.cursor = tac.position[id] }
			case .rest, .purchase: ui.selectedUnit = .none
			default: break
			}
		} else if !events.isEmpty, let focus = action.cameraFocus(in: tac) {
			let cam = ui.camera
			let across = (focus.x + focus.y) - (cam.x + cam.y)
			let depth = (focus.y - focus.x) - (cam.y - cam.x)
			if abs(across) > 8 * ui.scale || abs(depth) > 10 * ui.scale {
				ui.camera = focus.clamped(tac.map.size)
			}
		}

		tac.refreshSelectable(ui: &ui)
		return events
	}
}

@MainActor
private extension TACState {

	func refreshSelectable(ui: inout UIState) {
		ui.selectable = canMove(unit: ui.selectedUnit)
			? moves(for: ui.selectedUnit).setXY : nil
	}
}

private extension Action {

	func cameraFocus(in sim: borrowing TACState) -> XY? {
		switch self {
		case .move(let uid, _), .rest(let uid), .face(let uid, _):
			let xy = sim.position[uid]
			return sim.isVisibleToHuman(xy) ? xy : nil
		case .attack(let src, let dst):
			let s = sim.position[src], d = sim.position[dst]
			return sim.isVisibleToHuman(s) ? s : sim.isVisibleToHuman(d) ? d : nil
		case .purchase, .end, .abandon:
			return nil
		}
	}
}

enum PresentationIntent {
	case shop
	case menu
}


enum InputReaction {
	case action(Action)
	case presentation(PresentationIntent)
	case none
}

@MainActor
extension TACState {

	func auto(ui: borrowing UIState) -> Bool {
		!isFinished && (player.type == .ai || ui.autoBattle)
	}

	func apply(_ input: Input, ui: inout UIState) -> InputReaction {
		guard !isFinished else { return .none }
		if auto(ui: ui) {
			switch input {
			case .menu, .pan, .scale, .direction, .action(_, modifiers: [.left,.right]): break
			default: return .none
			}
		}
		defer { refreshSelectable(ui: &ui) }

		return switch input {
		case .direction(let direction?, modifiers: let modifiers):
			directionalAction(direction, modifiers: modifiers, ui: &ui)
		case .action(let action?, modifiers: let modifiers):
			buttonAction(action, modifiers: modifiers, ui: &ui)
		case .target(.prev): prevUnit(ui: &ui)
		case .target(.next): nextUnit(ui: &ui)
		case .tile(let xy): select(xy, ui: &ui)
		case .scale(let value): { ui.scale = value; return .none }()
		case .pan(let offset):
			{ ui.camera = ui.camera.panned(by: offset, size: map.size); return .none }()
		case .menu: .presentation(.menu)
		default: .none
		}
	}

	private func directionalAction(
		_ direction: Direction,
		modifiers: InputModifiers,
		ui: inout UIState
	) -> InputReaction {
		if modifiers.contains(.right) { return zoom(direction, ui: &ui) }
		if modifiers.contains(.left) { return moveCamera(direction, ui: &ui) }
		return moveCursor(direction, ui: &ui)
	}

	private func buttonAction(
		_ action: InputAction,
		modifiers: InputModifiers,
		ui: inout UIState
	) -> InputReaction {
		if modifiers == [.left, .right] { return toggleSettings(action, ui: &ui) }
		if modifiers == .right { return setMapMode(action, ui: &ui) }
		if modifiers == .left { return .none }

		return switch action {
		case .a: primaryAction(ui: &ui)
		case .b: secondaryAction(ui: &ui)
		case .c: rotate(ui.selectedUnit)
		case .d: rest(ui.selectedUnit)
		}
	}

	private func setMapMode(_ action: InputAction, ui: inout UIState) -> InputReaction {
		switch action {
		case .a: ui.mapMode = .terrain
		case .b: ui.mapMode = .owner
		case .c: ui.mapMode = .team
		case .d: ui.mapMode = .facing
		}
		return .none
	}

	private func toggleSettings(_ action: InputAction, ui: inout UIState) -> InputReaction {
		switch action {
		case .a: break
		case .b: break
		case .c: break
		case .d: ui.autoBattle.toggle()
		}
		return .none
	}

	private func zoom(_ direction: Direction, ui: inout UIState) -> InputReaction {
		switch direction {
		case .up: ui.scale = min(3, ui.scale + 1)
		case .down: ui.scale = max(1, ui.scale - 1)
		case .left, .right: break
		}
		return .none
	}

	private func moveCamera(_ direction: Direction, ui: inout UIState) -> InputReaction {
		ui.camera = ui.camera.diagonal(direction).clamped(map.size)
		return .none
	}

	private func select(_ xy: XY, ui: inout UIState) -> InputReaction {
		guard map.contains(xy) else { return .none }
		ui.cursor = xy
		if player.type == .human { return primaryAction(ui: &ui) }
		return .none
	}

	private func moveCursor(_ direction: Direction, ui: inout UIState) -> InputReaction {
		let xy = ui.cursor.neighbor(direction)
		if map.contains(xy) { ui.cursor = xy }
		return .none
	}

	private func primaryAction(ui: inout UIState) -> InputReaction {
		let target = uidAt(ui.cursor)
		let id = ui.selectedUnit
		if isVisible(target) {
			if canAttack(src: id, dst: target) { return .action(.attack(id, target)) }
			ui.selectedUnit = target == id ? .none : target
		} else if canMove(unit: id), ui.selectable?[ui.cursor] == true {
			return .action(.move(id, ui.cursor))
		} else if !shopUnits(at: ui.cursor).isEmpty {
			return .presentation(.shop)
		} else {
			ui.selectedUnit = .none
		}
		return .none
	}

	private func secondaryAction(ui: inout UIState) -> InputReaction {
		ui.selectedUnit = .none
		return .none
	}

	private func rotate(_ id: UID) -> InputReaction {
		guard canFace(id) else { return .none }
		return .action(.face(id, units[id].facing.clockwise))
	}

	private func rest(_ id: UID) -> InputReaction {
		guard replacements(for: id) != nil else { return .none }
		return .action(.rest(id))
	}

	func focus(ui: inout UIState) {
		let xy = units.firstMapAlive { i, u in u.owner == player.id ? position[i] : nil }
			?? settlements.firstMap { control[$0] == player.id ? $0 : nil } ?? XY(32,32)
		ui.cursor = xy
		ui.camera = xy
	}

	private func prevUnit(ui: inout UIState) -> InputReaction {
		nextUnit(reversed: true, ui: &ui)
	}

	private func nextUnit(reversed: Bool = false, ui: inout UIState) -> InputReaction {
		let cnt = units.count
		var idx = ui.selectedUnit != .none ? ui.selectedUnit.index : (reversed ? 0 : -1)

		for _ in units.indices {
			idx += reversed ? -1 : 1
			let i = (cnt + idx) % cnt
			let u = units[i]

			if u.alive, !offMap(unit: i.uid), u.owner == player.id, u.hasActions {
				ui.selectedUnit = i.uid
				ui.cursor = position[i]
				ui.camera = position[i]
				return .none
			}
		}
		ui.selectedUnit = .none
		return .none
	}
}
