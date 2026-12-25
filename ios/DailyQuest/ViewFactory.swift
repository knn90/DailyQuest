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
    private let reminderSync: ReminderSync

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        reminderSync = ReminderSync(scheduler: reminderScheduler) {
            let store = SwiftDataChecklistItemStore(modelContainer: modelContainer)
            return (try? await store.fetchActiveChecklistItems()) ?? []
        }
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
            notificationPermission: OnboardingReminders(sync: reminderSync)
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
                notificationPermission: ChecklistItemReminders(scheduler: reminderScheduler, sync: reminderSync),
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

    func syncRemindersOnLaunch() async {
        await reminderSync.syncOnLaunch()
    }

    func syncRemindersOnBecomingActive() async {
        await reminderSync.syncOnBecomingActive()
    }

    private func makeChecklistItemEditorOnEvent() -> @Sendable (ChecklistItemEditorEvent) -> Void {
        let sync = reminderSync
        return { _ in
            WidgetCenter.shared.reloadAllTimelines()
            Task { await sync.rescheduleAll() }
        }
    }
}

private struct OnboardingReminders: OnboardingNotificationPermission {
    let sync: ReminderSync

    func requestAuthorization() async -> Bool {
        await sync.requestAuthorization()
    }
}

private struct ChecklistItemReminders: ChecklistItemNotificationPermission {
    let scheduler: ReminderScheduler
    let sync: ReminderSync

    func notificationPermission() async -> NotificationPermission {
        await scheduler.notificationPermission()
    }

    func requestAuthorization() async -> Bool {
        await sync.requestAuthorization()
    }
}

#if DEBUG
extension ViewFactory {
    static var preview: ViewFactory {
        ViewFactory(modelContainer: try! ModelContainerFactory.make(inMemory: true))
    }
}
#endif
