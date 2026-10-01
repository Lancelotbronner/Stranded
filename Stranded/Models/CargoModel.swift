import Observation
import Foundation

@Observable
nonisolated final class CargoModel: CustomStringConvertible {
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

nonisolated struct CargoItem: CustomStringConvertible {
	var name: String
	var weight: Double
	var value: Double
	var quantity = 1

	var totalWeight: Double { weight * Double(quantity) }
	var totalValue: Double { value * Double(quantity) }

	var description: String { "×\(quantity) \(name)" }
}
