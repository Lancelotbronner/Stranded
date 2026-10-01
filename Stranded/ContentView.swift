import SwiftUI
import FoundationModels

struct ContentView: View {
	@State private var text = ""
	@State private var prompt = ""
	@State private var isThinking = false
#if DEBUG
	@State private var showRawEntries = false
#endif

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
				Ship.current.tick()
				try await Assistant.session.respond(to: "\(prompt)")
			} catch {
				print(error.localizedDescription, error)
			}
		}
		.toolbar {
#if DEBUG
			Button("Raw entries", systemImage: "list.bullet.rectangle") {
				showRawEntries = true
			}
			.help("Show the raw transcript entries")
#endif
		}
#if DEBUG
		.sheet(isPresented: $showRawEntries) {
			RawEntriesView(session: Assistant.session)
		}
#endif
	}
}

// MARK: - Transcript

private struct TranscriptView: View {
	let transcript: Transcript

	var body: some View {
		List(transcript) { entry in
			EntryView(entry: entry)
				.listRowSeparator(.hidden)
		}
		.listStyle(.plain)
	}
}

/// Renders a single transcript entry according to its kind.
private struct EntryView: View {
	let entry: Transcript.Entry

	var body: some View {
		switch entry {
		case let .instructions(instructions):
			InstructionsView(instructions: instructions)
		case let .prompt(prompt):
			PromptView(prompt: prompt)
		case let .response(response):
			ResponseView(response: response)
		case let .reasoning(reasoning):
			ReasoningView(reasoning: reasoning)
		case let .toolCalls(calls):
			ForEach(calls) { call in
				ToolCallView(call: call)
			}
		case let .toolOutput(output):
			ToolOutputView(output: output)
		case let .data(data):
			Text("data: \(String(describing: data))")
		@unknown default:
			EmptyView()
		}
	}
}

// MARK: - Conversation entries

private struct PromptView: View {
	let prompt: Transcript.Prompt

	var body: some View {
		Text(segmentsText(of: prompt.segments))
			.padding(.leading)
			.frame(maxWidth: .infinity, alignment: .trailing)
	}
}

private struct ResponseView: View {
	let response: Transcript.Response

	var body: some View {
		Text(segmentsText(of: response.segments))
			.padding(.trailing)
			.frame(maxWidth: .infinity, alignment: .leading)
	}
}

private struct ReasoningView: View {
	let reasoning: Transcript.Reasoning

	var body: some View {
		let text = segmentsText(of: reasoning.segments)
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
			switch call.toolName {
			case AirlockTool().name:
				AirlockToolCallView(arguments: call.arguments)
			case LifesystemTool().name:
				LifesystemToolCallView(arguments: call.arguments)
			case NavigationTool().name:
				NavigationToolCallView(arguments: call.arguments)
			case EnginesTool().name:
				EnginesToolCallView(arguments: call.arguments)
			case ReactorTool().name:
				ReactorToolCallView(arguments: call.arguments)
			case CargoTool().name:
				CargoToolCallView(arguments: call.arguments)
			default:
				GenericArgumentsView(arguments: call.arguments)
			}
		}
		.padding()
		.background(.quinary, in: .rect(cornerRadius: 10))
		.frame(maxWidth: .infinity, alignment: .leading)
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
					Text(navigation.isTraveling
						? "bound for \(navigation.destination?.name ?? "?") (\(navigation.eta)h)"
						: (navigation.station.map { "docked at \($0.name)" } ?? "system: \(navigation.system.name)"))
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

/// A card for an engine command, showing the requested command and the
/// engines' live throttle and fuel.
private struct EnginesToolCallView: View {
	let arguments: GeneratedContent

	var body: some View {
		if let args = try? arguments.value(EnginesTool.Arguments.self) {
			let engines = Ship.current.engines
			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Circle()
						.fill(engines.fuel > 0 ? Color.orange : Color.red)
						.frame(width: 10, height: 10)
					Text("Engines")
						.font(.callout.weight(.semibold))
					Spacer()
					Text("throttle \(Int(engines.throttle * 100))% · fuel \(Int(engines.fuel))")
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

/// A card for a reactor command, showing the requested command and the
/// reactor's live output against the ship's total demand.
private struct ReactorToolCallView: View {
	let arguments: GeneratedContent

	var body: some View {
		if let args = try? arguments.value(ReactorTool.Arguments.self) {
			let reactor = Ship.current.reactor
			let deficit = Ship.current.powerDemand > reactor.output
			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Circle()
						.fill(deficit ? Color.red : Color.green)
						.frame(width: 10, height: 10)
					Text("Reactor")
						.font(.callout.weight(.semibold))
					Spacer()
					Text("\(Int(reactor.output)) / \(Int(reactor.capacity)) · demand \(Int(Ship.current.powerDemand))")
						.font(.callout)
						.foregroundStyle(deficit ? .red : .secondary)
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

/// A card for a cargo command, showing the requested command and the
/// hold's live contents and the ship's credits.
private struct CargoToolCallView: View {
	let arguments: GeneratedContent

	var body: some View {
		if let args = try? arguments.value(CargoTool.Arguments.self) {
			let cargo = Ship.current.cargo
			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Circle()
						.fill(Color.teal)
						.frame(width: 10, height: 10)
					Text("Cargo")
						.font(.callout.weight(.semibold))
					Spacer()
					Text("\(cargo.items.count) items · \(Int(Ship.current.credits))cr")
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

#if DEBUG

// MARK: - Debug views

/// A dim, view of the developer-provided instructions.
private struct InstructionsView: View {
	let instructions: Transcript.Instructions

	var body: some View {
		DisclosureGroup {
			Text(segmentsText(of: instructions.segments))
				.font(.footnote)
				.foregroundStyle(.secondary)
		} label: {
			Label {
				Text("instructions")
					.font(.headline)
			} icon: {
				Image(systemName: "text.page")
			}
		}
		.monospaced()
		ForEach(instructions.toolDefinitions, id: \.name) { tool in
			DisclosureGroup {
				GenerationSchemaView(schema: tool.parameters)
					.font(.footnote)
			} label: {
				ToolDefinitionLabel(tool: tool)
			}
		}
	}
}

struct ToolDefinitionLabel: View {
	let tool: Transcript.ToolDefinition

	var body: some View {
		Label {
			Text(tool.name)
				.font(.headline)
			Text(tool.description)
				.font(.subheadline)
				.foregroundStyle(.secondary)
		} icon: {
			Image(systemName: "wrench.adjustable")
		}
		.monospaced()
	}
}

struct GenerationSchemaView: View {
	let schema: GenerationSchema

	var body: some View {
		Text(String(describing: schema))
			.monospaced()
	}
}

/// A debug sheet listing every transcript entry, including instructions,
/// in raw form.
private struct RawEntriesView: View {
	let session: LanguageModelSession
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		NavigationStack {
			List(Array(session.transcript.enumerated()), id: \.offset) { index, entry in
				Text("\(index): \(rawText(of: entry))")
					.font(.system(.footnote, design: .monospaced))
					.textSelection(.enabled)
			}
			.navigationTitle("Raw transcript entries")
			.toolbar {
				Button("Done") {
					dismiss()
				}
			}
		}
		.frame(minWidth: 500, minHeight: 400)
	}
}

/// A raw, debug-oriented textual rendering of a transcript entry.
private func rawText(of entry: Transcript.Entry) -> String {
	switch entry {
	case let .instructions(instructions):
		"instructions: \(segmentsText(of: instructions.segments))"
	case let .prompt(prompt):
		"prompt: \(segmentsText(of: prompt.segments))"
	case let .response(response):
		"response: \(segmentsText(of: response.segments))"
	case let .reasoning(reasoning):
		"reasoning: \(segmentsText(of: reasoning.segments))"
	case let .toolCalls(calls):
		"toolCalls:\n" + calls
			.map { call in "  \(call.toolName) \(call.arguments.jsonString)" }
			.joined(separator: "\n")
	case let .toolOutput(output):
		"toolOutput(\(output.toolName)): \(segmentsText(of: output.segments))"
	case let .data(data):
		"data: \(String(describing: data.contentType)) (\(data.content.count) bytes)"
	default:
		String(describing: entry)
	}
}

#endif

#Preview("Transcript") {
	let transcript = Transcript(entries: [
		.instructions(.init(
			segments: [
				.text(.init(content: "These are instructions"))
			],
			toolDefinitions: [
				.init(name: "airlock", description: "Manipulates airlocks.", parameters: AirlockTool.Arguments.generationSchema)
			])),
		.prompt(.init(
			segments: [
				.text(.init(content: "Open the cargo bay airlock"))
			])),
		.toolCalls(.init([
			.init(id: UUID().uuidString, toolName: "airlock", arguments: AirlockTool.Arguments(identifier: 1, command: .open).generatedContent),
		])),
		.toolOutput(.init(id: UUID().uuidString, toolName: "airlock", segments: [
			.text(.init(content: "airlock 1 (cargo bay) opened"))
		])),
		.response(.init(segments: [
			.text(.init(content: "The airlock was opened."))
		]))
	])
	TranscriptView(transcript: transcript)
}
