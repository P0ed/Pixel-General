import AVFAudio
import COR
import SFX

extension MoveType {

	var sound: Sound {
		switch self {
		case .leg: .footsteps
		case .wheel: .wheels
		case .track: .tracks
		case .air: .flyby
		case .naval: .wake
		}
	}
}

private extension Sound {

	var variesPitch: Bool {
		switch self {
		case .boomS, .boomM, .boomL: true
		default: false
		}
	}
}

@MainActor
final class Sounds {

	private struct Bank {
		let buffer: AVAudioPCMBuffer
		let player = AVAudioPlayerNode()
		let varispeed = AVAudioUnitVarispeed()

		func play(rate: Float) {
			varispeed.rate = rate
			player.stop()
			player.scheduleBuffer(buffer, completionHandler: nil)
			try? player.playAudio()
		}
	}

	private let engine: AVAudioEngine
	private let banks: [Bank?]

	init() {
		try? AVAudioSession.sharedInstance().setCategory(.ambient)

		let engine = AVAudioEngine()
		let format = AVAudioFormat(standardFormatWithSampleRate: Sound.sampleRate, channels: 1)!
		banks = Sound.allCases.map { sound in
			let samples = sound.samples()
			let count = AVAudioFrameCount(samples.count)
			guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
				let channel = unsafe buffer.floatChannelData?[0]
			else { return nil }
			buffer.frameLength = count
			unsafe channel.update(from: samples, count: samples.count)

			let bank = Bank(buffer: buffer)
			engine.attach(bank.player)
			engine.attach(bank.varispeed)
			try? engine.connectNode(bank.player, to: bank.varispeed, format: buffer.format)
			try? engine.connectNode(bank.varispeed, to: engine.mainMixerNode, format: buffer.format)
			return bank
		}
		self.engine = engine

		Task { @SoundActor in try? engine.start() }
	}

	func play(_ sound: Sound) {
		guard settings.soundLevel != 0, let bank = banks[sound.rawValue] else { return }
		engine.mainMixerNode.outputVolume = settings.outputVolume
		bank.play(rate: sound.variesPitch ? .random(in: 0.9 ... 1.1) : 1.0)
	}
}

@globalActor
actor SoundActor {
	static let shared = SoundActor()
}
