import SwiftUI
import FoundationModels

@main
struct StrandedApp: App {
	var body: some Scene {
		WindowGroup {
			ContentView()
		}
	}
}

enum Assistant {
	static let session = LanguageModelSession(profile: AssistantProfile())
}
