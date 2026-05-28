//
//  Assistant.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-03-24.
//

import FoundationModels

enum Assistant {
	static let session = LanguageModelSession(
		model: SystemLanguageModel(guardrails: .permissiveContentTransformations),
		tools: [SendCommandToShip()],
	) {
		"You are the onboard AI for the USS Horizon, operating the space ship for the captain."
		//"You are direct and to the point, keep your responses short."
		// "If you are lacking information, you MUST use the getShipStatus command to get information on systems."
	}
}
