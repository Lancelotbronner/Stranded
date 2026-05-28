//
//  Command.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-03-24.
//

import FoundationModels

@Generable
enum ShipCommand {
	case getShipStatus
	case getListOfAvailableAirlocks
	case openOrCloseAirlock(CommandForAirlock)
	case lifesystem(LifesystemCommand)
	case navigation(NavigationCommand)
}

@Generable
struct CommandForAirlock {
	@Guide(description: "Use \(ShipCommand.getShipStatus) to list available airlocks")
	var id: Int
	var command: AirlockCommand
}

@Generable(description: "Commands applicable to an airlock")
enum AirlockCommand {
	case getStatus, openAirlock, closeAirlock
}

@Generable(description: "Commands applicable to the life support systems")
enum LifesystemCommand {
	case status, enable, disable, vent
}

@Generable
enum NavigationCommand {
	case getInformationOnCurrentGalaxy
	case getInformationOnCurrentSystem
	case getInformationOnCurrentStation
	case getAvailableStationsInSystem(SystemInfoCommand)
	case station(StationInfoCommand)
}

@Generable(description: "Get the name and available stations for the specified system")
public struct SystemInfoCommand {
	public var name: String
}

@Generable(description: "Retrieves information about a specific station")
public struct StationInfoCommand {
	public var name: String
	@Guide(description: "The name of the system in which to lookup the station, or nil to use the current system")
	public var system: String?
}
