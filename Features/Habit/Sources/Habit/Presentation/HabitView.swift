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
                    statsSection
                    heatmapSection
                }
                habitSection
                tinyVersionSection
                scheduleSection
                cueSection
                if viewModel.isEditing {
                    archiveSection
                    deleteSection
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

    private var statsSection: some View {
        Section {
            HStack(spacing: theme.spacing.md) {
                StatTile(value: "\(viewModel.currentStreak)", label: "Current streak")
                StatTile(value: "\(viewModel.bestStreak)", label: "Best streak")
                StatTile(value: viewModel.weeklyCompletionPercent.map { "\($0)%" } ?? "—", label: "Last 7 days")
            }
        }
    }

    private var heatmapSection: some View {
        Section("Last 18 weeks") {
            HeatmapView(points: viewModel.heatmapPoints)
                // Full-bleed: the grid gets the sheet's whole width instead of the inset row gutter.
                .listRowInsets(EdgeInsets())
        }
    }

    private var habitSection: some View {
        @Bindable var viewModel = viewModel
        return Section("Habit") {
            TextField("Title", text: $viewModel.title)
            errorLabel(for: [.emptyTitle, .titleTooLong])
            TextField("I am the type of person who…", text: $viewModel.identityTag)
        }
    }

    private var tinyVersionSection: some View {
        @Bindable var viewModel = viewModel
        return Section("2-minute version") {
            TextField("What's the 2-minute version?", text: $viewModel.tinyVersion)
        }
    }

    private var scheduleSection: some View {
        @Bindable var viewModel = viewModel
        return Section("Schedule") {
            Toggle("Every day", isOn: $viewModel.isDaily)
            if !viewModel.isDaily {
                WeekdayPicker(
                    isSelected: viewModel.isSelected,
                    onToggle: viewModel.toggle
                )
                errorLabel(for: [.noWeekdaySelected])
            }
            if viewModel.isNotScheduledToday {
                Text("Not scheduled today")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.colors.textSecondary)
            }
        }
    }

    /// Inline reason for a disabled Save, shown under the field that caused it.
    @ViewBuilder
    private func errorLabel(for candidates: [HabitValidationError]) -> some View {
        if let error = viewModel.validationErrors.first(where: candidates.contains) {
            Text(error.message)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.colors.error)
        }
    }

    private var cueSection: some View {
        @Bindable var viewModel = viewModel
        return Section("Reminder") {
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

    private var archiveSection: some View {
        Section {
            Button("Archive habit", action: archive)
        }
    }

    private var deleteSection: some View {
        Section {
            Button("Delete habit", role: .destructive) { confirmingDelete = true }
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
                .fill(theme.colors.checkFill.opacity(0.4))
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
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, theme.spacing.sm)
                        .background(
                            Circle()
                                .fill(selected ? theme.colors.accent : Color.clear)
                        )
                        .foregroundStyle(selected ? theme.colors.background : theme.colors.textPrimary)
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
