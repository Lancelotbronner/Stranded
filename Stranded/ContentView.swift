import SwiftUI
import FoundationModels

struct ContentView: View {
	@State private var text = ""
	@State private var prompt = ""
	@State private var isThinking = false

	var body: some View {
		VStack {
			TranscriptView(transcript: Assistant.session.transcript)
				.textSelection(.enabled)
			TextField(">", text: $text)
		}
		.onSubmit(of: .text) {
			guard !isThinking else { return }
			prompt = text
			text = ""
		}
		.task(id: prompt) {
			guard !prompt.isEmpty else { return }
			defer { isThinking = false }
			do {
				isThinking = true
				try await Assistant.session.respond(to: "\(prompt)")
			} catch {
				print(error.localizedDescription, error)
			}
		}
	}
}

// MARK: - Transcript

private struct TranscriptView: View {
	let transcript: Transcript

	var body: some View {
		List(transcript.history) { entry in
			EntryView(entry: entry)
		}
		.listStyle(.plain)
	}
}

/// Renders a single transcript entry according to its kind.
private struct EntryView: View {
	let entry: Transcript.Entry

	var body: some View {
		switch entry {
		case let .prompt(prompt):
			PromptView(prompt: prompt)
		case let .response(response):
			ResponseView(response: response)
		case let .reasoning(reasoning):
			ReasoningView(segments: reasoning.segments)
		case let .toolCalls(calls):
			ForEach(Array(calls.enumerated()), id: \.offset) { _, call in
				ToolCallView(call: call)
			}
		case let .toolOutput(output):
			ToolOutputView(output: output)
		default:
			EmptyView()
		}
	}
}

// MARK: - Conversation entries

private struct PromptView: View {
	let prompt: Transcript.Prompt

	var body: some View {
		Text(segmentsText(of: prompt.segments))
			.padding(.horizontal, 10)
			.padding(.vertical, 6)
			.background(Color.accentColor.opacity(0.25), in: RoundedRectangle(cornerRadius: 12))
			.frame(maxWidth: .infinity, alignment: .trailing)
	}
}

private struct ResponseView: View {
	let response: Transcript.Response

	var body: some View {
		let text = segmentsText(of: response.segments)
		if !text.isEmpty {
			Text(text)
				.padding(.horizontal, 10)
				.padding(.vertical, 6)
				.background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
				.frame(maxWidth: .infinity, alignment: .leading)
		}
	}
}

private struct ReasoningView: View {
	let segments: [Transcript.Segment]

	var body: some View {
		let text = segmentsText(of: segments)
		if !text.isEmpty {
			VStack(alignment: .leading, spacing: 2) {
				Text("reasoning")
					.font(.caption2)
					.foregroundStyle(.tertiary)
				Text(text)
					.font(.callout.italic())
					.foregroundStyle(.secondary)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
		}
	}
}

// MARK: - Tool calls

private struct ToolCallView: View {
	let call: Transcript.ToolCall

	var body: some View {
		VStack(alignment: .leading, spacing: 6) {
			Label(call.toolName, systemImage: "power")
				.font(.subheadline.weight(.semibold))
			detail
		}
		.padding(10)
		.background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
		.frame(maxWidth: .infinity, alignment: .leading)
	}

	@ViewBuilder
	private var detail: some View {
		switch call.toolName {
		case AirlockTool().name:
			AirlockToolCallView(arguments: call.arguments)
		case LifesystemTool().name:
			LifesystemToolCallView(arguments: call.arguments)
		case NavigationTool().name:
			NavigationToolCallView(arguments: call.arguments)
		default:
			GenericArgumentsView(arguments: call.arguments)
		}
	}
}

/// A card for an airlock command, showing the requested command and the
/// airlock's live state.
private struct AirlockToolCallView: View {
	let arguments: GeneratedContent

	var body: some View {
		if let args = try? arguments.value(AirlockTool.Arguments.self),
		   let airlock = Ship.current.airlocks.first(where: { $0.identifier == args.identifier }) {
			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Circle()
						.fill(airlock.status == .open ? Color.green : Color.red)
						.frame(width: 10, height: 10)
					Text("Airlock \(airlock.identifier)\(airlock.label.isEmpty ? "" : " (\(airlock.label))")")
						.font(.callout.weight(.semibold))
					Spacer()
					Text("state: \(airlock.status.rawValue)")
						.font(.callout)
						.foregroundStyle(airlock.status == .open ? .green : .red)
				}
				Text("command: \(String(describing: args.command))")
					.font(.callout)
					.foregroundStyle(.secondary)
			}
		} else {
			GenericArgumentsView(arguments: arguments)
		}
	}
}

/// A card for a life support command, showing the requested command and the
/// systems' live state.
private struct LifesystemToolCallView: View {
	let arguments: GeneratedContent

	var body: some View {
		if let args = try? arguments.value(LifesystemTool.Arguments.self) {
			let systems = Ship.current.lifesystems
			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Circle()
						.fill(systems.isEnabled ? Color.green : Color.red)
						.frame(width: 10, height: 10)
					Text("Life support")
						.font(.callout.weight(.semibold))
					Spacer()
					Text("oxygen: \(systems.oxygen.formatted(.percent))")
						.font(.callout)
						.foregroundStyle(.secondary)
				}
				Text("command: \(String(describing: args.command))")
					.font(.callout)
					.foregroundStyle(.secondary)
			}
		} else {
			GenericArgumentsView(arguments: arguments)
		}
	}
}

/// A card for a navigation command, showing the requested command and the
/// ship's live position.
private struct NavigationToolCallView: View {
	let arguments: GeneratedContent

	var body: some View {
		if let args = try? arguments.value(NavigationTool.Arguments.self) {
			let navigation = Ship.current.navigation
			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Circle()
						.fill(Color.blue)
						.frame(width: 10, height: 10)
					Text("Navigation")
						.font(.callout.weight(.semibold))
					Spacer()
					Text(navigation.station.map { "docked at \($0.name)" } ?? "system: \(navigation.system.name)")
						.font(.callout)
						.foregroundStyle(.secondary)
				}
				Text("command: \(String(describing: args.command))")
					.font(.callout)
					.foregroundStyle(.secondary)
			}
		} else {
			GenericArgumentsView(arguments: arguments)
		}
	}
}

/// A card for a tool's result as it was passed back to the model.
private struct ToolOutputView: View {
	let output: Transcript.ToolOutput

	var body: some View {
		VStack(alignment: .leading, spacing: 4) {
			Label("\(output.toolName) result", systemImage: "return")
				.font(.subheadline.weight(.semibold))
			Text(segmentsText(of: output.segments))
				.font(.callout)
		}
		.padding(10)
		.background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
		.frame(maxWidth: .infinity, alignment: .leading)
	}
}

/// Fallback rendering for tools without a dedicated view: one row per
/// top-level property of the arguments.
private struct GenericArgumentsView: View {
	let arguments: GeneratedContent

	var body: some View {
		Group {
			if case let .structure(properties, orderedKeys) = arguments.kind {
				VStack(alignment: .leading, spacing: 2) {
					ForEach(orderedKeys, id: \.self) { key in
						if let value = properties[key] {
							HStack(alignment: .top, spacing: 6) {
								Text(key)
									.fontWeight(.semibold)
								Text(scalarText(of: value))
							}
						}
					}
				}
			} else {
				Text(arguments.jsonString)
			}
		}
		.font(.callout)
	}
}

// MARK: - Helpers

/// The combined plain-text content of a group of transcript segments.
private func segmentsText(of segments: [Transcript.Segment]) -> String {
	segments
		.compactMap { segment in
			if case let .text(text) = segment {
				return text.content
			}
			return nil
		}
	.joined(separator: "\n")
}

/// A short human-readable rendering of a generated value.
private func scalarText(of content: GeneratedContent) -> String {
	switch content.kind {
	case let .string(text):
		text
	case let .number(number):
		number.formatted()
	case let .bool(flag):
		flag ? "true" : "false"
	case .null:
		"null"
	default:
		content.jsonString
	}
}

#Preview {
	ContentView()
		.padding()
}
