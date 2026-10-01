import FoundationModels

struct ReactorTool: Tool, @unchecked Sendable {
	var name: String { "reactor" }

	var description: String {
		"""
		Control the reactor, the ship's power source. Every other device draws power from it; \
		when demand exceeds output the shortfall is shared across devices, so life support and \
		the engines run at reduced efficiency. Balance output against what you actually need.
		"""
	}

	@Generable
	struct Arguments {
		@Guide(description: "the command to execute")
		var command: ReactorCommand
	}

	func call(arguments: Arguments) async throws -> String {
		await Ship.current.reactor.apply(arguments.command)
	}
}

@Generable
enum ReactorCommand {
	/// Report current output, demand, and whether there is a power deficit.
	case status
	/// Set reactor output. `percent` is 0...100 of maximum output.
	case setOutput(percent: Double)
	/// Shut the reactor down; every powered device is lost.
	case shutdown
}
