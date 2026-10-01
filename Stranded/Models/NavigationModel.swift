import Observation
import Foundation

@Observable
nonisolated final class NavigationModel: CustomStringConvertible {
	var system = System.sol
	/// currently docked station (nil in space / in transit)
	var station: Station?
	/// set while traveling
	var destination: Station?
	var destinationSystem = System.sol
	/// hours remaining on the current trip
	var eta = 0
	/// hours for the whole trip
	var totalEta = 0

	var isTraveling: Bool { destination != nil }
	var dockedStation: Station? { station }

	var powerDemand: Double { 5 }

	var description: String {
		if let destination {
			return """
			system: \(system.name)
			destination: \(destination.name) (\(destinationSystem.name))
			ETA: \(eta)h of \(totalEta)h
			"""
		}
		return """
		system: \(system.name)
		station: \(station?.name ?? "in space")
		"""
	}

	func apply(_ command: NavigationCommand) -> String {
		switch command {
		case .getInformationOnCurrentGalaxy:
			return """
			name: Milky Way
			systems: \(System.map.keys.joined(separator: ", "))
			"""
		case .getInformationOnCurrentSystem:
			return system.description
		case .getInformationOnCurrentStation:
			if let station {
				return station.description
			}
			return "Ship is not docked to a station"
		case let .getAvailableStationsInSystem(cmd):
			if let system = System.map[cmd.name] {
				return system.description
			} else {
				return "No system named \(cmd.name)"
			}
		case let .station(cmd):
			return stationInfo(cmd)
		case let .travel(cmd):
			return travel(cmd)
		}
	}

	private func stationInfo(_ cmd: StationInfoCommand) -> String {
		var target = system
		if let systemName = cmd.system {
			guard let sys = System.map[systemName] else {
				return "No system named \(systemName)"
			}
			target = sys
		}
		if let station = target.stations.first(where: { $0.name.lowercased() == cmd.name.lowercased() }) {
			return station.description
		}
		return "No station named \(cmd.name), available in \(target.name): \(target.stations.map(\.name).joined(separator: ", "))"
	}

	/// Resolve a station by name, defaulting to the current system when none is given.
	private func resolveStation(_ name: String, in systemName: String?) -> (Station, System)? {
		let targetSystem = (systemName.flatMap { System.map[$0] }) ?? system
		guard let station = targetSystem.stations.first(where: { $0.name.lowercased() == name.lowercased() }) else {
			return nil
		}
		return (station, targetSystem)
	}

	private func travel(_ cmd: TravelCommand) -> String {
		guard !isTraveling else {
			return "Already on the way to \(destination?.name ?? "a station") — \(eta)h remaining."
		}
		guard let (dest, destSystem) = resolveStation(cmd.name, in: cmd.system) else {
			let target = cmd.system.flatMap { System.map[$0] } ?? system
			return "No station named \(cmd.name) in \(target.name). Available: \(target.stations.map(\.name).joined(separator: ", "))"
		}
		// Long legs between systems, short hops within one.
		let distance: Double = destSystem.name != system.name ? 60 : 10
		// Power-limited thrust sets both how fast we go and how much fuel burns.
		let speed = max(Ship.current.effectiveThrust, 0.1)
		let duration = max(1, Int(ceil(distance / (speed * 10))))
		let fuelCost = distance * (0.5 + speed)

		guard Ship.current.engines.fuel >= fuelCost else {
			return "Travel to \(dest.name) needs ~\(Int(fuelCost)) fuel, but you only have \(Int(Ship.current.engines.fuel))."
		}

		let origin = station
		Ship.current.engines.fuel -= fuelCost
		station = nil
		destination = dest
		destinationSystem = destSystem
		eta = duration
		totalEta = duration
		return """
		Departing \(origin?.name ?? "open space") for \(dest.name) (\(destSystem.name)). \
		Consumed \(Int(fuelCost)) fuel; ETA \(duration)h.
		"""
	}

	/// Called by the ship clock when a trip's ETA reaches zero.
	func arrive() {
		guard let dest = destination else { return }
		station = dest
		system = destinationSystem
		destination = nil
		eta = 0
		totalEta = 0
	}
}
