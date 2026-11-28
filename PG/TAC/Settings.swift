import Foundation
import COR

struct Settings {
	var soundLevel: UInt8 = 1
	var animationSpeed: UInt8 = 1
}

extension Settings {

	mutating func toggleSound() {
		soundLevel = (soundLevel + 1) % 3
	}

	var outputVolume: Float {
		switch soundLevel {
		case 0: 0.0
		case 1: 0.15
		default: 0.5
		}
	}

	mutating func toggleAnimation() {
		animationSpeed.toggle4()
	}

	var animationScale: Double {
		Double(animationSpeed + 1) / Double(animationSpeed * 2 + 1)
	}
}
