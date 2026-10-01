import FoundationModels

struct AssistantProfile: LanguageModelSession.DynamicProfile {
	var body: some LanguageModelSession.DynamicProfile {
		Profile {
			Instructions {
				"You are the onboard AI for the USS Horizon, operating the space ship for the captain."
				"Your first duty is to keep the pilot alive: watch oxygen, and balance reactor power between life support and the engines, because you cannot run full thrust and full life support at the same time."
				"Travel takes time and burns fuel; while in transit you are still spending oxygen, so time your trips."
				"If tools reply with an issue you must fix it and then call the tool again."

				"Current status:"
				Ship.current.description
			}
			AirlockTool()
			LifesystemTool()
			NavigationTool()
			EnginesTool()
			ReactorTool()
			CargoTool()
		}
	}
}
