//
//  Speech_to_text_WidgetLiveActivity.swift
//  Speech to text Widget
//
//  Created by FWZ on 19/10/25.
//

import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents



struct Speech_to_text_WidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: Speech_to_text_WidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            HStack(spacing: 12) {
                // Animated-like waveform using current samples
                WaveformView(samples: context.state.waveformSamples)
                    .frame(height: 28)
                    .frame(minWidth: 80)
                    .accessibilityLabel("Sound waveform")
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                    // Elapsed timer from startDate
                    Text(context.state.startDate, style: .timer)
                        .monospacedDigit()
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.9))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Stop button via App Intent with activity ID
                Button(intent: StopRecordingIntent(activityID: context.attributes.id)) {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.white)
                        .padding(10)
                        .background(Circle().fill(Color.white.opacity(0.2)))
                        .accessibilityLabel("Stop recording")
                }
                .buttonStyle(.plain)
                
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.blue)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .activityBackgroundTint(Color.blue)
            .activitySystemActionForegroundColor(Color.white)

        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        // Slim vertical meter bar
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(Color.white)
                            .frame(width: 3, height: 28)
                            .opacity(0.9)
                        // Compact waveform
                        WaveformView(samples: Array(context.state.waveformSamples.prefix(18)))
                            .frame(width: 120, height: 22)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    // Subtle dotted divider
                    HStack(spacing: 6) {
                        ForEach(0..<24, id: \.self) { _ in
                            Circle()
                                .fill(Color.white.opacity(0.25))
                                .frame(width: 3, height: 3)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    HStack(spacing: 10) {
                        // Concise timer
                        Text(context.state.startDate, style: .timer)
                            .monospacedDigit()
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                        // Stop button with white ring
                        Button(intent: StopRecordingIntent(activityID: context.attributes.id)) {
                            ZStack {
                                Circle()
                                    .strokeBorder(Color.white, lineWidth: 3)
                                    .frame(width: 36, height: 36)
                                Circle()
                                    .fill(Color.white.opacity(0.2))
                                    .frame(width: 36, height: 36)
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 22, height: 22)
                                    .overlay(
                                        Image(systemName: "stop.fill")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(Color.blue)
                                    )
                            }
                            .accessibilityLabel("Stop recording")
                        }
                        .buttonStyle(.plain)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    // Keep bottom area minimal/empty to avoid clutter
                    EmptyView()
                }
            } compactLeading: {
                WaveformView(samples: Array(context.state.waveformSamples.prefix(8)))
                    .frame(width: 24, height: 12)
            } compactTrailing: {
                HStack(spacing: 4) {
                    WaveformView(samples: Array(context.state.waveformSamples.suffix(6)))
                        .frame(width: 18, height: 10)
                    Text(context.state.startDate, style: .timer)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
            } minimal: {
                WaveformView(samples: Array(context.state.waveformSamples.prefix(6)))
                    .frame(width: 18, height: 10)
            }
            .keylineTint(Color.white)
        }
    }
}

private struct WaveformView: View {
    let samples: [CGFloat]
    
    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let width = geo.size.width
            let count = max(samples.count, 1)
            let barWidth = max(width / CGFloat(count * 2), 2)
            HStack(alignment: .center, spacing: barWidth) {
                ForEach(Array(samples.enumerated()), id: \.offset) { _, sample in
                    Capsule()
                        .fill(Color.white)
                        .frame(width: barWidth, height: max(2, min(height, height * sample)))
                        .animation(.easeInOut(duration: 0.2), value: samples)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }
}

//#Preview("Notification", as: .content, using: Speech_to_text_WidgetAttributes.preview) {
//   Speech_to_text_WidgetLiveActivity()
//} contentStates: {
//    Speech_to_text_WidgetAttributes.ContentState.smiley
//    Speech_to_text_WidgetAttributes.ContentState.starEyes
//}
