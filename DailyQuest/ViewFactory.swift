import Core
import HabitDetail
import HabitEditor
import Onboarding
import Reminders
import SwiftData
import SwiftUI
import Today
import WidgetKit

@MainActor
struct ViewFactory {
    private let modelContainer: ModelContainer
    private let reminderScheduler = ReminderScheduler(service: UNNotificationReminderService())

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func makeTodayViewModel() -> TodayViewModel {
        let store = SwiftDataHabitStore(modelContainer: modelContainer)
        let service = LocalTodayService(
            store: store,
            onCompletionChanged: { WidgetCenter.shared.reloadAllTimelines() }
        )
        return TodayViewModel(service: service)
    }

    func makeOnboardingView(onFinish: @escaping () -> Void) -> some View {
        let service = LocalOnboardingService(
            store: SwiftDataHabitStore(modelContainer: modelContainer),
            preferences: UserDefaultsPreferencesStore(),
            onHabitsSeeded: { WidgetCenter.shared.reloadAllTimelines() }
        )
        let viewModel = OnboardingViewModel(
            service: service,
            reminders: OnboardingReminders(scheduler: reminderScheduler)
        )
        return OnboardingView(viewModel: viewModel, onFinish: onFinish)
    }

    func makeHabitEditView(
        mode: HabitEditViewModel.Mode,
        onClose: @escaping () -> Void
    ) -> some View {
        let service = LocalHabitEditorService(
            store: SwiftDataHabitStore(modelContainer: modelContainer),
            onEvent: makeHabitEditorOnEvent()
        )
        return HabitEditView(
            viewModel: HabitEditViewModel(mode: mode, service: service),
            onClose: onClose
        )
    }

    func archiveHabit(id: UUID) async {
        let service = LocalHabitEditorService(
            store: SwiftDataHabitStore(modelContainer: modelContainer),
            onEvent: makeHabitEditorOnEvent()
        )
        try? await service.archive(id: id)
    }

    func deleteHabit(id: UUID) async {
        let service = LocalHabitEditorService(
            store: SwiftDataHabitStore(modelContainer: modelContainer),
            onEvent: makeHabitEditorOnEvent()
        )
        try? await service.delete(id: id)
    }

    /// Requests notification authorization and reschedules reminders for every active habit.
    /// Runs once when the main flow appears (the OS can drop pending notifications).
    func syncRemindersOnLaunch() async {
        _ = await reminderScheduler.requestAuthorization()
        let store = SwiftDataHabitStore(modelContainer: modelContainer)
        let habits = (try? await store.fetchActiveHabits()) ?? []
        await reminderScheduler.rescheduleAll(for: habits)
    }

    /// Routes habit-editor events to the reminder scheduler and refreshes the widget. Captures only
    /// the `Sendable` scheduler (never `self`/`@MainActor` state), since the callback may fire off the
    /// main actor.
    ///
    /// Best-effort and unordered by design: `onEvent` is synchronous, so each event is handled in a
    /// detached `Task`. Scheduling is idempotent (cancel-then-add) and `syncRemindersOnLaunch` is the
    /// recovery path, so a dropped or out-of-order update self-heals on next launch. If strict
    /// per-habit ordering is ever required, serialize reminder mutations behind an actor.
    private func makeHabitEditorOnEvent() -> @Sendable (HabitEditorEvent) -> Void {
        let scheduler = reminderScheduler
        return { event in
            // Any create/update/archive/delete can change today's set — refresh the widget.
            WidgetCenter.shared.reloadAllTimelines()
            Task {
                switch event {
                case let .created(habit), let .updated(habit):
                    await scheduler.schedule(for: habit)
                case let .archived(id), let .deleted(id):
                    await scheduler.cancel(habitId: id)
                }
            }
        }
    }

    func makeHabitDetailView(habitId: UUID) -> some View {
        let service = LocalHabitDetailService(store: SwiftDataHabitStore(modelContainer: modelContainer))
        return HabitDetailView(viewModel: HabitDetailViewModel(habitId: habitId, service: service))
    }
}

/// Adapts the app's `ReminderScheduler` to the reminder capability onboarding depends on, keeping the
/// Onboarding module free of any Reminders import.
private struct OnboardingReminders: OnboardingReminderScheduling {
    let scheduler: ReminderScheduler

    func requestAuthorization() async -> Bool {
        await scheduler.requestAuthorization()
    }

    func schedule(for habits: [Habit]) async {
        await scheduler.rescheduleAll(for: habits)
    }
}

#if DEBUG
extension ViewFactory {
    static var preview: ViewFactory {
        ViewFactory(modelContainer: try! ModelContainerFactory.make(inMemory: true))
    }
}
#endif
