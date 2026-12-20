import Testing
@testable import COR

struct ShopTests {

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
