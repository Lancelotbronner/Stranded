import Observation

@Observable
nonisolated final class AirlockModel: CustomStringConvertible {
	let identifier: Int
	var label = ""
	var status = AirlockStatus.closed

	init(_ identifier: Int, label: String = "") {
		self.identifier = identifier
		self.label = label
	}

	var description: String {
		let label = label.isEmpty ? "" : " (\(label))"
		return "airlock \(identifier)\(label): \(status)"
	}

	func apply(_ command: AirlockCommand) -> String {
		switch command {
		case .status:
			return "\(self)"
		case .close:
			defer { status = .closed }
			return status == .closed ? "Airlock \(identifier) was already closed." : "Airlock \(identifier) closed."
		case .open:
			defer { status = .open }
			return status == .open ? "Airlock \(identifier) was already open." : "Airlock \(identifier) opened."
		}
	}
}

enum AirlockStatus: String, Equatable {
	case closed, open
}
