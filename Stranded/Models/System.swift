public nonisolated struct System: CustomStringConvertible {
	public let name: String
	public let stations: [Station]

	public var description: String {
		"""
		name: \(name)
		stations: \(stations.map(\.name).joined(separator: ", "))
		"""
	}
}

public nonisolated struct Station: CustomStringConvertible {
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

nonisolated extension System {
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
