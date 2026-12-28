import GFX
import FCOR
import Foundation

extension Unit {
	var summary: String {
		let s = stats
		return "\(owner.label) \(model.figure.rawValue)  HP \(hp)  Lv \(lvl)  \(facing)\(facingLocked ? " locked" : "")\n"
			+ "\(s.weapon) / \(s.armor)   ATK \(Int(s.atk)+Int(lvl))  DEF \(Int(s.def)+Int(lvl))  INI \(s.ini)  MOV \(s.mov)  RNG \(s.rng)"
	}
}

extension TACState {
	@MainActor func status(_ ui: borrowing UIState) -> Status {
		let id = ui.selectedUnit
		let target = uidAt(ui.cursor)
		let title = "Day \(day)   \(player.id.label) \(player.race)   Team \(player.team)   Prestige \(player.prestige) (+\(income))"
		if auto(ui: ui) { return Status(text: title + "   Auto") }
		if let p = preview(src: id, dst: target) {
			let damage = p.damage.formatted(.number.precision(.fractionLength(1)))
			let risk = (p.retaliation + p.supportDamage).formatted(.number.precision(.fractionLength(1)))
			let support = p.supporter == .none ? "" : " + support"
			return Status(text: "\(p.direction)  DEF \(p.facingModifier)  Weapon \(p.weaponModifier)  Melee \(p.meleePenalty)  First Strike \(Int(p.firstStrikeProbability*100))%\n"
				+ "Deal \(damage)  Take \(risk)\(support)  Retreat \(Int(p.retreatProbability*100))%")
		}
		if showsUnit(id) {
			let u = units[id]
			let orders = u.owner == player.id ? "   Move \(u.mp)  Attack \(u.ap)" : ""
			return Status(text: u.summary + orders)
		}
		if showsUnit(target) { return Status(text: units[target].summary) }
		let tile = map[ui.cursor]
		let label = tile.isRoad ? "road" : tile.isBridge ? "bridge" : String(describing: tile)
		return Status(text: title + "\n\(control[ui.cursor].label)  \(label)  DEF \(tile.defense)   Tab cycle   V menu")
	}
}
