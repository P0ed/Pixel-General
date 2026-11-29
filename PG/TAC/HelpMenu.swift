import SpriteKit

extension MenuItem {

	static var help: MenuItem {
		.push(icon: .help, status: "Help") { Help.menu(0) }
	}
}

private enum Help {

	@MainActor
	static func menu(_ index: Int) -> Menu {
		let page = pages[index]
		let hasPrevious = index > 0
		let hasNext = index + 1 < pages.count

		func button(_ page: Int, icon: SKTexture, status: String) -> MenuItem {
			.init(icon: icon, status: .init(text: status)) { stack, _ in
				stack[stack.count - 1] = menu(page)
			}
		}

		return Menu(
			display: .text("\(page.title) · \(index + 1)/\(pages.count)\n\n\(page.body)"),
			leftButtons: [
				.back,
				.space,
				.space,
				.space,
			],
			rightButtons: [
				hasPrevious ? button(index - 1, icon: .arrowUp, status: "Previous page") : .space,
				.space,
				.space,
				hasNext ? button(index + 1, icon: .arrowDown, status: "Next page") : .space,
			]
		)
	}

	static let pages: [(title: String, body: String)] = [
		("Pixel General — a turn-based wargame", """
		A Panzer-General-inspired game of operational combat. Purchase units \
		with prestige, maneuver them across a 64×64 tactical grid, and capture \
		city districts to control territory and earn income.

		Units are real modern platforms — infantry, artillery, anti-air, recon, \
		IFVs, tanks, helicopters and jets — each with its own stats, terrain \
		behavior and counters. In battle they gain experience, earn skills on \
		kills, and can be resupplied, repaired and re-equipped.

		Build a roster of veterans in HQ and take them into custom scenarios. \
		Play against the AI or share a device with other players. Auto-battle \
		uses the AI's tactics.

		Made by Konstantin Sukharev
		poed@me.com
		"""),
		("Controls · Keyboard", """
		Arrow keys          Move the cursor
		A / Space / Return  Confirm — select, move, attack
		S / Delete          Cancel — deselect, go back
		Q                   Disembark
		W                   Resupply
		] / Tab             Select next unit
		[ / Shift-Tab       Select previous unit
		Esc                 Open the menu or go back
		Option + Q          Open Help from HQ or the tactical menu
		Z / X / C           Zoom  1× / 2× / 4×
		1 / 2               Terrain / Country-Team map
		3 / 4               Supply / Defense map
		"""),
		("Controls · Gamepad", """
		D-pad               Move the cursor
		A / B               Confirm / Cancel
		X / Y               Disembark / Resupply
		Tap L / R shoulder  Previous / Next unit
		Hold L + D-pad      Pan the map
		Hold R + D-pad ↑/↓  Zoom in / out
		Hold R + A / B      Terrain / Country-Team map
		Hold R + X / Y      Supply / Defense map
		Menu                Open the menu or go back
		Hold L + X          Open Help from HQ or the tactical menu
		"""),
		("Controls · Headquarters and pointer", """
		Abandon a scenario from the tactical menu to bring survivors and \
		prestige back to HQ. Select an empty slot to buy a unit, or select \
		a unit to move, swap, upgrade, or sell it. The upper-right button \
		starts scenario setup. Back closes HQ so you can view the map. \
		Press Menu or click the cursor tile to reopen HQ.

		Click               Select / act on a tile or menu item
		Scroll              Pan the map
		"""),
		("Game Rules · Objectives and economy", """
		A team is eliminated when it loses its last city tile. The last team \
		standing wins. Scenarios can also end when their objective is met.

		• Players act in turn. A day passes once everyone has moved.
		• Each day you earn 24 prestige per city tile and 4 per airfield
		  you control.
		• Spend prestige at an owned, enemy-free settlement to buy units.
		  Cities sell ground units, airfields sell aircraft, and ports sell
		  auxiliary ships.
		• Use the shop's left-side Core/Aux button to choose what to buy.
		  Each player can field up to 16 core units and 48 units total.
		"""),
		("Game Rules · Movement and combat", """
		• Each unit has a limited move each turn. Roads and open ground are
		  fast; forests and hills are slow; mountains and rivers cost almost
		  everything — and mountains block wheeled units.
		• Terrain also shields defenders. Sitting still lets ground units
		  entrench for an ever-growing defensive bonus.

		• Attack an enemy within range. Nearby friendly artillery and anti-air
		  add supporting fire, and a well-entrenched, experienced defender can
		  fire first (rugged defence) or even force the attacker to retreat.
		• Aircraft flying into enemy anti-air range are interrupted and
		  fired upon — one shot per anti-air per turn, none after it moves.
		• Damaging and killing enemies earns experience; on a kill a unit may
		  roll a new skill. Higher-level units hit harder and defend better.
		"""),
		("Game Rules · Supply and capture", """
		• Keep units near supply trucks and your own settlements to rearm,
		  repair, and recover. Rough or enemy-held ground throttles resupply.
		• Repairs cost prestige and experience as green replacements dilute
		  veterans.
		• Ships rearm and repair only while docked at a port they own.

		• Hold an enemy city tile with a ground unit at the end of a turn
		  to capture it. A city can have up to three districts, and each
		  district is captured independently.
		• Ports, airfields, and surrounding tiles follow the nearest city tile.
		  Ties go to the first city tile in row-major map order.
		"""),
	]
}
