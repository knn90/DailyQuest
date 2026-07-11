import Core
import SwiftUI

@MainActor
public struct HabitEditView: View {
    @Bindable private var viewModel: HabitEditViewModel
    private let onClose: () -> Void
    @State private var confirmingDelete = false

    public init(viewModel: HabitEditViewModel, onClose: @escaping () -> Void) {
        self.viewModel = viewModel
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            Form {
                habitSection
                tinyVersionSection
                scheduleSection
                cueSection
                if viewModel.isEditing {
                    archiveSection
                    deleteSection
                }
            }
            .confirmationDialog(
                "Delete this habit?",
                isPresented: $confirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive, action: delete)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently removes the habit and its history. This can't be undone.")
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

    private var habitSection: some View {
        Section("Habit") {
            TextField("Title", text: $viewModel.title)
            TextField("I am the type of person who…", text: $viewModel.identityTag)
        }
    }

    private var tinyVersionSection: some View {
        Section("2-minute version") {
            TextField("What's the 2-minute version?", text: $viewModel.tinyVersion)
        }
    }

    private var scheduleSection: some View {
        Section("Schedule") {
            Toggle("Every day", isOn: $viewModel.isDaily)
            if !viewModel.isDaily {
                WeekdayPicker(
                    isSelected: viewModel.isSelected,
                    onToggle: viewModel.toggle
                )
            }
        }
    }

    private var cueSection: some View {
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

private struct WeekdayPicker: View {
    let isSelected: (Weekday) -> Bool
    let onToggle: (Weekday) -> Void

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            ForEach(Weekday.allCases, id: \.self) { day in
                let selected = isSelected(day)
                Button {
                    onToggle(day)
                } label: {
                    Text(Self.symbol(day))
                        .font(DesignSystem.Font.caption)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignSystem.Spacing.sm)
                        .background(
                            Circle()
                                .fill(selected ? DesignSystem.Color.accent : Color.clear)
                        )
                        .foregroundStyle(selected ? DesignSystem.Color.background : DesignSystem.Color.textPrimary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Self.accessibilityName(day))
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.vertical, DesignSystem.Spacing.xs)
    }

    private static func symbol(_ day: Weekday) -> String {
        Calendar.current.veryShortStandaloneWeekdaySymbols[day.rawValue - 1]
    }

    private static func accessibilityName(_ day: Weekday) -> String {
        Calendar.current.standaloneWeekdaySymbols[day.rawValue - 1]
    }
}

#if DEBUG
#Preview("Create") {
    HabitEditView(
        viewModel: HabitEditViewModel(mode: .create, service: PreviewHabitEditorService()),
        onClose: {}
    )
}

#Preview("Edit") {
    let id = UUID()
    let service = PreviewHabitEditorService()
    service.habit = Habit(
        id: id,
        title: "Read",
        identityTag: "A reader",
        tinyVersion: "One page",
        schedule: .weekdays([.monday, .wednesday, .friday]),
        cueTime: DateComponents(hour: 21, minute: 0),
        createdAt: Date()
    )
    return HabitEditView(
        viewModel: HabitEditViewModel(mode: .edit(id), service: service),
        onClose: {}
    )
}

@MainActor
private final class PreviewHabitEditorService: HabitEditorService {
    var habit: Habit?
    func fetch(id: UUID) async throws -> Habit? { habit }
    @discardableResult
    func create(_ draft: HabitDraft) async throws -> Habit {
        Habit(id: UUID(), title: draft.title, schedule: draft.schedule, createdAt: Date())
    }
    func update(_ habit: Habit) async throws {}
    func archive(id: UUID) async throws {}
    func delete(id: UUID) async throws {}
}
#endif
