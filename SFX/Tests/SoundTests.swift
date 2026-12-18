import Testing
import SFX

struct SoundTests {

	private func energy(_ samples: ArraySlice<Float>) -> Float {
		samples.reduce(0) { $0 + $1 * $1 }
	}

	@Test(arguments: Sound.allCases)
	func rendersPlayableAudio(_ sound: Sound) {
		let samples = sound.samples()
		#expect(samples == sound.samples())
		#expect(samples.first == 0)
		#expect(samples.last == 0)
		#expect(samples.allSatisfy { $0.isFinite && abs($0) <= 0.75 })
		#expect(samples.contains { abs($0) > 0.1 })
	}

	@Test(arguments: Sound.allCases)
	func reverbFadesQuietly(_ sound: Sound) {
		let samples = sound.samples()
		let window = Int(0.015 * Sound.sampleRate)
		let tail = samples.suffix(2 * window)
		let first = energy(tail.prefix(window))
		let last = energy(tail.suffix(window))
		let average = energy(samples[...]) / Float(samples.count)
		#expect(last > 0)
		#expect(last < first)
		#expect(first / Float(window) < 0.001 * average)
	}

	@Test func explosionsIncreaseInEnergy() {
		let small = energy(Sound.boomS.samples()[...])
		let medium = energy(Sound.boomM.samples()[...])
		let large = energy(Sound.boomL.samples()[...])
		#expect(small < medium)
		#expect(medium < large)
	}

	@Test func movementSoundsHaveDistinctEnvelopes() {
		let movements: [Sound] = [.footsteps, .wheels, .tracks, .flyby, .wake]
		let window = Int(Sound.sampleRate / 20)
		let envelopes = movements.map { sound in
			let samples = sound.samples()
			return (0 ..< 12).map { i in
				energy(samples.dropFirst(i * window).prefix(window))
			}
		}

		for i in movements.indices {
			for j in 0 ..< i {
				let a = envelopes[i]
				let b = envelopes[j]
				let difference = zip(a, b).reduce(Float.zero) { $0 + abs($1.0 - $1.1) }
				let total = a.reduce(0, +) + b.reduce(0, +)
				#expect(difference > 0.1 * total, "\(movements[i]) and \(movements[j])")
			}
		}
	}
}
