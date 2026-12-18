import Testing
import SFX

struct SoundTests {

	@Test(arguments: Sound.allCases)
	func rendersPlayableAudio(_ sound: Sound) {
		let samples = sound.samples()
		#expect(samples.first == 0)
		#expect(samples.last == 0)
		#expect(samples.allSatisfy { abs($0) < 1 })
		#expect(samples.contains { abs($0) > 0.1 })
	}

	@Test func movementSoundsHaveDistinctEnvelopes() {
		let movements: [Sound] = [.footsteps, .wheels, .tracks, .flyby, .wake]
		let window = Int(Sound.sampleRate / 20)
		let envelopes = movements.map { sound in
			let samples = sound.samples()
			return (0 ..< 12).map { i in
				let block = samples.dropFirst(i * window).prefix(window)
				return block.reduce(Float.zero) { $0 + $1 * $1 }
			}
		}

		for i in movements.indices {
			for j in 0 ..< i {
				let a = envelopes[i]
				let b = envelopes[j]
				let difference = zip(a, b).reduce(Float.zero) { $0 + abs($1.0 - $1.1) }
				let energy = a.reduce(0, +) + b.reduce(0, +)
				#expect(difference > 0.1 * energy, "\(movements[i]) and \(movements[j])")
			}
		}
	}
}
