import Observation
import Foundation

@Observable
nonisolated final class LifeSupportModel: CustomStringConvertible {
	var isEnabled = true
	var oxygen = 1.0

	var powerDemand: Double { isEnabled ? 50 : 0 }

	var description: String {
		"""
		life support: \(isEnabled ? "enabled" : "disabled")
		oxygen: \(oxygen.formatted(.percent))
		"""
	}

	func apply(_ command: LifesystemCommand) -> String {
		switch command {
		case .status:
			return "\(self)"
		case .disable:
			defer { isEnabled = false }
			return !isEnabled ? "The lifesystems were already disabled." : "Lifesystems disabled."
		case .enable:
			defer { isEnabled = true }
			return !isEnabled ? "The lifesystems were already enabled." : "Lifesystems enabled."
		case .vent:
			defer { oxygen = 0 }
			return "Lifesystems vented."
		}
	}
}

