//
//  Speech_to_textApp.swift
//  Speech to text
//
//  Created by Kelvin Bong on 08/10/25.
//

import SwiftUI
import ActivityKit

@main
struct Speech_to_textApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    handleURL(url)
                }
        }
    }
}

// MARK: - Deep Link Handling
private func handleURL(_ url: URL) {
    // Expect app://rekam/stop?id=...
    guard url.scheme == "app",
          url.host == "rekam",
          url.path == "/stop",
          let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
          let idItem = comps.queryItems?.first(where: { $0.name == "id" }),
          let id = idItem.value else { return }

    Task {
        for activity in Activity<Speech_to_text_WidgetAttributes>.activities {
            if activity.attributes.id == id {
                let final = Speech_to_text_WidgetAttributes.ContentState(
                    isRecording: false,
                    startDate: activity.content.state.startDate,
                    waveformSamples: []
                )
                let content = ActivityContent(state: final, staleDate: .now)
                
                await activity.end(content, dismissalPolicy: .immediate)
            }
        }
    }
}
