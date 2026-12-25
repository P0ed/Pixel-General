import COR

enum MapMode: UInt8, Hashable {
	case terrain, country, team, supply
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

		switch (action, events.last) {
		case (.abandon, _), (_, .end):
			hq.complete(&tac)
			ui.selectedUnit = .none
			ui.selectable = nil
			ui.autoBattle = false
			return events
		case (.end, _): ui.selectedUnit = .none
		case (_, nil): break
		case (.move(let uid, _), _), (.attack(let uid, _), _):
			if tac.player.type == .human {
				let keep = tac.units[uid].alive && tac.units[uid].hasActions || tac.cargo[uid] != .none
				ui.selectedUnit = keep ? uid : .none
			}
		case (.embark(_, let transport), _) where tac.player.type == .human:
			ui.selectedUnit = transport
		default: break
		}

		if !events.isEmpty, tac.player.type != .human, let focus = action.cameraFocus(in: tac) {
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
		ui.selectable = ui.selectedUnit != .none && units[ui.selectedUnit].canMove
			? moves(for: ui.selectedUnit).setXY : nil
	}
}

private extension Action {

	func cameraFocus(in sim: borrowing TACState) -> XY? {
		switch self {
		case .move(let uid, _), .embark(let uid, _), .resupply(let uid):
			let xy = sim.position[uid]
			return sim.isVisibleToHuman(xy) ? xy : nil
		case .disembark(_, let xy):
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
		if isFinished {
			switch input {
			case .menu, .action(.a, modifiers: []): return .presentation(.menu)
			case .tile(let xy):
				if map.contains(xy) { ui.cursor = xy }
				return .none
			case .action(let action?, modifiers: .right): return setMapMode(action, ui: &ui)
			case .pan, .scale, .direction: break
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
		case .c: squareAction(ui: &ui)
		case .d: triangleAction(ui: &ui)
		}
	}

	private func setMapMode(_ action: InputAction, ui: inout UIState) -> InputReaction {
		switch action {
		case .a: ui.mapMode = .terrain
		case .b: ui.mapMode = .country
		case .c: ui.mapMode = .team
		case .d: ui.mapMode = .supply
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
		let playerCountry = country
		let playerType = self[playerCountry].type

		if ui.selectedUnit != .none {
			let unit = units[ui.selectedUnit]
			let unitCountry = unit.country

			if let dst = unitAt(ui.cursor), vision[playerIndex][ui.cursor] {
				if playerType == .human, unitCountry == playerCountry, dst.country.team != unitCountry.team {
					return .action(.attack(ui.selectedUnit, unitsMap[ui.cursor]))
				} else if canEmbark(unit: ui.selectedUnit, transport: unitsMap[ui.cursor]), playerType == .human {
					return .action(.embark(ui.selectedUnit, unitsMap[ui.cursor]))
				} else {
					let target = unitsMap[ui.cursor]
					ui.selectedUnit = target == ui.selectedUnit ? .none : target
				}
			} else if unitCountry == playerCountry, unit.canMove, playerType == .human {
				return .action(.move(ui.selectedUnit, ui.cursor))
			} else if map[ui.cursor].isSettlement, control[ui.cursor] == playerCountry, playerType == .human {
				return .presentation(.shop)
			} else {
				ui.selectedUnit = .none
			}
		} else if vision[playerIndex][ui.cursor], unitAt(ui.cursor) != nil {
			ui.selectedUnit = unitsMap[ui.cursor]
		} else if map[ui.cursor].isSettlement,
			  control[ui.cursor] == playerCountry,
			  playerType == .human {
			return .presentation(.shop)
		}
		return .none
	}

	private func secondaryAction(ui: inout UIState) -> InputReaction {
		ui.selectedUnit = .none
		return .none
	}

	private func squareAction(ui: inout UIState) -> InputReaction {
		guard ui.selectedUnit != .none,
			  canDisembark(unit: ui.selectedUnit, to: ui.cursor),
			  self[country].type == .human
		else { return .none }
		return .action(.disembark(ui.selectedUnit, ui.cursor))
	}

	private func triangleAction(ui: inout UIState) -> InputReaction {
		guard ui.selectedUnit != .none,
			  canResupply(unit: ui.selectedUnit),
			  self[country].type == .human
		else { return .none }

		defer { ui.selectedUnit = .none }
		return .action(.resupply(ui.selectedUnit))
	}

	private func prevUnit(ui: inout UIState) -> InputReaction {
		nextUnit(reversed: true, ui: &ui)
	}

	private func nextUnit(reversed: Bool = false, ui: inout UIState) -> InputReaction {
		let cnt = units.count
		var idx = ui.selectedUnit != .none ? ui.selectedUnit.index : (reversed ? cnt - 1 : 0)

		for _ in units.indices {
			idx += reversed ? -1 : 1
			let i = (cnt + idx) % cnt
			let u = units[i]

			if u.alive, !offMap(unit: i.uid), u.country == country, u.hasActions {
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
