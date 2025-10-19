//
//  Speech_to_text_WidgetLiveActivity.swift
//  Speech to text Widget
//
//  Created by FWZ on 19/10/25.
//

import ActivityKit
import WidgetKit
import SwiftUI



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
                
                // Stop button via deep link
                Link(destination: URL(string: "app://rekam/stop?id=\(context.attributes.id)")!) {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color.white)
                        .padding(10)
                        .background(Circle().fill(Color.white.opacity(0.2)))
                        .accessibilityLabel("Stop recording")
                }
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
                    Image(systemName: "waveform")
                        .foregroundStyle(.white)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 6) {
                        Text(context.attributes.name)
                            .font(.headline)
                            .foregroundStyle(.white)
                        WaveformView(samples: context.state.waveformSamples)
                            .frame(height: 24)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(spacing: 6) {
                        Text(context.state.startDate, style: .timer)
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Link(destination: URL(string: "app://rekam/stop?id=\(context.attributes.id)")!) {
                            Label("Stop", systemImage: "stop.fill")
                                .labelStyle(.iconOnly)
                        }
                        .tint(.white)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    WaveformView(samples: context.state.waveformSamples)
                        .frame(height: 30)
                }
            } compactLeading: {
                Image(systemName: "waveform")
                    .foregroundStyle(.white)
            } compactTrailing: {
                Text(context.state.startDate, style: .timer)
                    .monospacedDigit()
                    .foregroundStyle(.white)
            } minimal: {
                Image(systemName: "waveform")
                    .foregroundStyle(.white)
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
