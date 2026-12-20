public enum AI {

	/// Persistent, fixed-capacity state for the deterministic tactical
	/// heuristic. Strategic assignments are rebuilt when the acting country,
	/// turn, or roster membership changes; the visible tactical picture is
	/// refreshed before every action.
	public struct Plan: ~Copyable {
		public var turn: UInt32?
		public var country: Country = .none
		public var rosterSignature: UInt64 = 0
		public var stance: Stance = .balanced
		public var focusTarget: XY?
		public var actionsThisTurn: UInt16 = 0

		public var role: UnitStorage<Role> = .init(repeating: .idle)
		public var target: UnitStorage<XY> = .init(repeating: .zero)
		public var movePriority: UnitStorage<Int16> = .init(repeating: 0)
		public var order: UnitList = .init(tail: .none)
		public var skippedMoves = UnitSet()
		var cache: CoastCache?
		var coast: Coast?
		var passenger: UnitStorage<UID> = .init(repeating: .none)
		var rendezvous = UnitSet()

		public var roster: UnitList = .init(tail: .none)
		public var enemies: UnitList = .init(tail: .none)

		public var ownSettlements: CArray<128, XY> = .init(tail: .zero)
		public var alliedSettlements: CArray<128, XY> = .init(tail: .zero)
		public var enemySettlements: CArray<128, XY> = .init(tail: .zero)

		@frozen public enum Stance: UInt8 {
			case balanced
			case defendSurvival
			case attackSurvival

			/// Units at or below this HP retreat to a haven when the plan
			/// is built.
			var retreatHP: UInt8 {
				switch self {
				case .defendSurvival: 7
				case .balanced: 4
				case .attackSurvival: 3
				}
			}

			/// `criticalResupply` triggers at or below this HP — it tracks
			/// `retreatHP` from above so a unit refits before it must run.
			var resupplyHP: UInt8 {
				switch self {
				case .defendSurvival: 9
				case .balanced: 5
				case .attackSurvival: 4
				}
			}
		}

		@frozen public enum Role: UInt8 {
			case idle
			case retreat
			case defend
			case hunt
			case attack
			case support
		}

		public init() {}
	}

	public static var heuristic: (borrowing TACState) -> Action? {
		var plan = Plan()
		return { sim in sim.run(ai: &plan) }
	}
}

extension TACState {

	// MARK: - Entry point

	/// Returns one legal deterministic action without mutating the sim or its
	/// random stream. Action order is deliberately reactive: save a critical
	/// unit while it is still untouched, take the best shot on the whole board,
	/// handle transport, execute the highest-priority move, then buy only after
	/// deployment tiles have cleared.
	public func run(ai: inout AI.Plan) -> Action {
		let signature = refresh(&ai)
		let turnChanged = ai.turn != turn || ai.cache !== coastCache
		ai.cache = coastCache
		if turnChanged { ai.actionsThisTurn = 0 }
		if turnChanged || ai.rosterSignature != signature {
			buildPlan(&ai, signature: signature)
		}
		guard ai.actionsThisTurn < 256 else { return .end }
		ai.actionsThisTurn += 1

		if let action = criticalResupply(ai) { return action }
		if let action = bestAttack(ai) { return action }
		if let action = disembark(ai) { return action }
		if let action = embark(ai) { return action }
		if let action = bestMove(&ai) { return action }
		if let action = purchase(ai) { return action }
		return .end
	}

	// MARK: - Strategic plan

	/// Refresh all information that can change during a turn. Enemy entries are
	/// strictly visible; settlement control is public game state.
	private func refresh(_ ai: inout AI.Plan) -> UInt64 {
		let acting = country
		var signature: UInt64 = 0xcbf29ce484222325
		ai.roster.erase()
		ai.enemies.erase()
		ai.ownSettlements.erase()
		ai.alliedSettlements.erase()
		ai.enemySettlements.erase()

		units.forEachAlive { i, u in
			if u.country == acting {
				ai.roster.add(i.uid)
				let identity = UInt64(i)
					| UInt64(cargo[i].rawValue) << 32
					| UInt64(u.model.rawValue) << 8
					| UInt64(u.bits.intersection(.aux).rawValue) << 16
				signature = (signature ^ identity) &* 0x100000001b3
			} else if !offMap(unit: i.uid), isVisible(i.uid), u.country.team != acting.team {
				ai.enemies.add(i.uid)
			}
		}

		settlements.forEach { xy in
			let owner = control[xy]
			if owner == acting {
				ai.ownSettlements.add(xy)
			} else if owner.team == acting.team {
				ai.alliedSettlements.add(xy)
			} else {
				ai.enemySettlements.add(xy)
			}
		}
		return signature
	}
}
