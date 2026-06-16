//
//  ContentView.swift
//  Ember
//
//  Created by abdul on 12/06/26.
//

import SwiftUI
import SwiftData
internal import Combine

struct ContentView: View {
    @State private var selectedTab: AppTab = .home
    @State private var isAddActionPresented = false
    @State private var timerPath: [TimerRoute] = []
    @AppStorage("focusPresetsData") private var focusPresetsData = ""
    @State private var presets: [FocusPreset] = []
    @State private var activePreset: FocusPreset?
    @State private var editingPreset: FocusPreset?
    @State private var isCreatePresetPresented = false
    @State private var isCompletionScreenPresented = false
    @State private var completedPresetName = "focus"
    @State private var totalFocusSeconds = 25 * 60
    @State private var remainingFocusSeconds = 15 * 60 + 38
    @State private var isFocusRunning = false

    var body: some View {
        ZStack(alignment: .bottom) {
            currentScreen
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if !isActiveFocusSession {
                CustomBottomBar(
                    selectedTab: $selectedTab,
                    timerLabel: timerTabTitle,
                    onAddTap: { isAddActionPresented = true }
                )
            }
        }
        .alert("Quick Add", isPresented: $isAddActionPresented) {
            Button("Dismiss", role: .cancel) { }
        } message: {
            Text("Connect this + action to To Do / Event creation flow next.")
        }
        .sheet(item: $editingPreset) { preset in
            PresetEditorSheet(initialPreset: preset) { savedPreset in
                upsertPreset(savedPreset)
            } onDelete: {
                deletePreset(preset)
            }
        }
        .sheet(isPresented: $isCreatePresetPresented) {
            PresetEditorSheet(initialPreset: nil) { savedPreset in
                addPreset(savedPreset)
            }
        }
        .onReceive(
            Timer.publish(every: 1, on: .main, in: .common).autoconnect()
        ) { _ in
            tickFocusTimer()
        }
        .onAppear {
            loadPresets()
        }
        .onChange(of: presets) { _, newValue in
            persistPresets(newValue)
        }
        .fullScreenCover(isPresented: $isCompletionScreenPresented) {
            FocusCompletionScreen(presetName: completedPresetName) {
                isCompletionScreenPresented = false
            }
        }
    }

    @ViewBuilder
    private var currentScreen: some View {
        switch selectedTab {
        case .home:
            NavigationStack {
                HomeScreenPlaceholder()
            }
        case .plan:
            NavigationStack {
                PlanScreenPlaceholder()
            }
        case .timer:
            NavigationStack(path: $timerPath) {
                FocusPresetsScreenView(
                    presets: presets,
                    onSelectPreset: startFocusSession,
                    onCreatePreset: {
                        isCreatePresetPresented = true
                    },
                    onEditPreset: { preset in
                        editingPreset = preset
                    }
                )
                .navigationDestination(for: TimerRoute.self) { route in
                    switch route {
                    case .activeSession:
                        TimerScreenView(
                            remainingSeconds: remainingFocusSeconds,
                            totalSeconds: totalFocusSeconds,
                            isRunning: isFocusRunning,
                            presetName: activePreset?.name ?? "focus",
                            onPauseForConfirmation: pauseFocusForConfirmation,
                            onResumeAfterConfirmation: resumeFocusAfterConfirmation,
                            onEndEarly: endFocusEarly
                        )
                    }
                }
            }
        }
    }

    private var formattedFocusTime: String {
        let minutes = remainingFocusSeconds / 60
        let seconds = remainingFocusSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var timerTabTitle: String {
        timerPath.contains(.activeSession) ? formattedFocusTime : "Timer"
    }

    private var isActiveFocusSession: Bool {
        selectedTab == .timer && timerPath.contains(.activeSession)
    }

    private func tickFocusTimer() {
        guard selectedTab == .timer, timerPath.contains(.activeSession), isFocusRunning, remainingFocusSeconds > 0 else {
            return
        }
        remainingFocusSeconds -= 1
        Task {
            await FocusLiveActivityManager.shared.update(
                totalSeconds: totalFocusSeconds,
                remainingSeconds: remainingFocusSeconds,
                isRunning: isFocusRunning,
                presetName: activePreset?.name ?? "Focus",
                emoji: activePreset?.emoji ?? ""
            )
        }
        if remainingFocusSeconds == 0 {
            isFocusRunning = false
            completedPresetName = (activePreset?.name ?? "focus").lowercased()
            timerPath.removeAll()
            Task {
                await FocusLiveActivityManager.shared.end()
            }
            isCompletionScreenPresented = true
        }
    }

    private func stopFocusTimer() {
        isFocusRunning = false
        remainingFocusSeconds = totalFocusSeconds
        Task {
            await FocusLiveActivityManager.shared.end()
        }
    }

    private func toggleFocusRunning() {
        guard remainingFocusSeconds > 0 else { return }
        isFocusRunning.toggle()
        Task {
            await FocusLiveActivityManager.shared.update(
                totalSeconds: totalFocusSeconds,
                remainingSeconds: remainingFocusSeconds,
                isRunning: isFocusRunning,
                presetName: activePreset?.name ?? "Focus",
                emoji: activePreset?.emoji ?? ""
            )
        }
    }

    private func startFocusSession(_ preset: FocusPreset) {
        activePreset = preset
        isCompletionScreenPresented = false
        totalFocusSeconds = preset.minutes * 60
        remainingFocusSeconds = totalFocusSeconds
        isFocusRunning = true
        timerPath = [.activeSession]
        Task {
            await FocusLiveActivityManager.shared.start(
                totalSeconds: totalFocusSeconds,
                remainingSeconds: remainingFocusSeconds,
                isRunning: isFocusRunning,
                presetName: preset.name,
                emoji: preset.emoji
            )
        }
    }

    private func closeActiveSession() {
        isFocusRunning = false
        timerPath.removeAll()
        Task {
            await FocusLiveActivityManager.shared.end()
        }
    }

    private func endFocusEarly() {
        isFocusRunning = false
        remainingFocusSeconds = totalFocusSeconds
        timerPath.removeAll()
        Task {
            await FocusLiveActivityManager.shared.end()
        }
    }

    private func pauseFocusForConfirmation() {
        guard isFocusRunning else { return }
        isFocusRunning = false
        Task {
            await FocusLiveActivityManager.shared.update(
                totalSeconds: totalFocusSeconds,
                remainingSeconds: remainingFocusSeconds,
                isRunning: false,
                presetName: activePreset?.name ?? "Focus",
                emoji: activePreset?.emoji ?? ""
            )
        }
    }

    private func resumeFocusAfterConfirmation() {
        guard !isFocusRunning, remainingFocusSeconds > 0, timerPath.contains(.activeSession) else { return }
        isFocusRunning = true
        Task {
            await FocusLiveActivityManager.shared.update(
                totalSeconds: totalFocusSeconds,
                remainingSeconds: remainingFocusSeconds,
                isRunning: true,
                presetName: activePreset?.name ?? "Focus",
                emoji: activePreset?.emoji ?? ""
            )
        }
    }

    private func upsertPreset(_ preset: FocusPreset) {
        if let index = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[index] = preset
            if activePreset?.id == preset.id {
                activePreset = preset
            }
        }
        presets = sortPresets(presets)
    }

    private func addPreset(_ preset: FocusPreset) {
        presets.append(preset)
        presets = sortPresets(presets)
    }

    private func deletePreset(_ preset: FocusPreset) {
        presets.removeAll { $0.id == preset.id }
        if activePreset?.id == preset.id {
            activePreset = nil
        }
        presets = sortPresets(presets)
    }

    private func loadPresets() {
        guard let data = focusPresetsData.data(using: .utf8),
              let stored = try? JSONDecoder().decode([FocusPreset].self, from: data) else {
            presets = defaultPresets
            return
        }
        presets = sortPresets(stored)
    }

    private func persistPresets(_ presets: [FocusPreset]) {
        guard let data = try? JSONEncoder().encode(presets),
              let encoded = String(data: data, encoding: .utf8) else {
            return
        }
        focusPresetsData = encoded
    }

    private func sortPresets(_ source: [FocusPreset]) -> [FocusPreset] {
        source.sorted {
            if $0.minutes == $1.minutes {
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            return $0.minutes < $1.minutes
        }
    }

    private var defaultPresets: [FocusPreset] {
        [
            FocusPreset(name: "Review", emoji: "✅", minutes: 5),
            FocusPreset(name: "Planning", emoji: "", minutes: 10),
            FocusPreset(name: "Meditation", emoji: "", minutes: 15),
            FocusPreset(name: "Workout", emoji: "", minutes: 20),
            FocusPreset(name: "Reading", emoji: "", minutes: 30),
        ]
    }
}

enum AppTab: Hashable {
    case home
    case plan
    case timer
}

private enum TimerRoute: Hashable {
    case activeSession
}

private struct HomeScreenPlaceholder: View {
    var body: some View {
        List {
            Section {
                Label("Home dashboard screen comes next", systemImage: "house.fill")
            }
        }
        .navigationTitle("Home")
    }
}

private struct PlanScreenPlaceholder: View {
    var body: some View {
        List {
            Section {
                Label("Planner day screen comes later", systemImage: "calendar")
            }
        }
        .navigationTitle("Plan")
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
