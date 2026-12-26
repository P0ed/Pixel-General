import SpriteKit

enum Help {

	@MainActor
	static func menu(_ index: Int) -> Menu {
		let page = pages[index]
		let hasPrevious = index > 0
		let hasNext = index + 1 < pages.count

		func button(_ page: Int, icon: SKTexture, status: String) -> MenuButton {
			.init(icon, status, .page(page))
		}

		return Menu(
			text: "\(page.title)\n\n\(page.body)",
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
		("Keyboard", """
		Arrow keys          Move the cursor
		A / S               Confirm / Cancel
		D / F               Disembark / Resupply
		Q / W / E / R       Terrain / Country / Team / Supply map
		Tab / Shift-Tab     Select next / previous unit
		Z / X / C           Zoom  1× / 2× / 4×
		Esc / V             Open the menu or go back


		Gamepad

		D-pad               Move the cursor
		A / B               Confirm / Cancel
		X / Y               Disembark / Resupply
		Tap L / R shoulder  Previous / Next unit
		Hold L + D-pad      Pan the map
		Hold R + D-pad ↑/↓  Zoom in / out
		Hold R + A / B      Terrain / Country map
		Hold R + X / Y      Team / Supply map
		Menu                Open the menu or go back
		"""),
		("Objectives", """
		A team is eliminated when it loses its last city tile. The last team \
		standing wins. Scenarios can also end when their objective is met.

		• Players act in turn. A day passes once everyone has moved.
		• Each day you earn 24 prestige per city tile and 4 per
		  airfield you control.
		• Spend prestige at an owned, enemy-free settlement to buy
		  units. Cities sell ground units, airfields sell aircraft,
		  and ports sell auxiliary ships.
		• Use the shop's left-side Core/Aux button to choose what to
		  buy. Each player can field up to 16 core units and 48
		  units total.
		"""),
		("Movement and combat", """
		• Each unit has a limited move each turn. Roads and open
		  ground are fast; forests and hills are slow; mountains and
		  rivers cost almost everything — and mountains block
		  wheeled units.
		• Terrain also shields defenders. Sitting still lets ground
		  units entrench for an ever-growing defensive bonus.

		• Attack an enemy within range. Nearby friendly artillery
		  and anti-air add supporting fire, and a well-entrenched,
		  experienced defender can fire first (rugged defence) or
		  even force the attacker to retreat.
		• Aircraft flying into enemy anti-air range are interrupted
		  and fired upon — one shot per anti-air per turn, none
		  after it moves.
		• Damaging and killing enemies earns experience; on a kill a
		  unit may roll a new skill. Higher-level units hit harder
		  and defend better.
		"""),
		("Supply and capture", """
		• Keep units near supply trucks and your own settlements to
		  rearm, repair, and recover. Rough or enemy-held ground
		  throttles resupply.
		• Repairs cost prestige and experience as green replacements
		  dilute veterans.
		• Ships rearm and repair only while docked at a port they
		  own.

		• Hold an enemy city tile with a ground unit at the end of a
		  turn to capture it. A city can have up to three districts,
		  and each district is captured independently.
		• Ports, airfields, and surrounding tiles follow the nearest
		  city tile. Ties go to the first city tile in row-major map
		  order.
		"""),
		("Scenario map credits", """
		The regional maps simplify terrain, waterways and towns
		for play. Starting positions, roads and bases are designed
		for the game.

		© ESA WorldCover project 2021 / Contains modified
		Copernicus Sentinel data (2021) processed by ESA
		WorldCover consortium
		Zanaga et al. (2022), doi.org/10.5281/zenodo.7254221

		Settlements from GeoNames, www.geonames.org
		WorldCover and GeoNames data are under CC BY 4.0
		creativecommons.org/licenses/by/4.0/

		NOAA NCEI, ETOPO 2022, doi.org/10.25921/fd45-gt74
		Coasts and rivers from Natural Earth
		www.naturalearthdata.com
		"""),
	]
}
