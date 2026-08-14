import Core
import SwiftUI

@MainActor
public struct HabitView: View {
    @Environment(\.theme) private var theme
    // Owned here: the sheet's content closure re-creates the VM on every presenter re-render,
    // so `@State` (not `@Bindable`) keeps the first instance and its in-progress edits.
    @State private var viewModel: HabitViewModel
    private let onClose: () -> Void
    @State private var confirmingDelete = false

    public init(viewModel: HabitViewModel, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            Form {
                // Progress is only meaningful for an existing habit; create mode omits it.
                if viewModel.isEditing {
                    StatsSection(
                        currentStreak: viewModel.currentStreak,
                        bestStreak: viewModel.bestStreak,
                        weeklyCompletionPercent: viewModel.weeklyCompletionPercent
                    )
                    HeatmapSection(points: viewModel.heatmapPoints)
                }
                DetailsSection(viewModel: viewModel)
                TinyVersionSection(viewModel: viewModel)
                ScheduleSection(viewModel: viewModel)
                CueSection(viewModel: viewModel)
                if viewModel.isEditing {
                    Section {
                        Button("Archive habit", action: archive)
                    }
                    Section {
                        Button("Delete habit", role: .destructive) { confirmingDelete = true }
                    }
                }
            }
            .listSectionSpacing(.compact)
            .contentMargins(.top, theme.spacing.sm, for: .scrollContent)
            .confirmationDialog(
                DeleteHabitConfirmation.title,
                isPresented: $confirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive, action: delete)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(DeleteHabitConfirmation.message)
            }
            .navigationTitle(viewModel.isEditing ? "Edit Habit" : "New Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onClose)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!viewModel.isValid)
                }
            }
            .task { await viewModel.load() }
        }
    }

    private func save() {
        Task {
            if await viewModel.save() { onClose() }
        }
    }

    private func archive() {
        Task {
            if await viewModel.archive() { onClose() }
        }
    }

    private func delete() {
        Task {
            if await viewModel.delete() { onClose() }
        }
    }
}

// MARK: - Sections
//
// Each section is a real `View` struct rather than a computed `some View` on `HabitView`: a struct
// lets SwiftUI skip a `body` whose inputs are unchanged, where a computed property re-runs on every
// parent update. The read-only sections take plain values so editing a field can't invalidate them;
// the editable ones take the view model and bind through `@Bindable`.

private struct StatsSection: View {
    @Environment(\.theme) private var theme
    let currentStreak: Int
    let bestStreak: Int
    let weeklyCompletionPercent: Int?

    var body: some View {
        Section {
            HStack(spacing: theme.spacing.md) {
                StatTile(value: "\(currentStreak)", label: "Current streak")
                StatTile(value: "\(bestStreak)", label: "Best streak")
                StatTile(value: weeklyCompletionPercent.map { "\($0)%" } ?? "—", label: "Last 7 days")
            }
        }
    }
}

private struct HeatmapSection: View {
    let points: [HeatmapDataPoint]

    var body: some View {
        Section("Last 18 weeks") {
            HeatmapView(points: points)
                // Full-bleed: the grid gets the sheet's whole width instead of the inset row gutter.
                .listRowInsets(EdgeInsets())
        }
    }
}

private struct DetailsSection: View {
    @Bindable var viewModel: HabitViewModel

    var body: some View {
        Section("Habit") {
            TextField("Title", text: $viewModel.title)
            ValidationLabel(errors: viewModel.validationErrors, candidates: [.emptyTitle, .titleTooLong])
            TextField("I am the type of person who…", text: $viewModel.identityTag)
        }
    }
}

private struct TinyVersionSection: View {
    @Bindable var viewModel: HabitViewModel

    var body: some View {
        Section("2-minute version") {
            TextField("What's the 2-minute version?", text: $viewModel.tinyVersion)
        }
    }
}

private struct ScheduleSection: View {
    @Environment(\.theme) private var theme
    @Bindable var viewModel: HabitViewModel

    var body: some View {
        Section("Schedule") {
            Toggle("Every day", isOn: $viewModel.isDaily)
            if !viewModel.isDaily {
                WeekdayPicker(
                    isSelected: viewModel.isSelected,
                    onToggle: viewModel.toggle
                )
                ValidationLabel(errors: viewModel.validationErrors, candidates: [.noWeekdaySelected])
            }
            if viewModel.isNotScheduledToday {
                Text("Not scheduled today")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.colors.textSecondary)
            }
        }
    }
}

private struct CueSection: View {
    @Bindable var viewModel: HabitViewModel

    var body: some View {
        Section("Reminder") {
            Toggle("Remind me", isOn: $viewModel.hasCueTime)
            if viewModel.hasCueTime {
                DatePicker(
                    "Time",
                    selection: $viewModel.cueDate,
                    displayedComponents: .hourAndMinute
                )
            }
        }
    }
}

/// Inline reason for a disabled Save, shown under the field that caused it.
private struct ValidationLabel: View {
    @Environment(\.theme) private var theme
    let errors: [HabitValidationError]
    let candidates: [HabitValidationError]

    var body: some View {
        if let error = errors.first(where: candidates.contains) {
            Text(error.message)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.colors.error)
        }
    }
}

private struct StatTile: View {
    @Environment(\.theme) private var theme
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: theme.spacing.xs) {
            Text(value)
                .font(theme.fonts.headline)
                .foregroundStyle(theme.colors.textPrimary)
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, theme.spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                .fill(theme.colors.checkFill.opacity(theme.opacities.tonalFill))
        )
    }
}

private struct WeekdayPicker: View {
    @Environment(\.theme) private var theme
    let isSelected: (Weekday) -> Bool
    let onToggle: (Weekday) -> Void

    var body: some View {
        HStack(spacing: theme.spacing.sm) {
            ForEach(Weekday.allCases, id: \.self) { day in
                let selected = isSelected(day)
                Button {
                    onToggle(day)
                } label: {
                    Text(Self.symbol(day))
                        .font(theme.fonts.caption)
                        // 44pt floor: `sm` padding alone left these chips ~32pt tall.
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(
                            Circle()
                                .fill(selected ? theme.colors.accent : Color.clear)
                        )
                        .foregroundStyle(selected ? theme.colors.background : theme.colors.textPrimary)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Self.accessibilityName(day))
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.vertical, theme.spacing.xs)
    }

    private static func symbol(_ day: Weekday) -> String {
        Calendar.current.veryShortStandaloneWeekdaySymbols[day.rawValue - 1]
    }

    private static func accessibilityName(_ day: Weekday) -> String {
        Calendar.current.standaloneWeekdaySymbols[day.rawValue - 1]
    }
}

#if DEBUG
import Foundation

#Preview("Create") {
    HabitView(
        viewModel: HabitViewModel(
            mode: .create,
            detailService: PreviewHabitDetailService(),
            editorService: PreviewHabitEditorService()
        ),
        onClose: {}
    )
}

#Preview("Edit") {
    HabitView(
        viewModel: HabitViewModel(
            mode: .edit(PreviewHabitDetailService.habitId),
            detailService: PreviewHabitDetailService(),
            editorService: PreviewHabitEditorService()
        ),
        onClose: {}
    )
}

private struct PreviewHabitDetailService: HabitDetailService {
    static let habitId = UUID()

    func habit(id: UUID) async -> Habit? {
        Habit(id: Self.habitId, title: "Morning run", identityTag: "runs every morning", schedule: .daily, createdAt: Date(timeIntervalSinceNow: -120 * 86_400))
    }

    func completions(forHabitId id: UUID, from: Date, to: Date) async -> [HabitCompletion] {
        stride(from: 0, to: 120, by: 2).map {
            HabitCompletion(id: UUID(), habitId: id, date: Date(timeIntervalSinceNow: -Double($0) * 86_400))
        }
    }
}

@MainActor
private final class PreviewHabitEditorService: HabitEditorService {
    func fetch(id: UUID) async throws -> Habit? { nil }
    @discardableResult
    func create(_ draft: HabitDraft) async throws -> Habit {
        Habit(id: UUID(), title: draft.title, schedule: draft.schedule, createdAt: Date())
    }
    func update(_ habit: Habit) async throws {}
    func archive(id: UUID) async throws {}
    func delete(id: UUID) async throws {}
}
#endif
