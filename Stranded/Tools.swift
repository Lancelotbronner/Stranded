//
//  Tools.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-03-24.
//

import FoundationModels

struct SendCommandToShip: Tool {
	let name = "sendCommandToShip"
	let description = "Sends a command to the ship."

	@Generable
	struct Arguments {
		var command: ShipCommand
	}

	func call(arguments: Arguments) async throws -> String {
		await Ship.current.apply(arguments.command)
	}
}
