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

struct SaveHealthDataIntent: AppIntent {
    static var title: LocalizedStringResource = "Save Health Data"
    
    static var description = IntentDescription("Dictates text, finds a health metric (sugar or BP), and saves it to the app's data store.")
    
    static var openAppWhenRun: Bool = false
    
    @Parameter(title: "Dictated Text")
    var dictatedText: String
    
    init() {}
    
    init(dictatedText: String) {
        self.dictatedText = dictatedText
    }
    
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        guard let (type, value) = SharedDataProcess().detectHealth(in: dictatedText) else {
                let errorInfo: [String: Any] = [
                    NSLocalizedDescriptionKey: "Saya tidak dapat mendeteksi data gula darah atau tekanan darah.",
                    NSLocalizedFailureReasonErrorKey: "Data tidak terdeteksi."
                ]
                throw NSError(domain: "com.fatih.Speech-to-text.HealthIntentError", code: 100, userInfo: errorInfo)
            }
        
        let newItem = HealthDataItem(id: UUID(), date: Date(), value: value)
        var resultMessage = ""

        switch type {
        case .sugar:
            var arr = HealthDataStore.loadSugar()
            arr.insert(newItem, at: 0)
            HealthDataStore.saveSugar(arr)
            resultMessage = "Saved Blood Sugar: \(value)"
            
        case .bp:
            var arr = HealthDataStore.loadBP()
            arr.insert(newItem, at: 0)
            HealthDataStore.saveBP(arr)
            resultMessage = "Saved Blood Pressure: \(value)"
        }
        
        return .result(value: resultMessage)
    }
}

struct LanteraShortcuts: AppShortcutsProvider {
    
    static var appShortcuts: [AppShortcut] {
        // This creates your "Save Health Data" shortcut
        AppShortcut(
            // This is the intent it will run
            intent: SaveHealthDataIntent(),
            
            // These are the "trigger phrases" users can say to Siri
            // The \(.applicationName) part automatically inserts your app's name
            phrases: [
                "Save my health data with \(.applicationName)",
                "Catat data kesehatan di \(.applicationName)",
            ],
            
            // This is the clean name shown in the Shortcuts app gallery
            shortTitle: "Save Health Data",
            
            // A nice icon for the shortcut
            systemImageName: "heart.text.square.fill"
        )
        
        // You can add your other intent here, too!
        AppShortcut(
            intent: SaveHealthDataIntent(),
            phrases: [
                "Save a transcript to \(.applicationName)",
                "Buat transkrip di \(.applicationName)"
            ],
            shortTitle: "Save Transcript",
            systemImageName: "text.bubble.fill"
        )
    }
}


extension Logger {
    static let main = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "SpeechToTextApp",
        category: "General"
    )
}
