import Observation

@Observable
nonisolated final class EnginesModel: CustomStringConvertible {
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
