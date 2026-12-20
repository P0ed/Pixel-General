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

extension ShopTests {
	@Test(arguments: Country.playable)
	func catalog(_ country: Country) {
		let families: [[UnitModel]]
		let base: [UnitModel]
		let aux: [UnitModel]
		switch country.team {
		case .axis:
			families = [
				[.jaeger, .pioneers, .ksk],
				[.fennek, .marder, .boxer, country == .nor ? .strf90 : country == .ger ? .kf41 : .cv9035],
				[.leo1a5, .leo2a4, country == .nor ? .strv122 : .leo2a7] + (country == .ger ? [.kf51] : []),
				[.fh70, .pzh, .rch155], [.bofors, .lvkv90, .nasams], [.skeldar, .nh90, .gripen, .skeldarm],
				[.manKat1], [.mars], [.p1sun],
			]
			base = [.jaeger, .jaeger, .fh70, .pzh, .fennek, .marder, .leo2a4, .leo1a5]
			aux = [.manKat1, .manKat1, .jaeger, .jaeger, .pioneers, .pioneers, .marder, .boxer,
			       .leo1a5, .leo2a4, .skeldar, .nh90, .fh70, .pzh, .bofors, .lvkv90]
		case .allies:
			families = [
				[.ranger, .combatEngineers, .delta, .riflemen], [.m113, .m2A2],
				[.m48, .m1A1] + (country == .pak ? [] : [.m1A2]),
				[.m777, .m109, .m198], [.m167, .patriot], [.mh6, .f16, .f35, .mq9],
				[.m35], [.m147], [.alliedFPV],
			]
			base = [.ranger, .ranger, .m777, .m109, .m113, .m1A1, .m48]
			aux = [.m35, .m35, .ranger, .ranger, .combatEngineers, .combatEngineers, .m113, .m2A2,
			       .m48, .m1A1, .mh6, .f16, .m777, .m109, .m167]
		case .soviet:
			families = [
				[.militia, .motorRifles, .speznas, .sappers], [.brdm2, .mtLb, .bmp],
				[.t55, .t72] + ([.irn, .ind].contains(country) ? [] : [.t90m]),
				[.art105, .d20], [.zu23, .tunguska, .neva, .s300], [.mi8, .mi24, .mig29, .orlan],
				[.ural4320], [.sp105], [.sovietFPV],
			]
			base = [.militia, .militia, .art105, .d20, .brdm2, .mtLb, .t72, .t55]
			aux = [.ural4320, .ural4320, .militia, .militia, .motorRifles, .motorRifles, .mtLb, .bmp,
			       .t55, .t72, .mi8, .mi24, .art105, .d20, .zu23, .tunguska]
		case .none: return
		}
		let shop = Shop(country: country)
		let units = shop.units
		#expect(Set(units.map(\.model)) == Set(families.joined()))
		for air in [true, false] {
			#expect(Shop(country: country, air: air).units == units.filter { $0.isAir == air })
		}
		for unit in units {
			let family = families.first { $0.contains(unit.model) }!
			#expect(shop.upgrades(for: unit).map(\.model) == family.filter { $0 != unit.model })
			#expect(unit.lvl == ([.ksk, .delta].contains(unit.model) ? 2 : 0))
		}
		#expect([Unit].base(country).map(\.model) == base)
		#expect([Unit].aux(country).map(\.model) == aux)
		#expect([Unit].base(country, lvl: 2).allSatisfy { $0.lvl == 3 && !$0[.aux] })
		#expect([Unit].aux(country, lvl: 2).allSatisfy { $0.lvl == 2 && $0[.aux] })
	}

	@Test func reducersValidateModel() {
		var hq = HQState.new(country: .ned)
		hq.reduce(.purchase(.m35, slot: 15))
		#expect(hq.units[15] == .empty)
		hq.reduce(.purchase(.ksk, slot: 15))
		#expect(hq.units[15].model == .ksk)
		#expect(hq.units[15].lvl == 2)
		var sim = TACState.xs
		for model in [UnitModel.m35, .skeldar, .type45, .none] {
			let events = sim.reduce(.purchase(model, at: .zero))
			#expect(events.isEmpty)
		}
	}
}
