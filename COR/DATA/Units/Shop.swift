public struct Shop {
	let country: Country
	let tier: UInt8
	let air: Bool?

	public init(country: Country, tier: UInt8 = 2, air: Bool? = nil) {
		self.country = country
		self.air = air
		self.tier = tier
	}

	enum Slot: CaseIterable {
		case supply, inf1, inf2, inf3, inf4, drone
		case recon, ifv1, ifv2, ifv3, tank1, tank2, tank3, tank4
		case art1, art2, art3, art4, aa1, aa2, aa3, aa4
		case air1, air2, air3, air4, cargo, destroyer, cruiser

		enum Family { case infantry, armor, tank, artillery, aa, air }

		var family: Family? {
			switch self {
			case .inf1, .inf2, .inf3, .inf4: .infantry
			case .recon, .ifv1, .ifv2, .ifv3: .armor
			case .tank1, .tank2, .tank3, .tank4: .tank
			case .art1, .art2, .art4: .artillery
			case .aa1, .aa2, .aa3, .aa4: .aa
			case .air1, .air2, .air3, .air4: .air
			case .supply, .drone, .art3, .cargo, .destroyer, .cruiser: nil
			}
		}

		func model(for country: Country) -> UnitModel? {
			func team(_ axis: UnitModel?, _ allies: UnitModel?, _ soviet: UnitModel?) -> UnitModel? {
				switch country.team {
				case .axis: axis
				case .allies: allies
				case .soviet: soviet
				case .none: nil
				}
			}
			switch self {
			case .supply: return team(.manKat1, .m35, .ural4320)
			case .inf1: return team(.jaeger, .ranger, .militia)
			case .inf2: return team(.pioneers, .combatEngineers, .motorRifles)
			case .inf3: return team(.ksk, .delta, .speznas)
			case .inf4: return team(nil, .riflemen, .sappers)
			case .drone: return team(.p1sun, .alliedFPV, .sovietFPV)
			case .recon: return team(.fennek, nil, .brdm2)
			case .ifv1: return team(.marder, .m113, .mtLb)
			case .ifv2: return team(.boxer, .m2A2, .bmp)
			case .ifv3:
				if country == .nor { return .strf90 }
				if country == .ger { return .kf41 }
				return team(.cv9035, nil, nil)
			case .tank1: return team(.leo1a5, .m48, .t55)
			case .tank2: return team(.leo2a4, .m1A1, .t72)
			case .tank3:
				if country == .nor { return .strv122 }
				if country == .pak || country == .irn || country == .ind { return nil }
				return team(.leo2a7, .m1A2, .t90m)
			case .tank4: return country == .ger ? .kf51 : nil
			case .art1: return team(.fh70, .m777, .art105)
			case .art2: return team(.pzh, .m109, .d20)
			case .art3: return team(.mars, .m147, .sp105)
			case .art4: return team(.rch155, .m198, nil)
			case .aa1: return team(.bofors, .m167, .zu23)
			case .aa2: return team(.lvkv90, nil, .tunguska)
			case .aa3: return team(.nasams, .patriot, .neva)
			case .aa4: return team(nil, nil, .s300)
			case .air1: return team(.skeldar, .mh6, .mi8)
			case .air2: return team(.nh90, .f16, .mi24)
			case .air3: return team(.gripen, .f35, .mig29)
			case .air4: return team(.skeldarm, .mq9, .orlan)
			case .cargo: return team(.karelDoorman, .bobHope, .ropucha)
			case .destroyer: return team(.type45, .arleighBurke, .sovremenny)
			case .cruiser: return team(.deZevenProvincien, .ticonderoga, .slava)
			}
		}
	}

	func template(_ slot: Slot) -> Unit? {
		guard let model = slot.model(for: country) else { return nil }
		let unit = Unit(model: model, country: country)
		return model == .ksk || model == .delta ? unit.veteran : unit
	}

	private func offer(_ slot: Slot) -> Unit? {
		guard var unit = template(slot), unit.tier <= tier, air == nil || air == unit.isAir else { return nil }
		unit.ammo = unit.maxAmmo
		return unit
	}

	public var units: [Unit] { offers(naval: false) }
	var navalUnits: [Unit] { offers(naval: true) }

	private func offers(naval: Bool) -> [Unit] {
		Slot.allCases.compactMap { slot in
			guard let unit = offer(slot), unit.isNaval == naval else { return nil }
			return unit
		}
	}

	public func upgrades(for unit: Unit) -> [Unit] {
		guard let family = Slot.allCases.first(where: { $0.model(for: country) == unit.model })?.family
		else { return [] }

		return Slot.allCases.compactMap { slot in
			guard slot.family == family, let target = offer(slot), target.model != unit.model else { return nil }
			return target
		}
	}

	var startingFleet: [UnitModel] {
		[Slot.cruiser, .cruiser, .destroyer, .destroyer, .cargo, .cargo, .cargo, .cargo]
			.compactMap { $0.model(for: country) }
	}
}

public extension [Unit] {
	static func base(_ country: Country, lvl: UInt8 = 0, tier: UInt8 = 3) -> [Unit] {
		let slots: [Shop.Slot] = [.inf1, .inf1, .art1, .art2, .recon, .ifv1, .tank2, .tank1]
		let shop = Shop(country: country, tier: tier)
		return slots.compactMap { shop.template($0)?.lvl(lvl + 1) }
	}

	static func aux(_ country: Country, tier: UInt8 = 3, lvl: UInt8 = 0) -> [Unit] {
		let slots: [Shop.Slot] = [
			.supply, .supply, .inf1, .inf1, .inf2, .inf2, .ifv1, .ifv2,
			.tank1, .tank2, .air1, .air2, .art1, .art2, .aa1, .aa2,
		]
		let shop = Shop(country: country, tier: tier)
		return slots.compactMap { shop.template($0)?.aux.lvl(lvl) }
	}
}
