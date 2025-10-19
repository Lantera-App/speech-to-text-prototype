//
//  Speech_to_text_WidgetAttributes.swift
//  Speech to text
//
//  Created by FWZ on 19/10/25.
//

import Foundation
import ActivityKit

struct Speech_to_text_WidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var isRecording: Bool
        var startDate: Date
        var waveformSamples: [CGFloat]
        
        public init(isRecording: Bool, startDate: Date, waveformSamples: [CGFloat]) {
            self.isRecording = isRecording
            self.startDate = startDate
            self.waveformSamples = waveformSamples
        }
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
    var id: String
    
    init(name: String, id: String) {
        self.name = name
        self.id = id
    }
}
