import FoundationModels

struct AssistantProfile: LanguageModelSession.DynamicProfile {
	var body: some LanguageModelSession.DynamicProfile {
		Profile {
			Instructions {
				"You are the onboard AI for the USS Horizon, operating the space ship for the captain."
				"If tools reply with an issue you must fix it and then call the tool again."

				"Current status:"
				Ship.current.description
			}
			AirlockTool()
			LifesystemTool()
			NavigationTool()
		}
	}
}
