//
//  Assistant.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-03-24.
//

import FoundationModels

enum Assistant {
	static let session = LanguageModelSession(profile: AssistantProfile())
}
