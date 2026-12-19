import COR
import SpriteKit

@MainActor
extension Game {

	func resultsMenus(abandoned: Bool) -> [Menu] {
		let results = Menu(
			text: tac.statisticsText(for: hq.country, abandoned: abandoned),
			leftButtons: [
				.pop(icon: .HQ, status: "Continue to HQ"),
				.space,
				.space,
				.space,
			]
		)
		return [menu, results]
	}
}

extension TACState {

	func statisticsText(for country: Country, abandoned: Bool) -> String {
		let winner = abandoned ? nil : self.winner
		let title = if abandoned {
			"ABANDONED"
		} else if let winner {
			winner == country.team ? "VICTORY" : "DEFEAT"
		} else {
			"DRAW"
		}

		let columns = 60
		let labelWidth = 16
		let width = min(16, (columns - labelWidth) / players.count)
		let tableWidth = labelWidth + width * players.count
		func centered(_ text: String) -> String {
			String(repeating: " ", count: (columns - text.count) / 2) + text
		}

		func row(_ label: String, _ value: (Int) -> String) -> String {
			var line = label.padding(toLength: labelWidth, withPad: " ", startingAt: 0)
			for i in players.indices {
				let cell = value(i)
				line += String(repeating: " ", count: width - cell.count) + cell
			}
			return centered(line)
		}

		let rule = centered(String(repeating: "-", count: tableWidth))
		var lines = [
			centered(title), "",
			row("Country") { "\(players[$0].country)".uppercased() },
			row("Commander") { players[$0].type == .human ? "Human" : "AI" },
		]
		if !abandoned {
			lines.append(row("Result") { i in
				guard let winner else { return "Draw" }
				return players[i].country.team == winner ? "Won" : "Lost"
			})
		}
		lines += [
			rule, "",
			row("Units built") { String(statistics[$0].unitsBuilt) },
			row("Units killed") { String(statistics[$0].unitsKilled) },
			row("Units lost") { String(statistics[$0].unitsLost) },
			"",
			row("City tiles taken") { String(statistics[$0].cityTilesTaken) },
			"",
			row("Prestige earned") { String(statistics[$0].prestigeEarned) },
			row("Prestige spent") { String(statistics[$0].prestigeSpent) },
		]
		return lines.joined(separator: "\n")
	}
}
