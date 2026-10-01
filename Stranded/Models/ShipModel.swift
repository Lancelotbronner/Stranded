import SwiftUI

@Observable
nonisolated final class Ship: CustomStringConvertible {
	static var current = Ship()

	init() {}

	var engines = EnginesModel()
	var reactor = ReactorModel()
	var cargo = CargoModel()
	var airlocks = [AirlockModel(1, label: "bridge"), AirlockModel(2, label: "cargo bay")]
	var lifesystems = LifeSupportModel()
	var navigation = NavigationModel()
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

nonisolated extension Ship {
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
