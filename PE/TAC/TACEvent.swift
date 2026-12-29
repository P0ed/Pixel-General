import SpriteKit
import CORE
import GFX
import SFX

private let tileScale = CGFloat(Canvas.fantasy.scale)

extension TacticalNodes {
	func finish(_ event: Event, _ state: borrowing TACState) {
		switch event {
		case .spawn(let id): addUnit(id, state)
		case .move(let id, let path), .retreat(let id, let path):
			let end = path[path.count - 1]
			units[id]?.position = state.map.point(at: end)
			units[id]?.zPosition = map.zPosition(at: end)
		case .face(let id, let facing):
			let unit = state.units[id]
			units[id]?.orient(unit.model, facing, team: state.team(unit.owner))
		case .fire(_, let id, _, let hp):
			if hp == 0 { removeUnit(id) } else { units[id]?.update(hp: hp) }
		case .update(let id):
			if state.units[id].alive { units[id]?.update(hp: state.units[id].hp) }
			else { removeUnit(id) }
		case .firstStrike, .support: break
		case .end: scene?.showResults()
		}
	}

	func process(_ event: Event, _ state: borrowing TACState) async {
		defer { finish(event, state) }
		guard settings.animationSpeed != 3 else { return }
		switch event {
		case .firstStrike(let xy):
			if state.isVisibleToHuman(xy) {
				sounds.play(.ruggedDefence)
				await announce("First Strike", at: state.map.point(at: xy))
			}
		case .support(let id):
			if state.showsUnit(id) { await announce("Support", at: state.map.point(at: state.position[id])) }
		case .move(let id, let path), .retreat(let id, let path):
			guard let node = units[id], path.contains({ state.isVisibleToHuman($0) }) else { return }
			if case .retreat = event, state.isVisibleToHuman(path[0]) {
				await announce("Retreat", at: state.map.point(at: path[0]))
			}
			sounds.play(.footsteps)
			let scale = settings.animationScale
			for i in 1..<path.count {
				let xy = path[i], prev = path[i-1]
				node.zPosition = max(map.zPosition(at: prev), map.zPosition(at: xy))
				node.isHidden = !state.isVisibleToHuman(prev)
				if case .move = event {
					let unit = state.units[id]
					let facing = unit.facing.toward(xy - prev)
					node.orient(unit.model, facing, team: state.team(unit.owner))
				}
				let destination = state.map.point(at: xy)
				let duration = (destination - node.position).length / (400 * tileScale) * scale
				await node.run(.move(to: destination, duration: duration))
				node.isHidden = !state.isVisibleToHuman(xy)
			}
		case .fire(let src, let dst, let damage, _):
			guard let attacker = units[src], let victim = units[dst], !attacker.isHidden || !victim.isHidden else { return }
			let origin = attacker.position + CGPoint(x: 0, y: 26 * tileScale)
			let end = victim.position + CGPoint(x: 0, y: 23 * tileScale)
			let scale = settings.animationScale
			let weapon = state.units[src].stats.weapon
			if !attacker.isHidden && !victim.isHidden {
				if let shot = weapon.shot {
					await projectile(shot, from: origin, to: end, scale: scale)
				} else {
					let delta = (end - origin) * 0.22
					await attacker.run(.sequence([
						.moveBy(x: delta.x, y: delta.y, duration: 0.09 * scale),
						.moveBy(x: -delta.x, y: -delta.y, duration: 0.08 * scale)
					]))
				}
			}
			guard !victim.isHidden else { return }
			sounds.play(.click)
			await victim.body?.run(.sequence([
				.colorize(with: .white, colorBlendFactor: 0.95, duration: 0.03 * scale),
				.colorize(withColorBlendFactor: 0, duration: 0.15 * scale)
			]))
			await announce(damage == 0 ? "Miss" : "-\(damage)", at: victim.position)
		default: break
		}
	}

	private func announce(_ message: String, at point: CGPoint) async {
		let text = PixelTextNode()
		text.text = message
		text.anchorPoint = CGPoint(x: 0.5, y: 0)
		text.position = point + CGPoint(x: 0, y: CGSize.tile.height)
		text.zPosition = 200
		sprites.addChild(text)
		await text.run(.moveBy(x: 0, y: 12, duration: 0.39 * settings.animationScale))
		text.removeFromParent()
	}

	private func projectile(_ shot: Shot, from origin: CGPoint, to end: CGPoint, scale: Double) async {
		let node = SKNode()
		node.setScale(tileScale)
		node.position = origin
		node.zPosition = 190
		node.zRotation = atan2(end.y-origin.y, end.x-origin.x)
		switch shot {
		case .dart:
			node.addChild(SKSpriteNode(color: .black, size: CGSize(width: 14, height: 2)))
		case .orb(let color):
			node.addChild(SKSpriteNode(color: color, size: CGSize(width: 8, height: 8)))
			for i in 1...4 {
				let particle = SKSpriteNode(color: i % 2 == 0 ? .white : color, size: CGSize(width: 5-i, height: 5-i))
				particle.position = CGPoint(x: -5*i, y: i%2 == 0 ? 3 : -3)
				node.addChild(particle)
			}
		case .bolt:
			for i in 0..<5 {
				let spark = SKSpriteNode(color: i % 2 == 0 ? .white : .lightningSpark, size: CGSize(width: 7, height: 2.5))
				spark.position = CGPoint(x: -2.5 - 5.0 * CGFloat(i), y: 0)
				spark.zRotation = i % 2 == 0 ? CGFloat.pi / 4 : -CGFloat.pi / 4
				node.addChild(spark)
			}
		}
		sprites.addChild(node)
		await node.run(.move(to: end, duration: (end - origin).length * scale / (520 * tileScale)))
		node.removeFromParent()
	}
}

private enum Shot {
	case dart, orb(SKColor), bolt
}

private extension Weapon {
	var shot: Shot? {
		switch self {
		case .arrow, .javelin: .dart
		case .fire: .orb(.orange)
		case .wind: .orb(.cyan)
		case .water: .orb(.waterOrb)
		case .lightning: .bolt
		default: nil
		}
	}
}
