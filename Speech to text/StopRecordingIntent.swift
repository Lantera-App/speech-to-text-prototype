//
//  StopRecordingIntent.swift
//  Speech to text
//
//  Created by FWZ on 20/10/25.
//

import AppIntents
import Foundation
import ActivityKit

// ⚠️ Make sure this file is a member of BOTH your main app and widget targets.

// ⬇️ REPLACE with your App Group ID
private let sharedAppGroupID = "group.fatih.Speech-to-text"
private let userDidRequestStopKey = "userDidRequestStop"

struct StopRecordingIntent: AppIntent {
    static var title: LocalizedStringResource = "Stop Recording"

    @Parameter(title: "Activity ID")
    var activityID: String

    init() { }

    init(activityID: String) {
        self.activityID = activityID
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        // 1) Set the flag in shared defaults so the app can stop the recorder when active
        if let sharedDefaults = UserDefaults(suiteName: sharedAppGroupID) {
            sharedDefaults.setValue(true, forKey: userDidRequestStopKey)
        } else {
            print("StopRecordingIntent: Failed to access shared defaults")
        }

        // 2) End the specific Live Activity immediately for visual feedback
        //    This does not stop the microphone (that requires the app),
        //    but it ensures the UI reflects the stop request right away.
        if let uuid = UUID(uuidString: activityID) {
            let activities = Activity<Speech_to_text_WidgetAttributes>.activities
            if let activity = activities.first(where: { $0.attributes.id == activityID }) {
                let final = Speech_to_text_WidgetAttributes.ContentState(
                    isRecording: false,
                    startDate: activity.content.state.startDate,
                    waveformSamples: []
                )
                await activity.end(using: final, dismissalPolicy: ActivityUIDismissalPolicy.immediate)
            } else {
                // Fallback: try by system activity ID if attributes not matched
                if let activity = activities.first(where: { $0.id == uuid.uuidString }) {
                    let final = Speech_to_text_WidgetAttributes.ContentState(
                        isRecording: false,
                        startDate: activity.content.state.startDate,
                        waveformSamples: []
                    )
                    await activity.end(using: final, dismissalPolicy: ActivityUIDismissalPolicy.immediate)
                }
            }
        }

        return .result()
    }
}

