import FoundationModels

struct CargoTool: Tool, @unchecked Sendable {
	var name: String { "cargo" }

	var description: String {
		"""
		Manage the cargo hold and the ship's money (held as credits). You can list what you \
		carry, buy goods at a docked station, or sell them for credits. Buying or selling \
		requires the ship to be docked at a station.
		"""
	}

	@Generable
	struct Arguments {
		@Guide(description: "the command to execute")
		var command: CargoCommand
	}

	func call(arguments: Arguments) async throws -> String {
		await Ship.current.cargo.apply(arguments.command)
	}
}

@Generable
enum CargoCommand {
	/// Report the hold contents and load.
	case status
	/// List each item with its value and weight.
	case list
	/// Buy goods at the docked station.
	case buy(CargoItemCommand)
	/// Sell goods to the docked station.
	case sell(CargoItemCommand)
}

@Generable(description: "The name of a good to buy or sell and how many units")
public struct CargoItemCommand {
	@Guide(description: "the name of the good, e.g. 'food', 'medicine', 'iron'")
	public var name: String
	@Guide(description: "how many units; defaults to 1")
	public var quantity: Int?
}
