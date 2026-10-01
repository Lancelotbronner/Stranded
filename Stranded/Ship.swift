//
//  Ship.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-03-24.
//

import SwiftUI

@Observable
final class Ship: CustomStringConvertible {
	static var current = Ship()

	init() {}

	var thrusters = IonThrusters()
	var tanks = FuelTanks()
	var airlocks = [Airlock(1, label: "bridge"), Airlock(2, label: "cargo bay")]
	var lifesystems = Lifesystems()
	var navigation = NavigationSystem()

	var description: String {
		"""
		thrusters: \(thrusters)
		fuel tanks: \(tanks)
		airlocks: \(airlocks)
		lifesystems: \(lifesystems)
		"""
	}

	func apply(_ command: ShipCommand) -> String {
		switch command {
		case .getShipStatus: "\(self)"
		case let .lifesystem(cmd): lifesystems.apply(cmd)
		case let .navigation(cmd): navigation.apply(cmd)
		}
	}
}

struct IonThrusters {
	var thrust = 0.0
}

struct FuelTanks {
	var ion = 1000.0
	var capacity = 1000.0
}

public struct System: CustomStringConvertible {
	public let name: String
	public let stations: [Station]

	public var description: String {
		"""
		name: \(name)
		stations: \(stations.map(\.name).joined(separator: ", "))
		"""
	}
}

extension System {
	static let map: [String: System] = [
		sol.name: sol,
		alphaCentauri.name: alphaCentauri
	]

	static let sol = System(
		name: "Sol",
		stations: [
			Station(name: "Earth"),
			Station(name: "Luna"),
			Station(name: "Mars"),
			Station(name: "International Space Station")
		])
	static let alphaCentauri = System(
		name: "Alpha Centauri",
		stations: [
			Station(name: "Space Station 14")
		])
}

public struct Station: CustomStringConvertible {
	public let name: String

	public var description: String {
		"""
		name: \(name)
		"""
	}
}

@Observable
final class NavigationSystem: CustomStringConvertible {
	var system = System.sol
	var station: Station?

	var description: String {
		"""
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
			var target = system
			if let systemName = cmd.system {
				guard let system = System.map[systemName] else {
					return "No system named \(cmd.name)"
				}
				target = system
			}
			if let station = target.stations.first(where: { $0.name == cmd.name }) {
				return station.description
			}
			return "No station named \(cmd.name), available in \(target.name): \(target.stations.map(\.name).joined(separator: ", "))"
		}
	}
}

@Observable
nonisolated final class Airlock: CustomStringConvertible {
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

@Observable
final class Lifesystems: CustomStringConvertible {
	var isEnabled = true
	var oxygen = 1.0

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
			defer { isEnabled = false }
			return !isEnabled ? "The lifesystems were already enabled." : "Lifesystems enabled."
		case .vent:
			defer { oxygen = 0 }
			return "Lifesystems vented."
		}
	}
}
