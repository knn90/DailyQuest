import Testing
import Foundation
import Core
@testable import Reminders
import CoreTestSupport

@Suite("ReminderScheduler")
struct ReminderSchedulerTests {
    @Test("schedule(for:) schedules the mapped request when the task has a cue time")
    func scheduleWithCueSchedules() async throws {
        let (sut, spy) = makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 8, minute: 0))

        await sut.schedule(for: checklistItem)

        #expect(spy.scheduledRequests == [try #require(ReminderRequest(checklistItem: checklistItem))])
        #expect(spy.cancelledChecklistItemIds.isEmpty)
    }

    @Test("schedule(for:) cancels instead when the task has no cue time")
    func scheduleWithoutCueCancels() async {
        let (sut, spy) = makeSUT()
        let checklistItem = makeChecklistItem(title: "Read", cueTime: nil)

        await sut.schedule(for: checklistItem)

        #expect(spy.scheduledRequests.isEmpty)
        #expect(spy.cancelledChecklistItemIds == [checklistItem.id])
    }

    @Test("cancel(checklistItemId:) forwards to the service")
    func cancelForwards() async {
        let (sut, spy) = makeSUT()
        let id = UUID()

        await sut.cancel(checklistItemId: id)

        #expect(spy.cancelledChecklistItemIds == [id])
    }

    @Test("rescheduleAll schedules cued tasks and cancels cue-less ones")
    func rescheduleAllMixed() async {
        let (sut, spy) = makeSUT()
        let cued = makeChecklistItem(title: "Read", cueTime: DateComponents(hour: 8, minute: 0))
        let cueless = makeChecklistItem(title: "Stretch", cueTime: nil)

        await sut.rescheduleAll(for: [cued, cueless])

        #expect(spy.scheduledRequests.map(\.checklistItemId) == [cued.id])
        #expect(spy.cancelledChecklistItemIds == [cueless.id])
    }

    @Test("requestAuthorization returns the service result")
    func requestAuthorizationReturnsResult() async {
        let (sut, spy) = makeSUT(authResult: .success(true))

        let granted = await sut.requestAuthorization()

        #expect(granted == true)
        #expect(spy.authorizationCallCount == 1)
    }

    @Test("requestAuthorization returns false when the service throws")
    func requestAuthorizationFalseOnThrow() async {
        let (sut, _) = makeSUT(authResult: .failure(SpyError.denied))

        let granted = await sut.requestAuthorization()

        #expect(granted == false)
    }

    @Test("notificationPermission returns the service's permission without requesting it")
    func notificationPermissionReturnsServicePermission() async {
        let (sut, spy) = makeSUT(permission: .denied)

        let permission = await sut.notificationPermission()

        #expect(permission == .denied)
        #expect(spy.authorizationCallCount == 0)
    }

    // MARK: - Helpers

    private func makeSUT(
        authResult: Result<Bool, Error> = .success(true),
        permission: NotificationPermission = .allowed
    ) -> (sut: ReminderScheduler, spy: SpyReminderService) {
        let spy = SpyReminderService(authResult: authResult, permission: permission)
        return (ReminderScheduler(service: spy), spy)
    }

    private func makeChecklistItem(title: String, cueTime: DateComponents?) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: .everyDay, cueTime: cueTime, createdAt: Date(timeIntervalSince1970: 0))
    }
}

private enum SpyError: Error { case denied }

private final class SpyReminderService: ReminderService, @unchecked Sendable {
    private let lock = NSLock()
    private var scheduled: [ReminderRequest] = []
    private var cancelled: [UUID] = []
    private var authCalls = 0
    private let authResult: Result<Bool, Error>
    private let permission: NotificationPermission

    init(authResult: Result<Bool, Error> = .success(true), permission: NotificationPermission = .allowed) {
        self.authResult = authResult
        self.permission = permission
    }

    var scheduledRequests: [ReminderRequest] { lock.withLock { scheduled } }
    var cancelledChecklistItemIds: [UUID] { lock.withLock { cancelled } }
    var authorizationCallCount: Int { lock.withLock { authCalls } }

    func requestAuthorization() async throws -> Bool {
        lock.withLock { authCalls += 1 }
        return try authResult.get()
    }

    func notificationPermission() async -> NotificationPermission {
        permission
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
