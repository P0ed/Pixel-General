import Foundation
import Testing
@testable import COR

struct ScenarioMapTests {
	private static let regions = [
		"Mariupol", "Crimean Peninsula", "Kyiv", "East Germany", "Belarus", "Kursk", "Rostov-on-Don", "Moscow",
	]

	private let countries: [Country] = [.ger, .rus]
	private var setup: Scenario {
		Scenario(
			players: countries.map { Player(country: $0, type: .ai) },
			units: countries.flatMap { [COR.Unit].base($0) + .aux($0) }
		)
	}

	@Test(arguments: regions)
	func regionalDeployment(_ name: String) throws {
		let map = try #require(ScenarioMap.bundled.first { $0.name == name })
		let decoded = try ScenarioMap(text: map.text)
		#expect(decoded.text == map.text)
		#expect(decoded.starts == map.starts)
		#expect(map.starts[0].manhattanDistance(to: map.starts[1]) >= 32)

		var scenario = setup
		let expected = snapshot(scenario, on: map)
		scenario.mapType = .island
		scenario.seed = 987
		scenario.symmetry = true
		scenario.cityLevel = 3
		scenario.spawns[0] = XY(3, 0)
		let replay = snapshot(scenario, on: decoded)
		#expect(expected == replay)
	}

	private struct Snapshot: Equatable {
		let control: [Country]
		let units: [COR.Unit]
		let positions: [XY]
	}

	private func snapshot(_ scenario: Scenario, on map: ScenarioMap) -> Snapshot {
		let sim = scenario.makeSim(on: map)
		return checkDeployment(sim, on: map)
	}

	private func checkDeployment(_ sim: borrowing TACState, on map: ScenarioMap) -> Snapshot {
		let terrain = map.terrain
		let sameTerrain = sim.map.indices.allSatisfy { sim.map[$0] == terrain[$0] }
		#expect(sameTerrain)

		for (seat, home) in map.starts.enumerated() {
			let country = countries[seat]
			#expect(sim.map[home] == .city)
			#expect(sim.control[home] == country)
			#expect(sim.unitAt(home)?.country == country)
			let airfield = home.n4.contains { sim.map[$0] == .airfield && sim.control[$0] == country }
			#expect(airfield)
			let bases = sim.map.indices.count { sim.map[$0] == .airfield && sim.control[$0] == country }
			#expect(bases == 3)
		}
		#expect(sim.units.count == setup.units.count)
		for i in sim.units.indices {
			let unit = sim.units[i]
			let tile = sim.position[i]
			#expect(sim.unitsMap[tile] == i.uid)
			#expect(terrain[tile].moveCost(unit) < 0x10, "\(map.name) \(tile) \(unit.model)")
			#expect(!unit.isNaval)
		}
		return Snapshot(
			control: sim.map.indices.map { sim.control[$0] },
			units: sim.units.map { _, unit in unit },
			positions: sim.units.indices.map { sim.position[$0] }
		)
	}

	@Test(arguments: regions)
	func regionalBattle(_ name: String) throws {
		let map = try #require(ScenarioMap.bundled.first { $0.name == name })
		let data = play(map)
		resume(data)
	}

	private func play(_ map: ScenarioMap) -> Data {
		var sim = setup.makeSim(on: map)
		var plan = AI.Plan()
		for _ in 0..<1028 {
			if sim.turn == 4 { break }
			let action = sim.run(ai: &plan)
			let events = sim.reduce(action)
			#expect(action == .end || !events.isEmpty, "\(map.name) \(action)")
		}
		#expect(sim.turn == 4)
		#expect(sim.aliveTeams.nonzeroBitCount == 2)
		return encode(sim)
	}

	private func resume(_ data: Data) {
		guard var restored: TACState = decode(data) else {
			Issue.record("Could not reload battle")
			return
		}
		let unchanged = encode(restored) == data
		#expect(unchanged)
		var fresh = AI.Plan()
		let action = restored.run(ai: &fresh)
		let events = restored.reduce(action)
		#expect(action == .end || !events.isEmpty)
	}

	private var sample: ScenarioMap.Draft {
		var draft = ScenarioMap.Draft(name: "Crossing")
		for x in 3...12 { draft[XY(x, 6)] = .road }
		draft[XY(3, 6)] = .first
		draft[XY(12, 6)] = .second
		draft[XY(3, 5)] = .airfield
		draft[XY(12, 5)] = .airfield
		draft[XY(7, 6)] = .bridgeWE
		draft[XY(7, 5)] = .river
		draft[XY(7, 7)] = .river
		return draft
	}

	@Test func nearbyPortDoesNotOverrideStartInSameQuadrant() throws {
		var draft = sample
		draft[XY(2, 6)] = .port
		draft[XY(1, 6)] = .sea
		let map = try ScenarioMap(draft)
		let sim = setup.makeSim(on: map)
		#expect(sim.control[map.starts[0]] == .ger)
		#expect(sim.control[map.starts[1]] == .rus)
		#expect(sim.control[XY(2, 6)] == .ger)
	}

	@Test func editedMap() throws {
		var draft = sample
		draft.paint(.first, at: XY(4, 6))
		draft.paint(.airfield, at: XY(4, 5))
		draft.paint(.road, at: XY(9, 7))
		draft.paint(.mountain, at: XY(0, 63))
		let map = try ScenarioMap(draft)
		#expect(map.starts == [XY(4, 6), XY(12, 6)])
		#expect(map.draft[XY(3, 6)] == .city)
		#expect(map.text.hasPrefix("Crossing\n^"))
		let reopened = try ScenarioMap(text: map.text.replacingOccurrences(of: "\n", with: "\r\n"))
		let terrain = reopened.terrain
		#expect(terrain[XY(9, 6)] == .roadTS)
		#expect(terrain[XY(7, 6)] == .bridgeWE)
	}

	@Test func malformedMaps() throws {
		let text = try ScenarioMap(sample).text
		for bad in [String(text.dropLast(2)), text + "\n", text.replacingOccurrences(of: ".", with: "!"),
					text.replacingOccurrences(of: "Crossing", with: " ")] {
			#expect(throws: ScenarioMap.Invalid.self) { try ScenarioMap(text: bad) }
		}
		for (xy, tile) in [
			(XY(3, 6), ScenarioMap.Tile.city), (XY(1, 1), .second), (XY(3, 5), .field),
			(XY(8, 6), .field), (XY(10, 6), .field), (XY(7, 6), .bridgeSN),
			(XY(7, 7), .field), (XY(1, 1), .port), (XY(62, 62), .city),
		] {
			var draft = sample
			draft[xy] = tile
			#expect(throws: ScenarioMap.Invalid.self) { try ScenarioMap(draft) }
		}
		var draft = sample
		for x in 4..<12 { draft[XY(x, 6)] = .city }
		#expect(throws: ScenarioMap.Invalid.self) { try ScenarioMap(draft) }
		draft = sample
		for i in 0..<124 { draft[XY(i % 64, i / 64)] = .airfield }
		_ = try ScenarioMap(draft)
		draft[XY(0, 2)] = .airfield
		#expect(throws: ScenarioMap.Invalid.self) { try ScenarioMap(draft) }
	}
}
