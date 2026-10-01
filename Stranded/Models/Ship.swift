import SwiftUI

@Observable
nonisolated final class Ship: CustomStringConvertible {
	static var current = Ship()

	init() {}

	var engines = Engines()
	var reactor = Reactor()
	var cargo = Cargo()
	var airlocks = [Airlock(1, label: "bridge"), Airlock(2, label: "cargo bay")]
	var lifesystems = Lifesystems()
	var navigation = NavigationSystem()
	var credits = 100.0

	/// The pilot survives only while there is oxygen left.
	var isAlive: Bool { lifesystems.oxygen > 0 }

	var description: String {
		"""
		\(lifesystems.oxygen > 0 ? "Pilot: alive" : "Pilot: dead — the ship is uncrewed")
		credits: \(Int(credits))
		engines:\n\(engines.description.indented)
		reactor:\n\(reactor.description.indented)
		cargo:\n\(cargo.description.indented)
		airlocks: \(airlocks.map(\.description).joined(separator: ", "))
		lifesystems:\n\(lifesystems.description.indented)
		navigation:\n\(navigation.description.indented)
		"""
	}
}

/// Anything that draws power from the reactor.
protocol Powered {
	var powerDemand: Double { get }
}

@Observable
nonisolated final class Engines: CustomStringConvertible, Powered {
	/// 0...1 throttle
	var throttle = 0.0
	var fuel = 1000.0
	var fuelCapacity = 1000.0

	/// Idle draw plus a draw that scales with throttle.
	var powerDemand: Double { 10 + throttle * 50 }

	var description: String {
		"""
		throttle: \(Int(throttle * 100))%
		fuel: \(Int(fuel)) / \(Int(fuelCapacity))
		"""
	}

	func apply(_ command: EnginesCommand) -> String {
		switch command {
		case .status:
			return "\(self)"
		case let .setThrottle(percent):
			let clamped = min(max(percent / 100, 0), 1)
			defer { throttle = clamped }
			return "Engine throttle set to \(Int(clamped * 100))%."
		case let .refuel(units):
			guard let station = Ship.current.navigation.dockedStation else {
				return "Cannot refuel — not docked at a station."
			}
			let room = fuelCapacity - fuel
			guard room > 0 else { return "Fuel tank is already full." }
			let amount = min(units.map { Double($0) } ?? room, room)
			let cost = amount * station.fuelPrice
			guard Ship.current.spend(credits: cost) else {
				return "Refueling \(Int(amount)) units costs \(Int(cost)) credits, but you only have \(Int(Ship.current.credits))."
			}
			fuel += amount
			return "Purchased \(Int(amount)) units of fuel from \(station.name) for \(Int(cost)) credits."
		}
	}
}

@Observable
nonisolated final class Reactor: CustomStringConvertible {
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

@Observable
nonisolated final class Cargo: CustomStringConvertible, Powered {
	var items: [CargoItem] = []
	var capacity = 100.0

	var weight: Double { items.reduce(0) { $0 + $1.totalWeight } }

	var powerDemand: Double { items.isEmpty ? 0 : 5 }

	var description: String {
		let contents = items.isEmpty ? "empty" : items.map { "×\($0.quantity) \($0.name)" }.joined(separator: ", ")
		return """
		hold: \(contents)
		weight: \(Int(weight)) / \(Int(capacity))
		"""
	}

	func apply(_ command: CargoCommand) -> String {
		switch command {
		case .status:
			return "\(self)"
		case .list:
			guard !items.isEmpty else { return "Cargo hold is empty." }
			return items
				.map { "×\($0.quantity) \($0.name) — \(Int($0.totalValue)) credits, \($0.totalWeight.formatted()) weight" }
				.joined(separator: "\n")
		case let .buy(cmd):
			let name = cmd.name
			let quantity = cmd.quantity
			guard let station = Ship.current.navigation.dockedStation else {
				return "Cannot buy — not docked at a station."
			}
			let qty = max(quantity ?? 1, 1)
			let available = station.goods.isEmpty ? "none" : station.goods.map(\.name).joined(separator: ", ")
			guard let good = station.goods.first(where: { $0.name.lowercased() == name.lowercased() }) else {
				return "\(station.name) does not sell '\(name)'. Available: \(available)."
			}
			guard weight + good.weight * Double(qty) <= capacity else { return "Not enough cargo capacity." }
			let cost = good.value * Double(qty)
			guard Ship.current.spend(credits: cost) else {
				return "Buying \(qty) × \(name) costs \(Int(cost)) credits, but you only have \(Int(Ship.current.credits))."
			}
			add(name: name, weight: good.weight, value: good.value, quantity: qty)
			return "Bought \(qty) × \(name) from \(station.name) for \(Int(cost)) credits."
		case let .sell(cmd):
			let name = cmd.name
			let quantity = cmd.quantity
			guard let station = Ship.current.navigation.dockedStation else {
				return "Cannot sell — not docked at a station."
			}
			let qty = max(quantity ?? 1, 1)
			guard let index = items.firstIndex(where: { $0.name.lowercased() == name.lowercased() }) else {
				return "You do not have '\(name)' in the cargo hold."
			}
			let held = items[index]
			let sold = min(qty, held.quantity)
			items[index].quantity -= sold
			if items[index].quantity <= 0 { items.remove(at: index) }
			// Stations pay their own listed price; unlisted goods sell at half the stored value.
			let price: Double
			if let listed = station.goods.first(where: { $0.name.lowercased() == name.lowercased() }) {
				price = listed.value
			} else {
				price = held.value * 0.5
			}
			Ship.current.earn(credits: price * Double(sold))
			return "Sold \(sold) × \(name) to \(station.name) for \(Int(price * Double(sold))) credits."
		}
	}

	private func add(name: String, weight: Double, value: Double, quantity: Int) {
		if let i = items.firstIndex(where: { $0.name == name }) {
			items[i].quantity += quantity
		} else {
			items.append(CargoItem(name: name, weight: weight, value: value, quantity: quantity))
		}
	}
}

struct CargoItem: CustomStringConvertible {
	var name: String
	var weight: Double
	var value: Double
	var quantity = 1

	var totalWeight: Double { weight * Double(quantity) }
	var totalValue: Double { value * Double(quantity) }

	var description: String { "×\(quantity) \(name)" }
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
			Station(name: "Earth", fuelPrice: 1, goods: [
				CargoItem(name: "food", weight: 1, value: 5),
				CargoItem(name: "water", weight: 1, value: 3),
				CargoItem(name: "medicine", weight: 1, value: 25),
				CargoItem(name: "iron", weight: 3, value: 8),
			]),
			Station(name: "Luna", fuelPrice: 1.5, goods: [
				CargoItem(name: "oxygen", weight: 1, value: 10),
				CargoItem(name: "iron", weight: 3, value: 12),
				CargoItem(name: "water", weight: 1, value: 6),
			]),
			Station(name: "Mars", fuelPrice: 2, goods: [
				CargoItem(name: "iron", weight: 3, value: 8),
				CargoItem(name: "rare_earth", weight: 2, value: 60),
				CargoItem(name: "oxygen", weight: 1, value: 15),
			]),
			Station(name: "International Space Station", fuelPrice: 1.2, goods: [
				CargoItem(name: "medicine", weight: 1, value: 40),
				CargoItem(name: "food", weight: 1, value: 8),
				CargoItem(name: "water", weight: 1, value: 6),
			]),
		])
	static let alphaCentauri = System(
		name: "Alpha Centauri",
		stations: [
			Station(name: "Space Station 14", fuelPrice: 5, goods: [
				CargoItem(name: "food", weight: 1, value: 30),
				CargoItem(name: "medicine", weight: 1, value: 120),
				CargoItem(name: "rare_earth", weight: 2, value: 200),
			])
		])
}

public struct Station: CustomStringConvertible {
	public let name: String
	let fuelPrice: Double
	let goods: [CargoItem]

	public var description: String {
		let goods = self.goods.isEmpty ? "none" : self.goods.map { "\($0.name) (\(Int($0.value))cr)" }.joined(separator: ", ")
		return """
		name: \(name)
		fuel price: \(Int(fuelPrice)) credits/unit
		goods: \(goods)
		"""
	}
}

@Observable
nonisolated final class NavigationSystem: CustomStringConvertible, Powered {
	var system = System.sol
	var station: Station?          // currently docked station (nil in space / in transit)
	var destination: Station?      // set while traveling
	var destinationSystem = System.sol
	var eta = 0                    // hours remaining on the current trip
	var totalEta = 0               // hours for the whole trip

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

extension Ship {
	/// Sum of power drawn by every powered subsystem.
	var powerDemand: Double {
		engines.powerDemand
			+ lifesystems.powerDemand
			+ navigation.powerDemand
			+ cargo.powerDemand
	}

	/// Fraction (0...1) of a device's demand the reactor can currently supply.
	func powerLevel(_ demand: Double) -> Double {
		guard demand > 0 else { return 1 }
		return min(1, reactor.output / demand)
	}

	/// Actual thrust after power allocation — full throttle only if the reactor can feed it.
	var effectiveThrust: Double {
		engines.throttle * powerLevel(engines.powerDemand)
	}

	func spend(credits amount: Double) -> Bool {
		guard credits >= amount else { return false }
		credits -= amount
		return true
	}

	func earn(credits amount: Double) {
		credits += amount
	}

	/// Advance the game clock by one hour: burn oxygen, and complete travel if the
	/// ETA has elapsed. Called once per pilot turn.
	func tick() {
		let powered = powerLevel(lifesystems.powerDemand)
		// Life support recharges oxygen while running and powered; otherwise it drains.
		if lifesystems.isEnabled {
			lifesystems.oxygen = min(1, lifesystems.oxygen + 0.10 * powered)
		} else {
			lifesystems.oxygen = max(0, lifesystems.oxygen - 0.15)
		}
		// Travel counts down; arrivals happen the moment the ETA elapses.
		if navigation.isTraveling {
			navigation.eta -= 1
			if navigation.eta <= 0 {
				navigation.arrive()
			}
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
nonisolated final class Lifesystems: CustomStringConvertible, Powered {
	var isEnabled = true
	var oxygen = 1.0

	var powerDemand: Double { isEnabled ? 50 : 0 }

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
			defer { isEnabled = true }
			return !isEnabled ? "The lifesystems were already enabled." : "Lifesystems enabled."
		case .vent:
			defer { oxygen = 0 }
			return "Lifesystems vented."
		}
	}
}
