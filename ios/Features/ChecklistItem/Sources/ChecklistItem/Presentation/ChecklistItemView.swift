import Core
import SwiftUI
import UIKit

@MainActor
public struct ChecklistItemView: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    // Owned here: the sheet's content closure re-creates the VM on every presenter re-render,
    // so `@State` (not `@Bindable`) keeps the first instance and its in-progress edits.
    @State private var viewModel: ChecklistItemViewModel
    private let onClose: () -> Void
    @State private var confirmingDelete = false

    public init(viewModel: ChecklistItemViewModel, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            Form {
                // Progress is only meaningful for an existing task; create mode omits it.
                if viewModel.isEditing {
                    StatsSection(
                        currentStreak: viewModel.currentStreak,
                        bestStreak: viewModel.bestStreak,
                        weeklyCompletionPercent: viewModel.weeklyCompletionPercent
                    )
                    HeatmapSection(points: viewModel.heatmapPoints)
                }
                DetailsSection(viewModel: viewModel)
                ScheduleSection(viewModel: viewModel)
                CueSection(viewModel: viewModel)
                if viewModel.isEditing {
                    Section {
                        Button(ChecklistItemCopy.archiveButton, action: archive)
                    }
                    Section {
                        Button(ChecklistItemCopy.deleteButton, role: .destructive) { confirmingDelete = true }
                    }
                }
            }
            .listSectionSpacing(.compact)
            .contentMargins(.top, theme.spacing.sm, for: .scrollContent)
            .confirmationDialog(
                DeleteChecklistItemConfirmation.title,
                isPresented: $confirmingDelete,
                titleVisibility: .visible
            ) {
                Button(ChecklistItemCopy.confirmDeleteButton, role: .destructive, action: delete)
                Button(ChecklistItemCopy.cancelButton, role: .cancel) {}
            } message: {
                Text(DeleteChecklistItemConfirmation.message)
            }
            .alert(
                ChecklistItemCopy.notificationsOffTitle,
                isPresented: Binding(
                    get: { viewModel.isNotificationsOffAlertPresented },
                    set: { if !$0 { viewModel.dismissNotificationsOffAlert() } }
                )
            ) {
                Button(ChecklistItemCopy.openSettingsButton, action: openNotificationSettings)
                Button(ChecklistItemCopy.notNowButton, role: .cancel) { viewModel.dismissNotificationsOffAlert() }
            } message: {
                Text(ChecklistItemCopy.notificationsOffMessage)
            }
            .navigationTitle(viewModel.isEditing ? ChecklistItemCopy.editTitle : ChecklistItemCopy.newTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(ChecklistItemCopy.cancelButton, action: onClose)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(ChecklistItemCopy.saveButton, action: save)
                        .disabled(!viewModel.isValid)
                }
            }
            .task { await viewModel.load() }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await viewModel.appDidBecomeActive() }
            }
        }
    }

    private func openNotificationSettings() {
        viewModel.openNotificationSettings()
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            openURL(url)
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
// Each section is a real `View` struct rather than a computed `some View` on `ChecklistItemView`: a struct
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
                StatTile(value: "\(currentStreak)", label: ChecklistItemCopy.currentStreak)
                StatTile(value: "\(bestStreak)", label: ChecklistItemCopy.bestStreak)
                StatTile(value: weeklyCompletionPercent.map { "\($0)%" } ?? ChecklistItemCopy.noCompletionRate, label: ChecklistItemCopy.lastSevenDays)
            }
        }
    }
}

private struct HeatmapSection: View {
    let points: [HeatmapDataPoint]

    var body: some View {
        Section(ChecklistItemCopy.heatmapHeader) {
            HeatmapView(points: points)
                // Full-bleed: the grid gets the sheet's whole width instead of the inset row gutter.
                .listRowInsets(EdgeInsets())
        }
    }
}

private struct DetailsSection: View {
    @Bindable var viewModel: ChecklistItemViewModel

    var body: some View {
        Section(ChecklistItemCopy.taskSectionHeader) {
            TextField(ChecklistItemCopy.titlePlaceholder, text: $viewModel.title)
            ValidationLabel(errors: viewModel.validationErrors, candidates: [.emptyTitle, .titleTooLong])
            TextField(ChecklistItemCopy.detailsPlaceholder, text: $viewModel.details)
        }
    }
}

private struct ScheduleSection: View {
    @Environment(\.theme) private var theme
    @Bindable var viewModel: ChecklistItemViewModel

    var body: some View {
        Section(ChecklistItemCopy.scheduleHeader) {
            ScheduleChipPicker(selected: viewModel.selectedChip, onSelect: viewModel.select)
            Stepper(viewModel.countLabel, value: $viewModel.count, in: Schedule.intervals)
            if viewModel.selectedChip == .weekly {
                WeekdayPicker(
                    isSelected: viewModel.isSelected,
                    onToggle: viewModel.toggle
                )
                ValidationLabel(errors: viewModel.validationErrors, candidates: [.noWeekdaySelected])
            }
            if viewModel.showsStartDay {
                DatePicker(ChecklistItemCopy.startsLabel, selection: $viewModel.startDate, displayedComponents: .date)
            }
            if viewModel.isNotScheduledToday {
                Text(ChecklistItemCopy.notScheduledToday)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.colors.textSecondary)
            }
        }
    }
}

private struct CueSection: View {
    @Bindable var viewModel: ChecklistItemViewModel

    var body: some View {
        Section(ChecklistItemCopy.reminderHeader) {
            Toggle(
                ChecklistItemCopy.remindMeToggle,
                isOn: Binding(
                    get: { viewModel.isRemindMeOn },
                    set: { isOn in Task { await viewModel.setRemindMe(isOn) } }
                )
            )
            if viewModel.isRemindMeOn {
                DatePicker(
                    ChecklistItemCopy.reminderTimeLabel,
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
    let errors: [ChecklistItemValidationError]
    let candidates: [ChecklistItemValidationError]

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

private struct ScheduleChipPicker: View {
    @Environment(\.theme) private var theme
    let selected: ScheduleChip?
    let onSelect: (ScheduleChip) -> Void

    var body: some View {
        HStack(spacing: theme.spacing.sm) {
            ForEach(ScheduleChip.allCases, id: \.self) { chip in
                let isSelected = chip == selected
                Button {
                    onSelect(chip)
                } label: {
                    Text(chip.title)
                        .font(theme.fonts.caption)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? theme.colors.accent : Color.clear)
                        )
                        .overlay {
                            if !isSelected {
                                Capsule(style: .continuous)
                                    .stroke(theme.colors.textSecondary.opacity(theme.opacities.hairline), lineWidth: 1)
                            }
                        }
                        .foregroundStyle(isSelected ? theme.colors.background : theme.colors.textPrimary)
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.vertical, theme.spacing.xs)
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
    ChecklistItemView(
        viewModel: ChecklistItemViewModel(
            mode: .create,
            detailService: PreviewChecklistItemDetailService(),
            editorService: PreviewChecklistItemEditorService(),
            notificationPermission: PreviewNotificationPermission(permission: .allowed)
        ),
        onClose: {}
    )
}

#Preview("Edit") {
    ChecklistItemView(
        viewModel: ChecklistItemViewModel(
            mode: .edit(PreviewChecklistItemDetailService.checklistItemId),
            detailService: PreviewChecklistItemDetailService(),
            editorService: PreviewChecklistItemEditorService(),
            notificationPermission: PreviewNotificationPermission(permission: .allowed)
        ),
        onClose: {}
    )
}

#Preview("Notifications off") {
    let viewModel = ChecklistItemViewModel(
        mode: .edit(PreviewChecklistItemDetailService.checklistItemId),
        detailService: PreviewChecklistItemDetailService(),
        editorService: PreviewChecklistItemEditorService(),
        notificationPermission: PreviewNotificationPermission(permission: .denied)
    )
    ChecklistItemView(viewModel: viewModel, onClose: {})
        // Switches `Remind me` on as the user would, which brings up the alert.
        .task { await viewModel.setRemindMe(true) }
}

private struct PreviewNotificationPermission: ChecklistItemNotificationPermission {
    let permission: NotificationPermission

    func notificationPermission() async -> NotificationPermission { permission }
    func requestAuthorization() async -> Bool { false }
}

private struct PreviewChecklistItemDetailService: ChecklistItemDetailService {
    static let checklistItemId = UUID()

    func checklistItem(id: UUID) async -> ChecklistItem? {
        let createdAt = Date(timeIntervalSinceNow: -120 * 86_400)
        return ChecklistItem(id: Self.checklistItemId, title: "Morning run", details: "runs every morning", schedule: .everyDay(from: CalendarDay(createdAt)), createdAt: createdAt)
    }

    func completions(forChecklistItemId id: UUID, from: Date, to: Date) async -> [ChecklistItemCompletion] {
        stride(from: 0, to: 120, by: 2).map {
            ChecklistItemCompletion(id: UUID(), checklistItemId: id, date: Date(timeIntervalSinceNow: -Double($0) * 86_400))
        }
    }
}

@MainActor
private final class PreviewChecklistItemEditorService: ChecklistItemEditorService {
    func fetch(id: UUID) async throws -> ChecklistItem? { nil }
    @discardableResult
    func create(_ draft: ChecklistItemDraft) async throws -> ChecklistItem {
        ChecklistItem(id: UUID(), title: draft.title, schedule: draft.schedule, createdAt: Date())
    }
    func update(_ checklistItem: ChecklistItem) async throws {}
    func archive(id: UUID) async throws {}
    func delete(id: UUID) async throws {}
}
#endif
