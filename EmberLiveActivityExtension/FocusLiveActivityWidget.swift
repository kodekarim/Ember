//
//  FocusLiveActivityWidget.swift
//  EmberLiveActivityExtension
//
//  Created by Codex on 16/06/26.
//

import ActivityKit
import SwiftUI
import WidgetKit

struct FocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusLiveActivityAttributes.self) { context in
            LockScreenFocusLiveActivityView(context: context)
                .activityBackgroundTint(Color(.systemGray6))
                .activitySystemActionForegroundColor(Color(.label))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.state.presetName, systemImage: "timer")
                        .font(.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.isRunning ? "Running" : "Paused")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(formatTimer(context.state.remainingSeconds))
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        if !context.state.emoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(context.state.emoji)
                                .font(.body)
                        }
                        Text(context.state.presetName)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Text(displayEmoji(context.state.emoji))
            } compactTrailing: {
                Text(formatTimer(context.state.remainingSeconds))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            } minimal: {
                Text(displayEmoji(context.state.emoji))
            }
        }
    }
}

private struct LockScreenFocusLiveActivityView: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>

    private var progress: Double {
        guard context.state.totalSeconds > 0 else { return 0 }
        return Double(context.state.remainingSeconds) / Double(context.state.totalSeconds)
    }

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color(.systemGray4), lineWidth: 8)
                    .frame(width: 72, height: 72)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        Color(red: 0.78, green: 0.74, blue: 0.98),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 72, height: 72)
            }

            VStack(alignment: .leading, spacing: 4) {
                if context.state.emoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(context.state.presetName)
                        .font(.headline)
                } else {
                    Text("\(context.state.emoji) \(context.state.presetName)")
                        .font(.headline)
                }
                Text(formatTimer(context.state.remainingSeconds))
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(context.state.isRunning ? "In progress" : "Paused")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

private func formatTimer(_ seconds: Int) -> String {
    let minutes = max(seconds, 0) / 60
    let remain = max(seconds, 0) % 60
    return String(format: "%02d:%02d", minutes, remain)
}

private func displayEmoji(_ emoji: String) -> String {
    let trimmed = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? "⏱️" : trimmed
}
