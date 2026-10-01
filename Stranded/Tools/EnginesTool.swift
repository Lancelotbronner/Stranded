import FoundationModels

struct EnginesTool: Tool, @unchecked Sendable {
	var name: String { "engines" }

	var description: String {
		"""
		Control the ion engines: set the throttle (a percentage from 0 to 100) and refuel the \
		fuel tanks. Throttle drives thrust, which sets how fast you travel and how much fuel \
		burns. Higher throttle draws more power from the reactor.
		"""
	}

	@Generable
	struct Arguments {
		@Guide(description: "the command to execute")
		var command: EnginesCommand
	}

	func call(arguments: Arguments) async throws -> String {
		await Ship.current.engines.apply(arguments.command)
	}
}

@Generable
enum EnginesCommand {
	/// Report the current throttle and fuel level.
	case status
	/// Set the throttle. `percent` is 0...100.
	case setThrottle(percent: Double)
	/// Purchase fuel at the docked station. Omit `units` to fill the tanks.
	case refuel(units: Int?)
}
