public extension [Unit] {

	static func base(_ country: Country, lvl: UInt8 = 0, tier: UInt8 = 3) -> [Unit] {
		let shop = Shop(country: country, tier: tier)
		let units: [Unit?] = [
			shop.inf1,
			shop.inf1,
			shop.art1,
			shop.art2,

			shop.recon1,
			shop.ifv1,
			shop.tank2,
			shop.tank1,
		]

		return units.compactMap { u in u?.lvl(lvl + 1) }
	}

	static func aux(_ country: Country, tier: UInt8 = 3, lvl: UInt8 = 0) -> [Unit] {
		let shop = Shop(country: country, tier: tier)
		let units: [Unit?] = [
			shop.supply,
			shop.supply,
			shop.inf1,
			shop.inf1,

			shop.inf2,
			shop.inf2,
			shop.ifv1,
			shop.ifv2,

			shop.tank1,
			shop.tank2,
			shop.air1,
			shop.air2,

			shop.art1,
			shop.art2,
			shop.aa1,
			shop.aa2,
		]

		return units.compactMap { u in u?.aux.lvl(lvl) }
	}
}

extension Shop {

	private func unit(axis: UnitModel, allies: UnitModel, soviet: UnitModel) -> Unit? {
		switch country.team {
		case .axis: Unit(model: axis, country: country)
		case .allies: Unit(model: allies, country: country)
		case .soviet: Unit(model: soviet, country: country)
		case .none: nil
		}
	}

	var supply: Unit? {
		unit(axis: .manKat1, allies: .m35, soviet: .ural4320)
	}

	var inf1: Unit? {
		unit(axis: .jaeger, allies: .ranger, soviet: .militia)
	}

	var inf2: Unit? {
		unit(axis: .pioneers, allies: .combatEngineers, soviet: .motorRifles)
	}

	var inf3: Unit? {
		switch country.team {
		case .axis: Unit(model: .ksk, country: country).veteran
		case .allies: Unit(model: .delta, country: country).veteran
		case .soviet: Unit(model: .speznas, country: country)
		case .none: nil
		}
	}

	var inf4: Unit? {
		switch country.team {
		case .allies: Unit(model: .riflemen, country: country)
		case .soviet: Unit(model: .sappers, country: country)
		default: nil
		}
	}

	var fpv1: Unit? {
		unit(axis: .p1sun, allies: .alliedFPV, soviet: .sovietFPV)
	}

	var recon1: Unit? {
		switch country.team {
		case .axis: Unit(model: .fennek, country: country)
		case .allies: nil
		case .soviet: Unit(model: .brdm2, country: country)
		case .none: nil
		}
	}

	var ifv1: Unit? {
		switch country.team {
		case .axis: Unit(model: .marder, country: country)
		case .allies: Unit(model: .m113, country: country)
		case .soviet: Unit(model: .mtLb, country: country)
		case .none: nil
		}
	}

	var ifv2: Unit? {
		switch country.team {
		case .axis: Unit(model: .boxer, country: country)
		case .allies: Unit(model: .m2A2, country: country)
		case .soviet: Unit(model: .bmp, country: country)
		default: nil
		}
	}

	var ifv3: Unit? {
		switch country {
		case .nor: Unit(model: .strf90, country: country)
		case .ger: Unit(model: .kf41, country: country)
		case .ned, .ukr: Unit(model: .cv9035, country: country)
		default: nil
		}
	}

	var tank1: Unit? {
		switch country {
		default: switch country.team {
		case .axis: Unit(model: .leo1a5, country: country)
		case .allies: Unit(model: .m48, country: country)
		case .soviet: Unit(model: .t55, country: country)
		case .none: nil
		}
		}
	}

	var tank2: Unit? {
		switch country {
		default: switch country.team {
		case .axis: Unit(model: .leo2a4, country: country)
		case .allies: Unit(model: .m1A1, country: country)
		case .soviet: Unit(model: .t72, country: country)
		case .none: nil
		}
		}
	}

	var tank3: Unit? {
		switch country {
		case .nor: Unit(model: .strv122, country: country)
		case .pak: nil
		case .irn, .ind: nil
		default: switch country.team {
		case .axis: Unit(model: .leo2a7, country: country)
		case .allies: Unit(model: .m1A2, country: country)
		case .soviet: Unit(model: .t90m, country: country)
		case .none: nil
		}
		}
	}

	var tank4: Unit? {
		switch country {
		case .ger: Unit(model: .kf51, country: country)
		default: nil
		}
	}

	var art1: Unit? {
		unit(axis: .fh70, allies: .m777, soviet: .art105)
	}

	var art2: Unit? {
		unit(axis: .pzh, allies: .m109, soviet: .d20)
	}

	var art3: Unit? {
		switch country.team {
		case .axis: Unit(model: .mars, country: country)
		case .allies: Unit(model: .m147, country: country)
		case .soviet: Unit(model: .sp105, country: country)
		case .none: nil
		}
	}

	var art4: Unit? {
		switch country.team {
		case .axis: Unit(model: .rch155, country: country)
		case .allies: Unit(model: .m198, country: country)
		default: nil
		}
	}

	var air1: Unit? {
		switch country.team {
		case .axis: Unit(model: .skeldar, country: country)
		case .allies: Unit(model: .mh6, country: country)
		case .soviet: Unit(model: .mi8, country: country)
		case .none: nil
		}
	}

	var air2: Unit? {
		switch country.team {
		case .axis: Unit(model: .nh90, country: country)
		case .allies: Unit(model: .f16, country: country)
		case .soviet: Unit(model: .mi24, country: country)
		case .none: nil
		}
	}

	var air3: Unit? {
		switch country.team {
		case .axis: Unit(model: .gripen, country: country)
		case .allies: Unit(model: .f35, country: country)
		case .soviet: Unit(model: .mig29, country: country)
		case .none: nil
		}
	}

	var air4: Unit? {
		switch country.team {
		case .axis: Unit(model: .skeldarm, country: country)
		case .allies: Unit(model: .mq9, country: country)
		case .soviet: Unit(model: .orlan, country: country)
		case .none: nil
		}
	}

	var aa1: Unit? {
		unit(axis: .bofors, allies: .m167, soviet: .zu23)
	}

	var aa2: Unit? {
		switch country.team {
		case .axis: Unit(model: .lvkv90, country: country)
		case .soviet: Unit(model: .tunguska, country: country)
		case .allies: nil
		case .none: nil
		}
	}

	var aa3: Unit? {
		switch country.team {
		case .axis: Unit(model: .nasams, country: country)
		case .allies: Unit(model: .patriot, country: country)
		case .soviet: Unit(model: .neva, country: country)
		case .none: nil
		}
	}

	var aa4: Unit? {
		switch country.team {
		case .axis: nil
		case .allies: nil
		case .soviet: Unit(model: .s300, country: country)
		case .none: nil
		}
	}

	var nav1: Unit? {
		unit(axis: .karelDoorman, allies: .bobHope, soviet: .ropucha)
	}

	var nav2: Unit? {
		unit(axis: .type45, allies: .arleighBurke, soviet: .sovremenny)
	}

	var nav3: Unit? {
		unit(axis: .deZevenProvincien, allies: .ticonderoga, soviet: .slava)
	}
}
