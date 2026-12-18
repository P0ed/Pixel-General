import Darwin

public enum Sound: Int, CaseIterable, Sendable {
	case click
	case boomS, boomM, boomL
	case ruggedDefence
	case footsteps, wheels, tracks, flyby, wake

	public static let sampleRate = 24_000.0

	public func samples() -> [Float] {
		var mix = Mix()
		var rumble = Noise(cutoff: 265)
		var grind = Noise(cutoff: 1_150)
		var grit = Noise(cutoff: 5_800)

		switch self {
		case .click:
			mix.strike(0, pitch: 965, level: 0.32, duration: 0.043)
			mix.strike(0.009, pitch: 1_630, level: 0.17, duration: 0.026)
			return mix.render(decay: 0.06, wet: 0.04)

		case .boomS:
			mix.explosion(duration: 0.26, pitch: 146, level: 0.85)
			mix.strike(0.014, pitch: 862, level: 0.42, duration: 0.095)
			return mix.render(decay: 0.18, wet: 0.07)
		case .boomM:
			mix.explosion(duration: 0.55, pitch: 82)
			return mix.render(decay: 0.30, wet: 0.095)
		case .boomL:
			mix.explosion(duration: 1.1, pitch: 49)
			mix.add(0.118, 0.54, attack: 0.015) { t in
				(0.62 * rumble.next() + 0.29 * grind.next()) * exp(-9 * t)
			}
			mix.strike(0.163, pitch: 233, level: 0.37, duration: 0.32)
			return mix.render(decay: 0.50, wet: 0.12)

		case .ruggedDefence:
			mix.strike(0, pitch: 538, level: 0.7, duration: 0.19)
			mix.strike(0.006, pitch: 1_164, level: 0.47, duration: 0.16)
			mix.add(0.012, 0.11, attack: 0.034, release: 0.04) { t in
				(0.24 * grind.next() + 0.19 * grit.next()) * (1 + 0.37 * tone(93 * t))
			}
			mix.strike(0.107, pitch: 319, level: 0.81, duration: 0.23)
			mix.strike(0.11, pitch: 934, level: 0.54, duration: 0.215)
			mix.add(0.104, 0.14) { t in
				(0.7 * rumble.next() + 0.58 * grind.next()) * exp(-35 * t)
			}
			return mix.render(decay: 0.22, wet: 0.085)

		case .footsteps:
			let steps = [(0.0, 112.0, 1.0), (0.176, 93, 0.78), (0.36, 104, 0.95), (0.531, 87, 0.82)]
			for (start, pitch, level) in steps {
				mix.add(start, 0.15, attack: 0.007) { t in
					let heel = tone(pitch * t + 0.6 * (1 - exp(-90 * t)))
					return level * (0.53 * heel + 0.81 * rumble.next() + 0.2 * grind.next()) * exp(-31 * t)
				}
				mix.add(start + 0.024, 0.13, attack: 0.009) { t in
					let crunch = 0.24 * grit.next() + 0.34 * grind.next()
					return level * crunch * (0.8 + 0.55 * tone(pitch * t)) * exp(-19 * t)
				}
				mix.strike(start + 0.062, pitch: pitch * 10, level: 0.12, duration: 0.075)
			}
			return mix.render(decay: 0.10, wet: 0.045)

		case .wheels:
			mix.add(0, 0.68, attack: 0.04, release: 0.18) { t in
				let shift = max(0, t - 0.39)
				let phase = 52 * t + 57 * t * t - 28 * shift + 0.06 * tone(7 * t)
				let road = 0.17 * grind.next() + 0.085 * grit.next()
				let load = 1 - 0.63 * exp(-45 * abs(t - 0.39))
				return load * diesel(phase, rumble.next()) + road
			}
			mix.strike(0.386, pitch: 251, level: 0.28, duration: 0.09)
			return mix.render(decay: 0.12, wet: 0.05)

		case .tracks:
			mix.add(0, 0.74, attack: 0.024, release: 0.14) { t in
				let phase = 54 * t + 8 * t * t + 0.042 * tone(6 * t)
				let engine = diesel(phase, rumble.next()) + 0.23 * grind.next()
				return engine * (0.97 + 0.24 * tone(phase / 4))
			}
			let links = [0.0, 0.076, 0.147, 0.222, 0.29, 0.355, 0.423, 0.487, 0.548, 0.61, 0.671]
			for (i, start) in links.enumerated() {
				let accent = i.isMultiple(of: 2)
				mix.strike(start, pitch: accent ? 392 : 561, level: accent ? 0.46 : 0.29, duration: 0.105)
				mix.strike(start + 0.017, pitch: accent ? 991 : 1_183, level: 0.17, duration: 0.065)
				mix.add(start + 0.013, 0.064, attack: 0.009) { t in
					(0.27 * grind.next() + 0.16 * grit.next()) * exp(-28 * t)
				}
			}
			return mix.render(decay: 0.16, wet: 0.06)

		case .flyby:
			mix.add(0, 0.83, attack: 0.15, release: 0.29) { t in
				let distance = hypot(1, (t - 0.36) * 7)
				let blades = 104 * (t - 0.032 * distance)
				let engine = tone(blades) + 0.61 * tone(2 * blades) + 0.36 * tone(4.5 * blades)
				let air = 0.47 * rumble.next() + 0.3 * grind.next() + 0.16 * grit.next()
				return (0.26 * engine + air * (1 + 0.38 * tone(blades))) / distance
			}
			return mix.render(decay: 0.20, wet: 0.055)

		case .wake:
			mix.add(0, 0.88, attack: 0.09, release: 0.32) { t in
				let shaft = 8.6 * t + 0.03 * tone(2.4 * t)
				let propeller = 0.21 * tone(7 * shaft) + 0.13 * tone(14 * shaft) + 0.43 * rumble.next()
				let foam = 0.19 * grind.next() + 0.18 * grit.next()
				return propeller * (1 + 0.4 * tone(shaft)) + foam * (0.84 + 0.56 * tone(2.7 * t))
			}
			for start in [0.074, 0.156, 0.419, 0.46, 0.561] {
				mix.add(start, 0.17, attack: 0.023) { t in
					(0.41 * grind.next() + 0.2 * grit.next()) * exp(-18 * t)
				}
			}
			return mix.render(decay: 0.18, wet: 0.05)
		}
	}
}

private func tone(_ cycles: Double) -> Double {
	sin(2 * .pi * cycles)
}

private func diesel(_ phase: Double, _ noise: Double) -> Double {
	let firing = 0.24 * tone(phase) + 0.14 * tone(2 * phase) + 0.086 * tone(3 * phase)
	let knock = 0.28 * noise + 0.07 * tone(5 * phase)
	return firing + knock * (1 + 0.63 * tone(phase) + 0.3 * tone(phase / 2))
}

private struct Mix {
	var frames: [Double] = []

	mutating func strike(_ start: Double, pitch: Double, level: Double, duration: Double) {
		var impact = Noise(cutoff: 4_700, seed: UInt32(pitch * 100 + start * Sound.sampleRate))
		add(start, duration, attack: 0.0005) { t in
			let phase = pitch * t
			let ring = 0.48 * tone(phase) + 0.32 * tone(2.41 * phase) + 0.17 * tone(3.83 * phase)
			let crack = 0.93 * impact.next() * exp(-145 * t)
			return level * (ring * exp(-5 * t / duration) + crack)
		}
	}

	mutating func explosion(duration: Double, pitch: Double, level: Double = 1) {
		var pressure = Noise(cutoff: 2.4 * pitch)
		var blast = Noise(cutoff: 940)
		var debris = Noise(cutoff: 6_700, seed: UInt32(pitch))
		add(0, duration, attack: 0.0006) { t in
			let wave = pitch * t + 1.8 * (1 - exp(-72 * t))
			let thump = (0.74 * tone(wave) + 0.25 * tone(2 * wave)) * exp(-13 * t)
			let shock = 1.32 * debris.next() * exp(-65 * t) + 0.73 * blast.next() * exp(-14 * t)
			return level * (shock + (pressure.next() + thump) * exp(-4 * t / duration))
		}
		for offset in [0.124, 0.169, 0.241, 0.279, 0.295, 0.386, 0.47] {
			add(offset * duration, 0.065, attack: 0.001) { t in
				level * (0.32 * debris.next() + 0.21 * blast.next()) * exp(-72 * t - 3 * offset)
			}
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

	func render(decay: Double, wet: Double) -> [Float] {
		let tail = Int(0.6 * decay * Sound.sampleRate)
		let count = frames.count + tail
		var bass = LowPass(165)
		var treble = LowPass(4_300)
		var send = frames.map { treble.filter($0 - bass.filter($0)) }
		send.append(contentsOf: repeatElement(0, count: tail))
		var room = [Double](repeating: 0, count: count)
		for delay in [269, 353, 443, 593] {
			let feedback = pow(0.001, Double(delay) / (Sound.sampleRate * decay))
			var damping = LowPass(3_200)
			var line = [Double](repeating: 0, count: delay)
			for i in send.indices {
				let slot = i % delay
				let reflection = line[slot]
				room[i] += 0.5 * reflection
				line[slot] = send[i] + feedback * damping.filter(reflection)
			}
		}
		for delay in [83, 37] {
			var line = [Double](repeating: 0, count: delay)
			for i in room.indices {
				let slot = i % delay
				let diffuse = line[slot] - 0.55 * room[i]
				line[slot] = room[i] + 0.55 * diffuse
				room[i] = diffuse
			}
		}
		return room.indices.map { i in
			let dry = i < frames.count ? frames[i] : 0
			let fade = min(1, Double(count - 1 - i) / 240)
			return Float(0.75 * tanh(dry + wet * room[i]) * fade)
		}
	}
}

private struct LowPass {
	private var value = 0.0
	let alpha: Double

	init(_ cutoff: Double) {
		alpha = 1 - exp(-2 * .pi * cutoff / Sound.sampleRate)
	}

	mutating func filter(_ input: Double) -> Double {
		value += alpha * (input - value)
		return value
	}
}

private struct Noise {
	private var seed: UInt32
	private var filter: LowPass
	private let gain: Double

	init(cutoff: Double, seed: UInt32? = nil) {
		self.seed = seed ?? UInt32(cutoff * 1_000)
		filter = LowPass(cutoff)
		gain = sqrt((2 - filter.alpha) / filter.alpha)
	}

	mutating func next() -> Double {
		seed = seed &* 1_664_525 &+ 1_013_904_223
		let white = Double(Int32(bitPattern: seed)) / 2_147_483_648
		return filter.filter(white) * gain
	}
}
