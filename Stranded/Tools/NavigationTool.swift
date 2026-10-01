import FoundationModels

struct NavigationTool: Tool, @unchecked Sendable {
	var name: String { "navigation" }

	var description: String {
		"Get information about destinations, and set a destination to begin traveling"
	}

	@Generable
	struct Arguments {
		@Guide(description: "the command to execute")
		var command: NavigationCommand
	}

	func call(arguments: Arguments) async throws -> String {
		await Ship.current.navigation.apply(arguments.command)
	}
}

@Generable
enum NavigationCommand {
	case getInformationOnCurrentGalaxy
	case getInformationOnCurrentSystem
	case getInformationOnCurrentStation
	case getAvailableStationsInSystem(SystemInfoCommand)
	case station(StationInfoCommand)
	/// Set a destination and depart; the trip takes time and burns fuel.
	case travel(TravelCommand)
}

@Generable(description: "Get the name and available stations for the specified system")
public struct SystemInfoCommand {
	public var name: String
}

@Generable(description: "Retrieves information about a specific station")
public struct StationInfoCommand {
	public var name: String
	@Guide(description: "The name of the system in which to lookup the station, defaults to the current system if omitted")
	public var system: String?
}

@Generable(description: "The destination station to travel to; departure begins immediately")
public struct TravelCommand {
	@Guide(description: "The name of the destination station, e.g. 'Mars'")
	public var name: String
	@Guide(description: "The name of the destination system, defaults to the current system if omitted")
	public var system: String?
}
