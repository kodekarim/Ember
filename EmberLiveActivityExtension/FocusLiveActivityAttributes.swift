//
//  FocusLiveActivityAttributes.swift
//  EmberLiveActivityExtension
//
//  Created by Codex on 16/06/26.
//

import ActivityKit

struct FocusLiveActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var remainingSeconds: Int
        var totalSeconds: Int
        var isRunning: Bool
        var presetName: String
        var emoji: String
    }

    var title: String
}
