import Testing
import Foundation
import Core
@testable import Reminders
import CoreTestSupport

@Suite("ReminderSync")
struct ReminderSyncTests {
    @Test("launch reschedules Reminders for every active task without asking for permission")
    func launchReschedulesAllWithoutRequesting() async {
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let cueless = makeChecklistItem(title: "Stretch", cueTime: nil)
        let (sut, spy) = makeSUT(permission: .notDetermined, activeChecklistItems: [cued, cueless])

        await sut.syncOnLaunch()

        #expect(spy.scheduledChecklistItemIds == [cued.id])
        #expect(spy.cancelledChecklistItemIds == [cueless.id])
        #expect(spy.authorizationCallCount == 0)
    }

    @Test("becoming active after permission turned allowed reschedules Reminders for every active task", arguments: [NotificationPermission.notDetermined, .denied])
    func becomingActiveAfterPermissionTurnedAllowedReschedulesAll(before: NotificationPermission) async {
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let (sut, spy) = makeSUT(permission: before, activeChecklistItems: [cued])
        await sut.syncOnLaunch()
        spy.setPermission(.allowed)

        await sut.syncOnBecomingActive()

        #expect(spy.scheduledChecklistItemIds == [cued.id, cued.id])
        #expect(spy.authorizationCallCount == 0)
    }

    @Test("becoming active with permission unchanged doesn't reschedule", arguments: [NotificationPermission.notDetermined, .denied, .allowed])
    func becomingActiveWithPermissionUnchangedDoesNotReschedule(permission: NotificationPermission) async {
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let (sut, spy) = makeSUT(permission: permission, activeChecklistItems: [cued])
        await sut.syncOnLaunch()

        await sut.syncOnBecomingActive()

        #expect(spy.scheduledChecklistItemIds == [cued.id])
        #expect(spy.authorizationCallCount == 0)
    }

    @Test("becoming active after permission turned off doesn't reschedule")
    func becomingActiveAfterPermissionTurnedOffDoesNotReschedule() async {
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let (sut, spy) = makeSUT(permission: .allowed, activeChecklistItems: [cued])
        await sut.syncOnLaunch()
        spy.setPermission(.denied)

        await sut.syncOnBecomingActive()

        #expect(spy.scheduledChecklistItemIds == [cued.id])
    }

    @Test("Allow on the system prompt reschedules Reminders for every active task")
    func allowOnPromptReschedulesAll() async {
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let (sut, spy) = makeSUT(permission: .notDetermined, grants: true, activeChecklistItems: [cued])
        await sut.syncOnLaunch()

        let granted = await sut.requestAuthorization()

        #expect(granted)
        #expect(spy.authorizationCallCount == 1)
        #expect(spy.scheduledChecklistItemIds == [cued.id, cued.id])
    }

    @Test("Don't Allow on the system prompt doesn't reschedule")
    func dontAllowOnPromptDoesNotReschedule() async {
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let (sut, spy) = makeSUT(permission: .notDetermined, grants: false, activeChecklistItems: [cued])
        await sut.syncOnLaunch()

        let granted = await sut.requestAuthorization()

        #expect(!granted)
        #expect(spy.scheduledChecklistItemIds == [cued.id])
    }

    @Test("the app becoming active as the system prompt closes reschedules once, not twice")
    func becomingActiveAsPromptClosesReschedulesOnce() async {
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 21, minute: 0))
        let (sut, spy) = makeSUT(permission: .notDetermined, grants: true, activeChecklistItems: [cued])
        await sut.syncOnLaunch()
        spy.setPermission(.allowed)
        await sut.syncOnBecomingActive()

        _ = await sut.requestAuthorization()

        #expect(spy.scheduledChecklistItemIds == [cued.id, cued.id])
    }

    // MARK: - Helpers

    private func makeSUT(
        permission: NotificationPermission,
        grants: Bool = true,
        activeChecklistItems: [ChecklistItem] = []
    ) -> (sut: ReminderSync, spy: SpyReminderService) {
        let spy = SpyReminderService(permission: permission, grants: grants)
        let sut = ReminderSync(
            scheduler: ReminderScheduler(service: spy),
            activeChecklistItems: { activeChecklistItems }
        )
        return (sut, spy)
    }

    private func makeChecklistItem(title: String, cueTime: DateComponents?) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: .everyDay, cueTime: cueTime, createdAt: Date(timeIntervalSince1970: 0))
    }
}

private final class SpyReminderService: ReminderService, @unchecked Sendable {
    private let lock = NSLock()
    private var scheduled: [ReminderRequest] = []
    private var cancelled: [UUID] = []
    private var authCalls = 0
    private var currentPermission: NotificationPermission
    private let grants: Bool

    init(permission: NotificationPermission, grants: Bool = true) {
        self.currentPermission = permission
        self.grants = grants
    }

    var scheduledChecklistItemIds: [UUID] { lock.withLock { scheduled.map(\.checklistItemId) } }
    var cancelledChecklistItemIds: [UUID] { lock.withLock { cancelled } }
    var authorizationCallCount: Int { lock.withLock { authCalls } }

    /// Stands in for the user changing permission outside the app, e.g. in the Settings app.
    func setPermission(_ permission: NotificationPermission) {
        lock.withLock { currentPermission = permission }
    }

    func requestAuthorization() async throws -> Bool {
        lock.withLock {
            authCalls += 1
            currentPermission = grants ? .allowed : .denied
        }
        return grants
    }

    func notificationPermission() async -> NotificationPermission {
        lock.withLock { currentPermission }
    }

    func schedule(_ request: ReminderRequest) async throws {
        lock.withLock { scheduled.append(request) }
    }

    func cancel(checklistItemId: UUID) async {
        lock.withLock { cancelled.append(checklistItemId) }
    }

    func pendingCount() async -> Int {
        lock.withLock { scheduled.count }
    }
}
