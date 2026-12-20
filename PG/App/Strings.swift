import COR

extension Unit {

	func status(friendly: Bool = true, cargo: String? = nil) -> String {
		.make { s in
			if self[.leadership] { s += "[LDR]" }
			if self[.recon] { s += "[RCN]" }
			if self[.crit] { s += "[CRT]" }
			if self[.evasion] { s += "[EVA]" }
			if self[.regen] { s += "[REG]" }
			if self[.mountaineer] { s += "[MTN]" }
			if self[.mhtn] { s += "[+++]" }
			if self[.diag] { s += "[×××]" }
			if !s.isEmpty { s += "\n" }

			s += .padding(8, [
				"SA: \(softAtk)",
				"HA: \(hardAtk)",
				"AA: \(airAtk)",
				"NA: \(navAtk)",
				"GD: \(groundDef)",
				"AD: \(airDef)",
				"INI: \(ini)",
				"MOV: \(mov)",
				"RNG: \(rng)",
			])
			s += "\n"
			s += .padding(32, [
				"\(self[.aux] ? "☆" : "★") \(typeDescription) \(cargo.map { "[\($0)]"} ?? "")",
				.padding(11, [
					!friendly ? "" : .padding(5, [
						 canMove ? "MOV" : "",
						 canAttack ? "ATK" : "",
					]),
					!friendly ? "" : "AMMO: \(ammo)",
					.padding(10, [
						"LVL: \(lvl).\(subLvl)",
						"ENT: \(entDef)",
					]),
				]),
			])
		}
	}
}

extension String {

	mutating func pad(to length: Int) {
		let dlen = length - count
		if dlen > 0 {
			self += .init(repeating: " ", count: dlen)
		}
	}

	static func padding<let cnt: Int>(_ pad: Int, _ strings: [cnt of String]) -> String {
		.make { str in
			var padding = 0

			strings.forEach { s in
				str += s
				padding += pad
				str.pad(to: padding)
			}
		}
	}
}

extension Unit {

	var typeDescription: String { model.presentation.name }
}
