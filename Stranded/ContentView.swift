//
//  ContentView.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-03-24.
//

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

private struct TranscriptView: View {
	let transcript: Transcript

	var body: some View {
		List(transcript) { entry in
			Text(entry.description)
		}
	}
}

#Preview {
	ContentView()
		.padding()
}
