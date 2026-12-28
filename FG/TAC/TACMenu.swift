import GFX
import SpriteKit
import FCOR

extension MenuController {
	func menu(ui: borrowing UIState) -> Menu? {
		guard let entry = current else { return nil }
		let cursor = entry.cursor
		let selected = ui.selectedUnit
		let xy = ui.cursor
		let automatic = game.tac.auto(ui: ui)
		var menu: Menu
		switch entry.screen {
		case .main:
			menu = Menu(leftButtons: [.space, .space, .space, .space], rightButtons: [
				.init(.battleFlag, "New skirmish", .open(.scenario)), .load, .prefs, .help
			])
			menu.titleScreen = true
		case .scenario:
			let second = entry.page == 1
			let density = [20, 26, 40, 54][draft.cityLevel]
			let map = draft.symmetric ? "Symmetric" : "Random"
			menu = Menu(count: 16, item: { index in
				let seat = index % 4
				let player = draft.players[seat]
				let field = entry.page * 4 + index / 4
				let label: String
				let icon: SKTexture
				if !player.alive && field != 0 {
					label = "Off"
					icon = .clear
				} else {
					switch field {
					case 0:
						label = player.id.label + (player.alive ? " active" : " off")
						icon = player.alive ? .number(UInt8(seat))! : .plus
					case 1:
						label = String(describing: player.race)
						icon = .figure(player.race.models[0], .east, team: player.team)
					case 2:
						label = "Team \(player.team)"
						icon = .number(player.team.rawValue)!
					case 3:
						label = player.type == .human ? "Player" : "AI"
						icon = player.type == .human ? .human : .AI
					case 4:
						label = "\(player.prestige) prestige"
						icon = .prestige1
					case 5:
						label = "\(Int(player.incomeMultiplier)*100/8)% income"
						icon = .prestige2
					case 6:
						label = "Level \(player.baseLevel)"
						icon = .number(player.baseLevel)!
					default:
						let corner = draft.spawns[seat]
						label = corner.map { ($0.y == 0 ? "S" : "N") + ($0.x == 0 ? "W" : "E") } ?? "Random"
						icon = corner == nil ? .rnd : .foldedMap
					}
				}
				let hint = draft.valid ? "F start" : "Need two active teams"
				return .init(icon: icon, label: label, status: "\(player.id.label)  \(hint)   A edit   S \(second ? "players" : "economy / spawn")\nD slot \(slot+1)   W \(density) districts   E \(map)")
			}, leftButtons: [
				.back, .init(.foldedMap, "Districts \(density)", .density),
				.init(.symmetry, draft.players.count(where: { $0.alive }) == 3 ? "Symmetry unavailable for three players" : "Toggle symmetry", .symmetry, highlighted: draft.symmetric), .help
			], rightButtons: [
				.init(.edit, "Edit", .edit), .init(second ? .arrowLeft : .arrowRight, "Setup page", .page),
				.init(.number(UInt8(slot))!, "Save slot \(slot + 1)", .slot),
				.init(.battleFlag, draft.valid ? "Start" : "Need two active teams", draft.valid ? .start : .none, highlighted: draft.valid)
			])
		case .confirmStart:
			menu = Menu(text: "Replace the saved battle in slot \(slot + 1)?\n\nA  Start     Q  Back",
				rightButtons: [.init(.confirm, "Replace", .start), .space, .space, .space])
		case .load:
			menu = Menu(count: 4, item: { i in
				let occupied = defaultsStore.occupied(i)
				return .init(icon: .number(UInt8(i))!, label: occupied ? "Slot \(i+1)" : "Empty", status: occupied ? "A  Load slot \(i+1)" : "Empty slot")
			}, rightButtons: [.init(.loadGame, "Load", .load(cursor)), .space, .space, .space])
		case .battle:
			let canIssue = !automatic
			let autoText = ui.autoBattle ? "Stop auto-battle" : "Auto-battle"
			menu = Menu(text: """
				Day \(game.tac.day)   \(game.tac.player.id.label)   Prestige \(game.tac.player.prestige)

				A    \(canIssue ? "End turn" : "Automatic turn")
				S    \(canIssue ? "Recruit, rotate or rest" : "Watching battle")
				D    Statistics
				F    \(autoText)

				Q    Resume
				W    Settings
				E    Save and return to main menu
				R    Abandon
				""", leftButtons: [
					.back, .prefs, .init(.loadGame, "Save and return", .main),
					.init(.exitGame, "Abandon", .open(.confirmAbandon))
				], rightButtons: [
					.init(.endTurn, "End turn", canIssue ? .tactical(.end) : .none),
					.init(.unitRoster, "Orders", canIssue ? .open(.orders) : .none),
					.init(.chess, "Statistics", .open(.statistics)),
					.init(.AI, autoText, .auto, highlighted: ui.autoBattle)
				])
		case .orders:
			let shop = !game.tac.shopUnits(at: xy).isEmpty
			let rotate = game.tac.canFace(selected)
			let heal = game.tac.replacements(for: selected)
			let next = rotate ? game.tac.units[selected].facing.clockwise : .east
			let rest = heal.map { "Rest +\($0.hp) HP for \($0.cost) prestige" } ?? "Rest unavailable"
			menu = Menu(text: "Orders\n\nA   \(shop ? "Recruit" : "Select an empty, safe city to recruit")\nS   \(rotate ? "Face \(next)" : "Rotation unavailable")\nD   \(rest)\nF   Help",
				rightButtons: [
					.init(.plus, "Recruit", shop ? .open(.recruit(xy)) : .none),
					.init(.restart, "Rotate", rotate ? .tactical(.face(selected, next)) : .none),
					.init(.prestige1, rest, heal == nil ? .none : .tactical(.rest(selected))), .help
				])
		case .recruit(let tile):
			let offers = game.tac.shopUnits(at: tile)
			var buy = MenuCommand.none
			if offers.indices.contains(cursor), offers[cursor].stats.cost <= game.tac.player.prestige {
				buy = .tactical(.purchase(offers[cursor].model, at: tile))
			}
			menu = Menu(count: offers.count, item: { i in
				let u = offers[i]
				return .init(icon: .figure(u.model, .east, team: game.tac.player.team), label: "\(u.model.figure.rawValue) \(u.stats.cost)",
					status: "\(u.summary)\nPrestige \(game.tac.player.prestige)   Cost \(u.stats.cost)   A recruit")
			}, rightButtons: [.init(.plus, "Recruit", buy), .space, .space, .space])
		case .statistics, .results:
			let title = game.tac.winner.map { "Team \($0) wins!" } ?? (game.tac.isFinished ? "Battle abandoned" : "Statistics")
			var text = "\(title)    Day \(game.tac.day)\n\n"
			for i in game.tac.players.indices {
				let p = game.tac.players[i], s = game.tac.statistics[i]
				text += "\(p.id.label)  \(p.race)  Team \(p.team)   \(p.alive ? "" : "Eliminated")\n"
				text += "Built \(s.unitsBuilt)  Kills \(s.unitsKilled)  Lost \(s.unitsLost)  Captures \(s.cityTilesTaken)\n"
				text += "Prestige earned \(s.prestigeEarned)   Spent \(s.prestigeSpent)\n\n"
			}
			if case .results = entry.screen {
				menu = Menu(text: text + "A  New skirmish     Q  Main menu",
					rightButtons: [.init(.battleFlag, "New skirmish", .open(.scenario)), .space, .space, .space])
			} else { menu = Menu(text: text) }
		case .confirmAbandon:
			menu = Menu(text: "Abandon this battle?\n\nA  Abandon    Q  Back",
				rightButtons: [.init(.confirm, "Abandon", .tactical(.abandon)), .space, .space, .space])
		case .settings:
			let speed = ["Normal", "Fast", "Faster", "Instant"][Int(settings.animationSpeed)]
			menu = Menu(text: "Settings\n\nA  Volume \(settings.soundLevel) / 2\nS  Speed  \(speed)\n\nQ  Back", rightButtons: [
				.init(.sound(settings.soundLevel), "Volume", .sound),
				.init(.toggle4(settings.animationSpeed), "Animation speed", .speed), .space, .space,
			])
		case .help:
			menu = Menu(text: """
				PIXEL FANTASY

				Hold every city district to win. Occupy a district
				at turn end to take it. Select a safe empty city
				to recruit. Allies share vision and victory.

				Arrows move   Alt + arrows pan   Z X C zoom
				Tab / Shift-Tab cycle units   V menu
				A select, move or attack   S cancel
				D rotate   F rest before moving or attacking
				Q terrain   W owner   E team   R facing

				Move and strike in either order. Attacking locks
				facing until you move. Hit the red rear to avoid
				retaliation. Orange flanks weaken it. Green fronts
				can strike first. Keep bows and Headhunters behind
				your line to support allies. Engaged bows must
				withdraw to shoot at distant enemies.

				Pan with two fingers.
				In menus Q W E R operate the left buttons
				and A S D F the right buttons. Escape goes back.
				""")
		}
		menu.cursor = cursor
		return menu
	}
}
