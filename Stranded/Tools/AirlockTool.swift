//
//  AirlockTool.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-08-16.
//

import FoundationModels

struct AirlockTool: Tool, @unchecked Sendable {
	var name: String { "airlock" }

	var description: String {
		let airlocks = Ship.current.airlocks.map { "- \($0)" }.joined(separator: "\n")
		return "Control any of the following airlocks:\n\(airlocks)"
	}

	@Generable
	struct Arguments {
		@Guide(description: "the identifier of the airlock")
		var identifier: Int
		@Guide(description: "the command to execute")
		var command: AirlockCommand
	}

	func call(arguments: Arguments) async throws -> String {
		let models = await Ship.current.airlocks
		let airlock = models.first { $0.identifier == arguments.identifier }
		guard let airlock else {
			return "Unknown airlock, valid airlock identifiers are \(models.map(\.identifier.description).joined(separator: ", "))"
		}
		return airlock.apply(arguments.command)
	}
}

@Generable
enum AirlockCommand {
	case status, open, close
}
