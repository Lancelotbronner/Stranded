import Observation

@Observable
nonisolated final class ReactorModel: CustomStringConvertible {
	var capacity = 100.0
	var output = 60.0

	var description: String {
		let demand = Ship.current.powerDemand
		let status: String
		if demand > output {
			status = "status: power deficit of \(Int(demand - output)) — reduce power draw (e.g. lower engine throttle) or raise reactor output"
		} else {
			status = "status: all systems powered"
		}
		return """
		output: \(Int(output)) / \(Int(capacity))
		demand: \(Int(demand))
		\(status)
		"""
	}

	func apply(_ command: ReactorCommand) -> String {
		switch command {
		case .status:
			return "\(self)"
		case let .setOutput(percent):
			let clamped = min(max(percent / 100, 0) * capacity, capacity)
			defer { output = clamped }
			return "Reactor output set to \(Int(clamped)) / \(Int(capacity))."
		case .shutdown:
			defer { output = 0 }
			return output == 0 ? "The reactor was already shut down." : "Reactor shut down — all devices lose power."
		}
	}
}
