import Testing
import CORE
import SpriteKit
import GFX
@testable import PE

@MainActor
@Suite(.serialized)
struct PETests {
	@Test func setup() throws {
		var controller = MenuController(finished: true)
		controller.open(.scenario)
		#expect(controller.draft.valid)
		#expect(controller.draft.players[0].race == .human && controller.draft.players[0].type == .human)
		#expect(controller.draft.players[1].race == .elf && controller.draft.players[1].type == .ai)
		_ = controller.navigate(.direction(.right), count: 16)
		_ = controller.perform(.edit)
		#expect(!controller.draft.valid)
		#expect(controller.perform(.start) == .none)
		_ = controller.perform(.edit)
		_ = controller.perform(.page)
		_ = controller.perform(.edit)
		#expect(controller.draft.players[1].prestige == 1820)
	}

	@Test func setupRaceCycling() {
		var controller = MenuController(finished: true)
		controller.open(.scenario)
		#expect(controller.draft.players[2].race == .orc && !controller.draft.players[2].alive)
		#expect(controller.draft.players[3].race == .troll && !controller.draft.players[3].alive)
		_ = controller.navigate(.direction(.down), count: 16)
		for race in [Race.elf, .orc, .troll, .human] {
			_ = controller.perform(.edit)
			#expect(controller.draft.players[0].race == race)
		}
		_ = controller.navigate(.direction(.right), count: 16)
		_ = controller.perform(.edit)
		#expect(controller.draft.players[1].race == .orc)
		_ = controller.navigate(.direction(.right), count: 16)
		_ = controller.perform(.edit)
		#expect(controller.draft.players[2].race == .orc)
	}

	@Test func selectionRotationAndVision() {
		let scenario = Scenario(players: [
			.init(id: .one, race: .human, type: .human), .init(id: .two, race: .human, type: .human)
		], seed: 851)
		var sim = Game(tac: scenario.makeSim())
		var ui = UIState()
		_ = sim.tac.apply(.target(.next), ui: &ui)
		let id = ui.selectedUnit
		#expect(id == 0.uid)
		let expected = sim.tac.units[id].facing.clockwise
		guard case .action(let rotation) = sim.tac.apply(.action(.c), ui: &ui) else {
			Issue.record("Missing rotation")
			return
		}
		#expect(rotation == .face(id, expected))
		_ = sim.reduce(rotation, ui: &ui)
		#expect(sim.tac.units[id].facing == expected)
		let destination = ui.selectable!.firstMap { $0 }!
		_ = sim.reduce(.move(id, destination), ui: &ui)
		#expect(ui.selectedUnit == id && ui.cursor == destination)
		for action in InputAction.all {
			let reaction = sim.tac.apply(.action(action, modifiers: .right), ui: &ui)
			if case .none = reaction {} else { Issue.record("Menu shortcut triggered a battle action") }
			#expect(ui.selectedUnit == id && ui.cursor == destination)
		}
		_ = sim.tac.apply(.action(.b), ui: &ui)
		#expect(ui.selectedUnit == .none && ui.selectable == nil)
		#expect(sim.tac.visibleToHuman == sim.tac.vision[0])
		_ = sim.reduce(.end, ui: &ui)
		#expect(sim.tac.visibleToHuman == sim.tac.vision[1] && sim.tac.visibleToHuman != sim.tac.vision[0])
	}

	@Test func presentation() {
		#expect(CGSize.tile == CGSize(width: 128, height: 64))
		#expect(CGSize.tile3D == CGSize(width: 128, height: 128))
		#expect(SKTexture.cursor.size() == CGSize.tile3D)
		#expect(XY(1,0).point == CGPoint(x: 64, y: -32))
		#expect(XY(0,1).point == CGPoint(x: 64, y: 32))
		for model in UnitModel.allCases {
			#expect(String(describing: model.figure) == String(describing: model))
			let unit = CORE.Unit(model: model, owner: .three)
			let node = unit.sprite(team: .blue)
			#expect(node.body?.colorBlendFactor == 0)
			#expect(node.body?.texture === SKTexture.figure(model, unit.facing, team: .blue))
			#expect(node.body?.texture !== SKTexture.figure(model, unit.facing, team: .green))
			#expect(node.body?.size == CGSize.tile3D)
			#expect(node.body?.anchorPoint == CGPoint(x: 0.5, y: 0.25))
			#expect(node.childNode(withName: "heading") == nil)
			#expect(node.childNode(withName: "hp") != nil)
			for facing in Facing.allCases {
				node.orient(model, facing, team: .blue)
				#expect(node.body?.texture === SKTexture.figure(model, facing, team: .blue))
				let direction = facing.turn.apply(V3(1,0,0))
				#expect(Float(facing.step.x) == direction.x && Float(facing.step.y) == -direction.y)
			}
		}
	}

	@Test func completeBattleAndRestart() throws {
		let suite = "p0.pe.tests.\(UUID().uuidString)"
		let store = try #require(UserDefaults(suiteName: suite))
		let previous = defaultsStore
		let oldSettings = settings
		defaultsStore = store
		defer {
			game.tac = .empty
			settings = oldSettings
			defaultsStore = previous
			store.removePersistentDomain(forName: suite)
		}
		settings.animationSpeed = 3
		settings.soundLevel = 0
		let window = SKView(frame: CGRect(x: 0, y: 0, width: 800, height: 480))
		let scene = TACScene(size: window.bounds.size)
		window.presentScene(scene)
		scene.nextSeed = { 851 }
		let camera = try #require(scene.camera)
		let menu = try #require(scene.baseNodes?.menu)
		let nodes = try #require(scene.nodes)
		for index in 0..<4 {
			for button in [menu.left[index], menu.right[index]] {
				#expect(!button.isHidden)
				#expect(!button.children.contains { $0 is PixelTextNode })
			}
		}
		#expect(nodes.map.rows.contains { !$0.isHidden } && nodes.map.cursor.isHidden)
		#expect(camera.position == XY(16, 16).point)
		scene.apply(.action(.a))
		scene.apply(.tile(XY(2,0)))
		scene.apply(.action(.a))
		scene.apply(.tile(XY(3,0)))
		scene.apply(.action(.a))
		for seat in [2,3] {
			scene.apply(.tile(XY(8+seat,0)))
			scene.apply(.action(.a))
			scene.apply(.action(.a))
		}
		scene.apply(.action(.c, modifiers: .right))
		scene.apply(.action(.d))
		#expect(game.tac.players.count == 4 && game.tac.aliveTeams.nonzeroBitCount == 2)
		let races = game.tac.players.map { _, p in p.race }
		#expect(races == [.human, .elf, .orc, .troll])
		#expect(game.tac.units.count == 64 && scene.menuState == nil)
		let snapshot = encode(game.tac)
		scene.apply(.menu)
		scene.apply(.action(.c, modifiers: .right))
		#expect(nodes.map.rows.contains { !$0.isHidden } && nodes.map.cursor.isHidden)
		#expect(camera.position == XY(16, 16).point)
		scene.apply(.action(.b))
		scene.apply(.action(.a))
		let restored = encode(game.tac) == snapshot
		#expect(restored)
		scene.apply(.menu)
		scene.apply(.action(.d))
		for frame in 0..<1000 {
			if game.tac.isFinished { break }
			scene.update(Double(frame)/60)
		}
		#expect(game.tac.winner != nil && game.tac.isFinished)
		#expect(scene.menuState?.text.contains("wins") == true)
		let records = Array(game.tac.statistics)
		#expect(records.contains { $0.unitsBuilt > 0 } && records.contains { $0.cityTilesTaken > 0 })
		scene.apply(.action(.a))
		scene.apply(.action(.d))
		#expect(game.tac.players.count == 2 && game.tac.turn == 0 && !game.tac.isFinished)
		#expect(scene.camera === camera && window.scene === scene)
		#expect(store.occupied(0) && store.occupied(1))
		window.presentScene(nil)
	}
}

extension PETests {
	@Test func attackMoveRotate() {
		let from = XY(9,9), target = XY(10,9), to = XY(8,9)
		var map = BattleMap<Terrain>(zero: .field)
		map[from] = .city
		map[target] = .city
		var sim = Game(tac: TACState(map: map, players: Scenario().players,
			cities: [(from,.one), (target,.two)],
			units: [.init(model: .knight, owner: .one), .init(model: .warden, owner: .two)]))
		var ui = UIState()
		_ = sim.tac.apply(.tile(from), ui: &ui)
		guard case .action(.attack(let src,let dst)) = sim.tac.apply(.tile(target), ui: &ui) else {
			Issue.record("Expected an attack")
			return
		}
		_ = sim.reduce(.attack(src,dst), ui: &ui)
		if case .action = sim.tac.apply(.action(.c), ui: &ui) { Issue.record("Locked rotation") }
		guard case .action(let move) = sim.tac.apply(.tile(to), ui: &ui) else {
			Issue.record("Missing move after attack")
			return
		}
		_ = sim.reduce(move, ui: &ui)
		#expect(ui.selectedUnit == src && ui.cursor == to && !sim.tac.units[src].hasActions)
		guard case .action(let rotate) = sim.tac.apply(.action(.c), ui: &ui) else {
			Issue.record("Missing rotation at destination")
			return
		}
		#expect(rotate == .face(src,.north))
	}
}
