import Darwin

public enum Sound: Int, CaseIterable, Sendable {
	case click
	case boomS, boomM, boomL
	case ruggedDefence
	case footsteps, wheels, tracks, flyby, wake

	public static let sampleRate = 24_000.0

	public func samples() -> [Float] {
		var mix = Mix()
		var rumble = Noise(cutoff: 320)
		var grit = Noise(cutoff: 3_800)

		switch self {
		case .click:
			mix.add(0, 0.045) { t in
				let tick = tone(1_200 * t) + 0.55 * tone(1_980 * t)
				return (0.32 * tick + 0.2 * grit.next()) * exp(-130 * t)
			}

		case .boomS: mix.explosion(duration: 0.26, pitch: 150)
		case .boomM: mix.explosion(duration: 0.55, pitch: 86)
		case .boomL: mix.explosion(duration: 1.1, pitch: 52)

		case .ruggedDefence:
			for (start, pitch) in [(0.0, 710.0), (0.11, 460.0)] {
				mix.add(start, 0.23) { t in
					let clang = tone(pitch * t) + 0.6 * tone(2.73 * pitch * t)
					return 0.42 * clang * exp(-23 * t) + grit.next() * exp(-80 * t)
				}
			}

		case .footsteps:
			for (start, pitch) in [(0.0, 108.0), (0.17, 94.0), (0.36, 104.0), (0.53, 89.0)] {
				mix.add(start, 0.16) { t in
					let heel = tone(pitch * t + 0.75 * (1 - exp(-80 * t)))
					return (0.56 * heel + 0.6 * rumble.next()) * exp(-36 * t)
				}
				mix.add(start + 0.026, 0.12, attack: 0.012) { t in
					0.27 * grit.next() * exp(-24 * t)
				}
			}

		case .wheels:
			mix.add(0, 0.68, attack: 0.055, release: 0.2) { t in
				let phase = 68 * t + 76 * t * t
				let rev = tone(phase) + 0.63 * tone(2 * phase) + 0.38 * tone(3 * phase)
				let road = 0.19 * rumble.next() + 0.09 * grit.next()
				return 0.25 * rev + road
			}

		case .tracks:
			mix.add(0, 0.74, attack: 0.025, release: 0.13) { t in
				let diesel = 0.26 * tone(61 * t) + 0.17 * tone(122 * t) + 0.42 * rumble.next()
				return diesel * (0.75 + 0.25 * tone(15 * t))
			}
			for i in 0 ..< 10 {
				let pitch = i.isMultiple(of: 2) ? 427.0 : 336.0
				mix.add(Double(i) / 15, 0.1) { t in
					let link = tone(pitch * t) + 0.6 * tone(2.35 * pitch * t)
					return (0.34 * link + 0.65 * grit.next()) * exp(-58 * t)
				}
			}

		case .flyby:
			mix.add(0, 0.83, attack: 0.16, release: 0.32) { t in
				let distance = (t - 0.34) * 6
				let turbine = tone(1_180 * t - 420 * t * t)
				let rush = 0.52 * rumble.next() + 0.31 * grit.next()
				return (rush + 0.11 * turbine) / (1 + distance * distance)
			}

		case .wake:
			mix.add(0, 0.88, attack: 0.08, release: 0.31) { t in
				let propeller = (0.2 * tone(72 * t) + 0.32 * rumble.next()) * (1 + 0.4 * tone(9 * t))
				let surf = grit.next() * (0.2 + 0.12 * tone(2.7 * t))
				return propeller + surf
			}
			for (start, pitch) in [(0.08, 380.0), (0.135, 625.0), (0.4, 475.0), (0.48, 340.0)] {
				mix.add(start, 0.095) { t in
					0.21 * tone(pitch * t + 2_500 * t * t) * exp(-40 * t)
				}
			}
		}

		return mix.frames.map { Float(0.75 * tanh($0)) }
	}
}

private func tone(_ cycles: Double) -> Double {
	sin(2 * .pi * cycles)
}

private struct Mix {
	var frames: [Double] = []

	mutating func explosion(duration: Double, pitch: Double) {
		var rumble = Noise(cutoff: 4 * pitch)
		var grit = Noise(cutoff: 3_800)
		add(0, duration) { t in
			let thump = tone(pitch * t + 2.4 * (1 - exp(-55 * t)))
			let crack = grit.next() * exp(-46 * t)
			let blast = 0.95 * rumble.next() + 0.58 * thump * exp(-8 * t)
			return crack + blast * exp(-4 * t / duration)
		}
	}

	mutating func add(
		_ start: Double, _ duration: Double,
		attack: Double = 0.002, release: Double = 0.012,
		sample: (Double) -> Double
	) {
		let rate = Sound.sampleRate
		let offset = Int(start * rate)
		let count = Int(duration * rate)
		if offset + count > frames.count {
			frames.append(contentsOf: repeatElement(0, count: offset + count - frames.count))
		}
		for i in 0 ..< count {
			let t = Double(i) / rate
			let remaining = Double(count - 1 - i) / rate
			frames[offset + i] += sample(t) * min(1, t / attack, remaining / release)
		}
	}
}

private struct Noise {
	private var seed: UInt32 = 0xC0FFEE
	private var value = 0.0
	private let alpha: Double
	private let gain: Double

	init(cutoff: Double) {
		alpha = 1 - exp(-2 * .pi * cutoff / Sound.sampleRate)
		gain = sqrt((2 - alpha) / alpha)
	}

	mutating func next() -> Double {
		seed = seed &* 1_664_525 &+ 1_013_904_223
		let white = Double(Int32(bitPattern: seed)) / 2_147_483_648
		value += alpha * (white - value)
		return value * gain
	}
}
