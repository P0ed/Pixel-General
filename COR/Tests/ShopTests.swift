import Testing
@testable import COR

struct ShopTests {

	@Test func teamsHaveDistinctModels() {
		var owners: [UnitModel: Team] = [:]
		for country in Country.playable {
			let shop = Shop(country: country)
			let offers = shop.units + shop.navalUnits
			let models = Set(offers.map(\.model))
			#expect(models.count == offers.count)
			for unit in offers {
				#expect(unit.country == country)
				#expect(unit.stats.cost > 0)
				#expect(owners[unit.model, default: country.team] == country.team)
				owners[unit.model] = country.team
			}
			for unit in [Unit].base(country) + [Unit].aux(country) {
				#expect(models.contains(unit.model))
			}
		}
	}

	@Test(arguments: Country.playable)
	func teamEquipment(country: Country) throws {
		let shop = Shop(country: country)
		let units = shop.units
		#expect(units.count { $0.type == .supply } == 1)
		#expect(units.contains { $0.type == .inf && $0[.engineer] })
		#expect(units.contains { $0.type == .inf && $0[.noRetaliation] })
		#expect(units.contains { $0.type == .art && $0.rng == 3 })
		#expect(units.contains { $0.type == .aa })

		let navy = shop.navalUnits
		#expect(navy.map(\.type) == [.cargo, .destroyer, .cruiser])
		let escort = try #require(navy.first { $0.type == .destroyer })
		let scenario = Scenario(players: [Player(country: country)], units: [escort.aux], mapType: .island)
		let fleet = scenario.startingUnits
		#expect(fleet.count == 8)
		for ship in navy {
			#expect(fleet.count { $0.model == ship.model } == (ship.type == .cargo ? 4 : 2))
		}
	}

	@Test(arguments: Country.allCases)
	func rch155Availability(country: Country) throws {
		let shop = Shop(country: country, air: false)
		let offers = shop.units.filter { $0.model == .rch155 }
		guard country.team == .axis else {
			#expect(offers.isEmpty)
			return
		}

		#expect(offers.count == 1)
		let unit = try #require(offers.first)
		#expect(unit.country == country)
		#expect(unit.type == .wheelArt)
		#expect(unit.fullAmmo)
		#expect(!Shop(country: country, tier: 1).units.contains { $0.model == .rch155 })
		#expect(!Shop(country: country, air: true).units.contains { $0.model == .rch155 })
		#expect(shop.upgrades(for: Unit(model: .pzh, country: country)).contains { $0.model == .rch155 })
	}
}
