//
//  StopRecordingIntent.swift
//  Speech to text
//
//  Created by FWZ on 20/10/25.
//

import AppIntents
import Foundation
import ActivityKit
import os
import OSLog

private let sharedAppGroupID = "group.fatih.speechtotext"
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
        SharedDefaults.defaults.setValue(true, forKey: userDidRequestStopKey)
        Logger.main.info("Stop Intent: Set stop flag in UserDefaults.")
        
        let allActivities = Activity<Speech_to_text_WidgetAttributes>.activities
        
        guard let activity = allActivities.first(where: { $0.attributes.id == self.activityID }) else {
            
            Logger.main.error("Stop Intent: FAILED to find activity with ID: \(self.activityID)")
            Logger.main.error("Stop Intent: Currently running activities found: \(allActivities.map { $0.attributes.id })")
            return .result()
        }
        
        Logger.main.info("Stop Intent: SUCCESS. Found activity. Ending it now.")
        
        let finalState = Speech_to_text_WidgetAttributes.ContentState(
            isRecording: false,
            startDate: activity.content.state.startDate,
            waveformSamples: []
        )
        let finalContent = ActivityContent(state: finalState, staleDate: .now)
        
        await activity.end(finalContent, dismissalPolicy: .immediate)
        
        return .result()
    }
}

extension Logger {
    static let main = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "SpeechToTextApp",
        category: "General"
    )
}
