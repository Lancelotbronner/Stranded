//
//  Terminal.swift
//  Stranded
//
//  Created by Christophe Bronner on 2026-03-24.
//

import SwiftUI

struct TerminalView: View {
	@State private var startDate = Date()

	var body: some View {
		VStack {
			GeometryReader { geo in
				ZStack {
					TimelineView(.animation) { _ in
						Image("someImage")
							.resizable()
							.scaledToFill()
							.blur(radius: 1.2)
							.layerEffect(
								ShaderLibrary.crtEffect(
									.float(-startDate.timeIntervalSinceNow),
									.float2(geo.size)
								),
								maxSampleOffset: .zero
							)
							.opacity(0.4)
					}
				}
				.overlay(
					Text("Some content")
						.fontWidth(.expanded)
						.fontWeight(.heavy)
						.minimumScaleFactor(0.5)
						.foregroundStyle(.white)
						.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
						.padding(24)
						.layerEffect(
							ShaderLibrary.crtEffect(
								.float(-startDate.timeIntervalSinceNow),
								.float2(geo.size)
							),
							maxSampleOffset: .zero
						)
				)
			}
			.aspectRatio(1, contentMode: .fit)

			Spacer()
		}
		.background(
			RadialGradient(stops: [
				.init(color: .white.opacity(0.2), location: 0),
				.init(color: .black, location: 1)
			], center: .center, startRadius: 10, endRadius: 1000)
		)
	}
}

#Preview {
	TerminalView()
}
