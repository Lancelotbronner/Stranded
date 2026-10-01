import FoundationModels

struct LifesystemTool: Tool, @unchecked Sendable {
	var name: String { "life_support" }

	var description: String {
		"Control the life support systems"
	}

	@Generable
	struct Arguments {
//		@Guide(description: "the identifier of the airlock")
//		var identifier: Int
		@Guide(description: "the command to execute")
		var command: LifesystemCommand
	}

	func call(arguments: Arguments) async throws -> String {
		await Ship.current.lifesystems.apply(arguments.command)
	}
}

@Generable
enum LifesystemCommand {
	case status, enable, disable, vent
}
