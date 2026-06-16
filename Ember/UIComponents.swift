//
//  UIComponents.swift
//  Ember
//
//  Created by Codex on 16/06/26.
//

import SwiftUI
internal import Combine

struct FocusPreset: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var emoji: String
    var minutes: Int

    init(id: UUID = UUID(), name: String, emoji: String, minutes: Int) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.minutes = minutes
    }
}

struct FocusPresetsScreenView: View {
    let presets: [FocusPreset]
    let onSelectPreset: (FocusPreset) -> Void
    let onCreatePreset: () -> Void
    let onEditPreset: (FocusPreset) -> Void

    @State private var isEditing = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        ZStack {
            Color(.systemGray6)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(presets) { preset in
                            Button {
                                guard !isEditing else { return }
                                onSelectPreset(preset)
                            } label: {
                                FocusPresetTile(preset: preset)
                            }
                            .buttonStyle(.plain)
                            .overlay(alignment: .topTrailing) {
                                if isEditing {
                                    Button {
                                        onEditPreset(preset)
                                    } label: {
                                        Image(systemName: "pencil")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(Color(.label))
                                            .frame(width: 24, height: 24)
                                            .background(Color(.systemBackground))
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .padding(8)
                                }
                            }
                        }

                        Button(action: onCreatePreset) {
                            AddPresetTile()
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer(minLength: 80)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("Focus Time")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isEditing ? "Done" : "Edit") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditing.toggle()
                    }
                }
            }
        }
    }
}

private struct FocusPresetTile: View {
    let preset: FocusPreset
    private var hasEmoji: Bool {
        !preset.emoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color(.systemGray5))
            .frame(height: 130)
            .overlay {
                VStack(spacing: 6) {
                    Text("\(preset.minutes)")
                        .font(.system(size: 40, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(.label))
                    Text("min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        if hasEmoji {
                            Text(preset.emoji)
                                .font(.system(size: 16))
                        }
                        Text(preset.name)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(.label))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
            }
    }
}

private struct AddPresetTile: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color(.systemGray5))
            .frame(height: 130)
            .overlay {
                VStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Color(.label))
                    Text("Add preset")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
    }
}

struct PresetEditorSheet: View {
    let initialPreset: FocusPreset?
    let onSave: (FocusPreset) -> Void
    let onDelete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var emoji: String
    @State private var minutes: Double

    init(
        initialPreset: FocusPreset?,
        onSave: @escaping (FocusPreset) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.initialPreset = initialPreset
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: initialPreset?.name ?? "")
        _emoji = State(initialValue: initialPreset?.emoji ?? "")
        _minutes = State(initialValue: Double(initialPreset?.minutes ?? 25))
    }

    private var sheetTitle: String {
        initialPreset == nil ? "New Preset" : "Edit Preset"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Personalization") {
                    TextField("Name (Study, Reading...)", text: $name)
                    TextField("Emoji (optional)", text: $emoji)
                        .textInputAutocapitalization(.never)
                }
                Section("Timer") {
                    HStack {
                        Text("Minutes")
                        Spacer()
                        Text("\(Int(minutes)) min")
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $minutes, in: 1...180, step: 1)
                }
                if let onDelete {
                    Section {
                        Button("Delete Preset", role: .destructive) {
                            onDelete()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(sheetTitle)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let trimmedEmoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
                        let savedPreset = FocusPreset(
                            id: initialPreset?.id ?? UUID(),
                            name: trimmedName.isEmpty ? "Focus" : trimmedName,
                            emoji: trimmedEmoji.isEmpty ? "" : String(trimmedEmoji.prefix(2)),
                            minutes: Int(minutes)
                        )
                        onSave(savedPreset)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct CustomBottomBar: View {
    @Binding var selectedTab: AppTab
    let timerLabel: String
    let onAddTap: () -> Void

    var body: some View {
        HStack {
            HStack(spacing: 6) {
                TabButton(
                    tab: .home,
                    selectedTab: $selectedTab,
                    title: "Home",
                    icon: "house"
                )
                TabButton(
                    tab: .plan,
                    selectedTab: $selectedTab,
                    title: "Plan",
                    icon: "checklist"
                )
                TabButton(
                    tab: .timer,
                    selectedTab: $selectedTab,
                    title: timerLabel,
                    icon: "timer"
                )
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
            .background(Color(.label))
            .clipShape(Capsule())

            Spacer(minLength: 12)

            Button(action: onAddTap) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color(.systemBackground))
                    .frame(width: 48, height: 48)
                    .background(Color(.label))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add")
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

private struct TabButton: View {
    let tab: AppTab
    @Binding var selectedTab: AppTab
    let title: String
    let icon: String

    private var isSelected: Bool {
        selectedTab == tab
    }

    var body: some View {
        Button {
            selectedTab = tab
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                if isSelected {
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                }
            }
            .foregroundStyle(isSelected ? Color(.label) : Color(.systemGray4))
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(isSelected ? Color(.systemBackground) : Color.clear)
            .clipShape(Capsule())
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct TimerScreenView: View {
    let remainingSeconds: Int
    let totalSeconds: Int
    let isRunning: Bool
    let presetName: String
    let onPauseForConfirmation: () -> Void
    let onResumeAfterConfirmation: () -> Void
    let onEndEarly: () -> Void
    @State private var showEndConfirmation = false
    @State private var wasRunningBeforeConfirmation = false
    @State private var motivationMessage = "You are building discipline one minute at a time."

    private var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        let elapsed = totalSeconds - remainingSeconds
        return Double(max(0, elapsed)) / Double(totalSeconds)
    }

    private var formattedRemaining: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var totalMinutesLabel: String {
        "\(max(totalSeconds / 60, 1))min"
    }

    private var estimatedFinishLabel: String {
        let finishDate = Date.now.addingTimeInterval(TimeInterval(max(remainingSeconds, 0)))
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "EST: \(formatter.string(from: finishDate))"
    }

    private let motivationPool = [
        "Small progress is still progress.",
        "Protect your attention. It is your superpower.",
        "Stay here. Finish this block strong.",
        "One focused session can change your day.",
        "Consistency beats intensity.",
        "Deep work now, freedom later.",
        "Your future self will thank you for this session.",
        "Focus is a muscle. This is your rep.",
        "One task. One timer. One win.",
        "You do not need motivation, just momentum.",
        "Every minute of focus compounds.",
        "Less noise, more results.",
        "Be where your feet are.",
        "Quiet mind, sharp output.",
        "Do the hard thing first.",
        "This block is building your discipline.",
        "Attention is your most valuable asset.",
        "Keep going, you are in the zone.",
        "A calm pace still gets you there.",
        "Show up for this moment.",
        "Finish this sprint with intention.",
        "No rush, just steady focus.",
        "You are closer than you think.",
        "Choose progress over perfection.",
        "Your work deserves full presence.",
        "One focused block beats hours of distraction.",
        "Stay with the process.",
        "Today is shaped by this choice.",
        "Keep your promise to yourself.",
        "Breathe, then continue.",
        "Effort now, ease later.",
        "You are training consistency.",
        "Focus turns ideas into outcomes.",
        "Distraction is expensive. Stay locked in.",
        "This is where real progress happens.",
        "Protect the next five minutes.",
        "You are doing better than you feel.",
        "Slow and focused is powerful.",
        "Complete this block and celebrate.",
        "Do not break the streak.",
        "Stay on task. You can do this.",
        "One step more. Then another.",
        "The goal is presence, not pressure.",
        "Small wins build big confidence.",
        "Keep your energy where it matters.",
        "Clarity comes after commitment.",
        "Give this task your best attention.",
        "Discipline is self-respect in action.",
        "Focus first. Everything else later.",
        "You are becoming who you said you would be.",
    ]

    var body: some View {
        GeometryReader { proxy in
            let ringSize = max(230, min(proxy.size.width - 70, 360))
            let timerFontSize = max(52, min(ringSize * 0.22, 84))

            ZStack {
                Color.black
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer(minLength: 40)

                    ZStack {
                        FocusTickRing(progress: progress, ringSize: ringSize)
                        VStack(spacing: 6) {
                            Text(presetName)
                                .font(.system(size: 20, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.48))

                            Text(formattedRemaining)
                                .font(.system(size: timerFontSize, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white)

                            Text(totalMinutesLabel)
                                .font(.system(size: 20, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.48))

                            Text(estimatedFinishLabel)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.48))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 20)

                    Text(motivationMessage)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 24)

                    Spacer(minLength: 40)

                    Text("long press to end early")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.4))
                        .contentShape(Rectangle())
                        .onLongPressGesture(minimumDuration: 1.0) {
                            wasRunningBeforeConfirmation = isRunning
                            onPauseForConfirmation()
                            showEndConfirmation = true
                        }
                        .padding(.bottom, 36)
                }
                .padding(.horizontal, 20)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            setRandomMotivation()
        }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
            setRandomMotivation()
        }
        .alert("End focus session?", isPresented: $showEndConfirmation) {
            Button("Stop", role: .destructive) {
                onEndEarly()
                wasRunningBeforeConfirmation = false
            }
            Button("Resume", role: .cancel) {
                if wasRunningBeforeConfirmation {
                    onResumeAfterConfirmation()
                }
                wasRunningBeforeConfirmation = false
            }
        } message: {
            Text("You can stop now or continue focusing.")
        }
    }

    private func setRandomMotivation() {
        if let candidate = motivationPool.randomElement() {
            motivationMessage = candidate
        }
    }
}

private struct FocusTickRing: View {
    let progress: Double
    let ringSize: CGFloat

    private let totalTicks = 60

    var body: some View {
        let tickHeight = ringSize * 0.08
        let tickWidth = max(3, ringSize * 0.012)
        let radius = ringSize / 2 - tickHeight / 2

        ZStack {
            ForEach(0..<totalTicks, id: \.self) { index in
                Capsule(style: .continuous)
                    .fill(color(for: index))
                    .frame(width: tickWidth, height: tickHeight)
                    .offset(y: -radius)
                    .rotationEffect(.degrees(Double(index) / Double(totalTicks) * 360))
            }
        }
        .frame(width: ringSize, height: ringSize)
    }

    private func color(for index: Int) -> Color {
        let normalized = Double(index + 1) / Double(totalTicks)
        if normalized <= progress {
            return Color(red: 0.56, green: 0.53, blue: 0.95)
        }
        return Color(red: 0.20, green: 0.20, blue: 0.28)
    }
}

struct FocusCompletionScreen: View {
    let presetName: String
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 84))
                    .foregroundStyle(Color(red: 0.56, green: 0.53, blue: 0.95))

                Text("Great Job!")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("You completed your \(presetName) timer.")
                    .font(.title3)
                    .foregroundStyle(Color.white.opacity(0.7))
                    .multilineTextAlignment(.center)

                Button("Back to presets", action: onContinue)
                    .font(.headline)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(Color(red: 0.56, green: 0.53, blue: 0.95))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .padding(.top, 12)
            }
            .padding(.horizontal, 24)
        }
    }
}
