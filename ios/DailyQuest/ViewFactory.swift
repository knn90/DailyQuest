import Core
import ChecklistItem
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
        let store = SwiftDataChecklistItemStore(modelContainer: modelContainer)
        let service = LocalTodayService(
            store: store,
            onCompletionChanged: { WidgetCenter.shared.reloadAllTimelines() }
        )
        return TodayViewModel(service: service, dayChanges: { SystemDayChanges.stream() })
    }

    func makeOnboardingView(onFinish: @escaping () -> Void) -> some View {
        let service = LocalOnboardingService(
            store: SwiftDataChecklistItemStore(modelContainer: modelContainer),
            preferences: UserDefaultsPreferencesStore(),
            onChecklistItemsSeeded: { WidgetCenter.shared.reloadAllTimelines() }
        )
        let viewModel = OnboardingViewModel(
            service: service,
            reminders: OnboardingReminders(scheduler: reminderScheduler)
        )
        return OnboardingView(viewModel: viewModel, onFinish: onFinish)
    }

    func makeChecklistItemView(
        mode: ChecklistItemViewModel.Mode,
        onClose: @escaping () -> Void
    ) -> some View {
        let store = SwiftDataChecklistItemStore(modelContainer: modelContainer)
        let detailService = LocalChecklistItemDetailService(store: store, calendar: .autoupdatingCurrent)
        let editorService = LocalChecklistItemEditorService(store: store, onEvent: makeChecklistItemEditorOnEvent())
        return ChecklistItemView(
            viewModel: ChecklistItemViewModel(
                mode: mode,
                detailService: detailService,
                editorService: editorService,
                notificationPermission: ChecklistItemReminders(scheduler: reminderScheduler, modelContainer: modelContainer),
                calendar: .autoupdatingCurrent
            ),
            onClose: onClose
        )
    }

    func archiveChecklistItem(id: UUID) async {
        let service = LocalChecklistItemEditorService(
            store: SwiftDataChecklistItemStore(modelContainer: modelContainer),
            onEvent: makeChecklistItemEditorOnEvent()
        )
        try? await service.archive(id: id)
    }

    func deleteChecklistItem(id: UUID) async {
        let service = LocalChecklistItemEditorService(
            store: SwiftDataChecklistItemStore(modelContainer: modelContainer),
            onEvent: makeChecklistItemEditorOnEvent()
        )
        try? await service.delete(id: id)
    }

    /// Reschedules reminders for every active task. Runs once when the main flow appears (the OS can
    /// drop pending notifications). Never asks for notification permission: that waits until the user
    /// switches `Remind me` on.
    func syncRemindersOnLaunch() async {
        let store = SwiftDataChecklistItemStore(modelContainer: modelContainer)
        let checklistItems = (try? await store.fetchActiveChecklistItems()) ?? []
        await reminderScheduler.rescheduleAll(for: checklistItems)
    }

    /// Routes task-editor events to the reminder scheduler and refreshes the widget. Captures only
    /// the `Sendable` scheduler (never `self`/`@MainActor` state), since the callback may fire off the
    /// main actor.
    ///
    /// Best-effort and unordered by design: `onEvent` is synchronous, so each event is handled in a
    /// detached `Task`. Scheduling is idempotent (cancel-then-add) and `syncRemindersOnLaunch` is the
    /// recovery path, so a dropped or out-of-order update self-heals on next launch. If strict
    /// per-task ordering is ever required, serialize reminder mutations behind an actor.
    private func makeChecklistItemEditorOnEvent() -> @Sendable (ChecklistItemEditorEvent) -> Void {
        let scheduler = reminderScheduler
        return { event in
            // Any create/update/archive/delete can change today's set — refresh the widget.
            WidgetCenter.shared.reloadAllTimelines()
            Task {
                switch event {
                case let .created(checklistItem), let .updated(checklistItem):
                    await scheduler.schedule(for: checklistItem)
                case let .archived(id), let .deleted(id):
                    await scheduler.cancel(checklistItemId: id)
                }
            }
        }
    }

}

/// Adapts the app's `ReminderScheduler` to the reminder capability onboarding depends on, keeping the
/// Onboarding module free of any Reminders import.
private struct OnboardingReminders: OnboardingReminderScheduling {
    let scheduler: ReminderScheduler

    func requestAuthorization() async -> Bool {
        await scheduler.requestAuthorization()
    }

    func schedule(for checklistItems: [ChecklistItem]) async {
        await scheduler.rescheduleAll(for: checklistItems)
    }
}

/// Adapts the app's `ReminderScheduler` to the notification permission the task editor depends on,
/// keeping the ChecklistItem module free of any Reminders import.
private struct ChecklistItemReminders: ChecklistItemNotificationPermission {
    let scheduler: ReminderScheduler
    let modelContainer: ModelContainer

    func notificationPermission() async -> NotificationPermission {
        await scheduler.notificationPermission()
    }

    /// Once granted, reschedules every active task so Cue times kept while permission was missing
    /// (e.g. Starter tasks after `Maybe later`) fire without waiting for the next launch.
    func requestAuthorization() async -> Bool {
        guard await scheduler.requestAuthorization() else { return false }
        let store = SwiftDataChecklistItemStore(modelContainer: modelContainer)
        let checklistItems = (try? await store.fetchActiveChecklistItems()) ?? []
        await scheduler.rescheduleAll(for: checklistItems)
        return true
    }
}

#if DEBUG
extension ViewFactory {
    static var preview: ViewFactory {
        ViewFactory(modelContainer: try! ModelContainerFactory.make(inMemory: true))
    }
}
#endif
