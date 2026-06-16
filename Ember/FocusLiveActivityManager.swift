//
//  FocusLiveActivityManager.swift
//  Ember
//
//  Created by Codex on 16/06/26.
//

import ActivityKit
import Foundation

@MainActor
final class FocusLiveActivityManager {
    static let shared = FocusLiveActivityManager()

    private var activity: Activity<FocusLiveActivityAttributes>?

    private init() {}

    func start(
        totalSeconds: Int,
        remainingSeconds: Int,
        isRunning: Bool,
        presetName: String,
        emoji: String
    ) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        if let activeActivity = activity {
            await activeActivity.end(nil, dismissalPolicy: .immediate)
            activity = nil
        }

        let attributes = FocusLiveActivityAttributes(title: "Focus Timer")
        let contentState = FocusLiveActivityAttributes.ContentState(
            remainingSeconds: remainingSeconds,
            totalSeconds: totalSeconds,
            isRunning: isRunning,
            presetName: presetName,
            emoji: emoji
        )

        do {
            activity = try Activity.request(
                attributes: attributes,
                content: .init(state: contentState, staleDate: nil),
                pushType: nil
            )
        } catch {
            // Keep app flow working even if Live Activity request fails.
        }
    }

    func update(
        totalSeconds: Int,
        remainingSeconds: Int,
        isRunning: Bool,
        presetName: String,
        emoji: String
    ) async {
        guard let activeActivity = activity else { return }
        let contentState = FocusLiveActivityAttributes.ContentState(
            remainingSeconds: remainingSeconds,
            totalSeconds: totalSeconds,
            isRunning: isRunning,
            presetName: presetName,
            emoji: emoji
        )
        await activeActivity.update(.init(state: contentState, staleDate: nil))
    }

    func end() async {
        guard let activeActivity = activity else { return }
        await activeActivity.end(nil, dismissalPolicy: .immediate)
        activity = nil
    }
}
