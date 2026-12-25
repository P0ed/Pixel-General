import Testing
@testable import COR

struct ShopTests {

	@Test(arguments: Country.playable)
	func catalog(country: Country) {
		let ground: [(UnitModel, UInt16)]
		let air: [(UnitModel, UInt16)]
		let navy: [UnitModel]
		let families: [[UnitModel]]
		switch country.team {
		case .axis:
			let ifv: UnitModel = country == .nor ? .strf90 : country == .ger ? .kf41 : .cv9035
			let tank: UnitModel = country == .nor ? .strv122 : .leo2a7
			let extra: [(UnitModel, UInt16)] = country == .ger ? [(.kf51, 560)] : []
			ground = [
				(.manKat1, 80), (.jaeger, 120), (.pioneers, 220), (.ksk, 270), (.p1sun, 270),
				(.fennek, 170), (.marder, 240), (.boxer, 315), (ifv, ifv == .kf41 ? 410 : 390),
				(.leo1a5, 270), (.leo2a4, 390), (tank, 470),
			] + extra + [
				(.fh70, 150), (.pzh, 330), (.mars, 470), (.rch155, 390),
				(.bofors, 193), (.lvkv90, 399), (.nasams, 312),
			]
			air = [(.skeldar, 240), (.nh90, 300), (.gripen, 510), (.skeldarm, 270)]
			navy = [.karelDoorman, .type45, .deZevenProvincien]
			families = [
				[.jaeger, .pioneers, .ksk], [.fennek, .marder, .boxer, ifv],
				[.leo1a5, .leo2a4, tank] + extra.map(\.0),
				[.fh70, .pzh, .rch155], [.bofors, .lvkv90, .nasams],
			]
		case .allies:
			let extra: [(UnitModel, UInt16)] = country == .pak ? [] : [(.m1A2, 399)]
			ground = [
				(.m35, 80), (.ranger, 150), (.combatEngineers, 220), (.delta, 330),
				(.riflemen, 120), (.alliedFPV, 249), (.m113, 240), (.m2A2, 390),
				(.m48, 270), (.m1A1, 330),
			] + extra + [
				(.m777, 220), (.m109, 330), (.m147, 470), (.m198, 150), (.m167, 193), (.patriot, 330),
			]
			air = [(.mh6, 375), (.f16, 499), (.f35, 599), (.mq9, 330)]
			navy = [.bobHope, .arleighBurke, .ticonderoga]
			families = [
				[.ranger, .combatEngineers, .delta, .riflemen], [.m113, .m2A2],
				[.m48, .m1A1] + extra.map(\.0), [.m777, .m109, .m198], [.m167, .patriot],
			]
		case .soviet:
			let extra: [(UnitModel, UInt16)] = [.irn, .ind].contains(country) ? [] : [(.t90m, 339)]
			ground = [
				(.ural4320, 80), (.militia, 40), (.motorRifles, 120), (.speznas, 180),
				(.sappers, 220), (.sovietFPV, 249), (.brdm2, 149), (.mtLb, 150), (.bmp, 176),
				(.t55, 172), (.t72, 272),
			] + extra + [
				(.art105, 114), (.d20, 150), (.sp105, 193),
				(.zu23, 193), (.tunguska, 240), (.neva, 180), (.s300, 270),
			]
			air = [(.mi8, 205), (.mi24, 305), (.mig29, 392), (.orlan, 104)]
			navy = [.ropucha, .sovremenny, .slava]
			families = [
				[.militia, .motorRifles, .speznas, .sappers], [.brdm2, .mtLb, .bmp],
				[.t55, .t72] + extra.map(\.0), [.art105, .d20], [.zu23, .tunguska, .neva, .s300],
			]
		case .none: return
		}

		let shop = Shop(country: country)
		let units = shop.units
		let ships = shop.navalUnits
		#expect(units.map(\.model) == (ground + air).map(\.0))
		#expect(units.map(\.stats.cost) == (ground + air).map(\.1))
		#expect(Shop(country: country, air: false).units.map(\.model) == ground.map(\.0))
		#expect(Shop(country: country, air: true).units.map(\.model) == air.map(\.0))
		#expect(ships.map(\.model) == navy)
		#expect(ships.map(\.stats.cost) == [270, 560, 910])
		let groups = families + [air.map(\.0)]
		for unit in units + ships {
			#expect(unit.fullAmmo)
			#expect(unit.lvl == ([.ksk, .delta].contains(unit.model) ? 2 : 0))
			let family = groups.first { $0.contains(unit.model) } ?? []
			let targets = family.filter { $0 != unit.model }
			#expect(shop.upgrades(for: unit).map(\.model) == targets)
		}
		for tier: UInt8 in [0, 1] {
			let limited = Shop(country: country, tier: tier)
			#expect(limited.units == units.filter { $0.tier <= tier })
			#expect(limited.navalUnits == ships.filter { $0.tier <= tier })
			for unit in units {
				#expect(limited.upgrades(for: unit) == shop.upgrades(for: unit).filter { $0.tier <= tier })
			}
		}
	}

	@Test(arguments: Country.playable)
	func startingRosters(country: Country) {
		let base: [UnitModel]
		let aux: [UnitModel]
		let fleet: [UnitModel]
		switch country.team {
		case .axis:
			base = [.jaeger, .jaeger, .fh70, .pzh, .fennek, .marder, .leo2a4, .leo1a5]
			aux = [.manKat1, .manKat1, .jaeger, .jaeger, .pioneers, .pioneers, .marder, .boxer,
			       .leo1a5, .leo2a4, .skeldar, .nh90, .fh70, .pzh, .bofors, .lvkv90]
			fleet = [.deZevenProvincien, .deZevenProvincien, .type45, .type45,
			         .karelDoorman, .karelDoorman, .karelDoorman, .karelDoorman]
		case .allies:
			base = [.ranger, .ranger, .m777, .m109, .m113, .m1A1, .m48]
			aux = [.m35, .m35, .ranger, .ranger, .combatEngineers, .combatEngineers, .m113, .m2A2,
			       .m48, .m1A1, .mh6, .f16, .m777, .m109, .m167]
			fleet = [.ticonderoga, .ticonderoga, .arleighBurke, .arleighBurke,
			         .bobHope, .bobHope, .bobHope, .bobHope]
		case .soviet:
			base = [.militia, .militia, .art105, .d20, .brdm2, .mtLb, .t72, .t55]
			aux = [.ural4320, .ural4320, .militia, .militia, .motorRifles, .motorRifles, .mtLb, .bmp,
			       .t55, .t72, .mi8, .mi24, .art105, .d20, .zu23, .tunguska]
			fleet = [.slava, .slava, .sovremenny, .sovremenny, .ropucha, .ropucha, .ropucha, .ropucha]
		case .none: return
		}
		let core = [Unit].base(country, lvl: 2, tier: 0)
		let support = [Unit].aux(country, tier: 0, lvl: 2)
		let player = Player(country: country, baseLevel: 2)
		let ships = Scenario(players: [player], units: [], mapType: .island).startingUnits
		#expect(core.map(\.model) == base)
		#expect(support.map(\.model) == aux)
		#expect(ships.map(\.model) == fleet)
		#expect(core.allSatisfy { $0.country == country && $0.lvl == 3 && !$0[.aux] })
		#expect((support + ships).allSatisfy { $0.country == country && $0.lvl == 2 && $0[.aux] })
	}

	@Test func emptyCountry() {
		let shop = Shop(country: .none)
		#expect(shop.units.isEmpty)
		#expect(shop.navalUnits.isEmpty)
		#expect([Unit].base(.none).isEmpty)
		#expect([Unit].aux(.none).isEmpty)
	}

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
