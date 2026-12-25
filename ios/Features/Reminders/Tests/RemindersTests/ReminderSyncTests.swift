import Testing
import Foundation
import Core
@testable import Reminders
import CoreTestSupport

@Suite("ReminderSync")
struct ReminderSyncTests {
    @Test("launch re-plans every Task without asking for permission")
    func launchReplansWithoutAsking() async {
        let items = [makeChecklistItem(title: "Read"), makeChecklistItem(title: "Run")]
        let (sut, spy) = makeSUT(permission: .notDetermined, activeChecklistItems: { items })

        await sut.syncOnLaunch()

        #expect(spy.replacedTitles == [["Read", "Run"]])
        #expect(spy.authorizationCallCount == 0)
    }

    @Test("becoming active re-plans every Task without asking for permission", arguments: [NotificationPermission.notDetermined, .denied, .allowed])
    func becomingActiveReplans(permission: NotificationPermission) async {
        let items = [makeChecklistItem(title: "Read")]
        let (sut, spy) = makeSUT(permission: permission, activeChecklistItems: { items })

        await sut.syncOnBecomingActive()

        #expect(spy.replacedTitles == [["Read"]])
        #expect(spy.authorizationCallCount == 0)
    }

    @Test("rescheduleAll re-plans the Tasks active at that moment")
    func rescheduleAllReadsCurrentTasks() async {
        let store = StubActiveChecklistItems([makeChecklistItem(title: "Read")])
        let (sut, spy) = makeSUT(permission: .allowed, activeChecklistItems: { store.items })
        await sut.syncOnLaunch()
        store.items = []

        await sut.rescheduleAll()

        #expect(spy.replacedTitles == [["Read"], []])
    }

    @Test("Allow on the system prompt re-plans every Task")
    func allowReplans() async {
        let items = [makeChecklistItem(title: "Read")]
        let (sut, spy) = makeSUT(permission: .notDetermined, grants: true, activeChecklistItems: { items })

        let granted = await sut.requestAuthorization()

        #expect(granted)
        #expect(spy.authorizationCallCount == 1)
        #expect(spy.replacedTitles == [["Read"]])
    }

    @Test("Don't Allow on the system prompt doesn't re-plan")
    func dontAllowDoesNotReplan() async {
        let items = [makeChecklistItem(title: "Read")]
        let (sut, spy) = makeSUT(permission: .notDetermined, grants: false, activeChecklistItems: { items })

        let granted = await sut.requestAuthorization()

        #expect(!granted)
        #expect(spy.replacedTitles.isEmpty)
    }

    @Test("overlapping re-plans run one after another")
    func overlappingReplansRunInOrder() async {
        let items = [makeChecklistItem(title: "Read")]
        let (sut, spy) = makeSUT(permission: .allowed, activeChecklistItems: { items })

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<10 {
                group.addTask { await sut.rescheduleAll() }
            }
        }

        #expect(spy.replacedTitles.count == 10)
        #expect(spy.maxConcurrentReplacements == 1)
    }

    private func makeSUT(
        permission: NotificationPermission,
        grants: Bool = true,
        activeChecklistItems: @escaping @Sendable () -> [ChecklistItem] = { [] }
    ) -> (sut: ReminderSync, spy: SpyReminderService) {
        let spy = SpyReminderService(permission: permission, grants: grants)
        let sut = ReminderSync(
            scheduler: ReminderScheduler(service: spy),
            activeChecklistItems: activeChecklistItems
        )
        return (sut, spy)
    }

    private func makeChecklistItem(title: String) -> ChecklistItem {
        ChecklistItem(id: UUID(), title: title, schedule: .everyDay, cueTime: DateComponents(hour: 21, minute: 0), createdAt: Date(timeIntervalSince1970: 0))
    }
}

private final class StubActiveChecklistItems: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [ChecklistItem]

    init(_ items: [ChecklistItem]) {
        stored = items
    }

    var items: [ChecklistItem] {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}

private final class SpyReminderService: ReminderService, @unchecked Sendable {
    private let lock = NSLock()
    private var replaced: [[ReminderRequest]] = []
    private var authCalls = 0
    private var inFlight = 0
    private var maxInFlight = 0
    private var currentPermission: NotificationPermission
    private let grants: Bool

    init(permission: NotificationPermission, grants: Bool = true) {
        self.currentPermission = permission
        self.grants = grants
    }

    var replacedTitles: [[String]] { lock.withLock { replaced.map { $0.map(\.title) } } }
    var authorizationCallCount: Int { lock.withLock { authCalls } }
    var maxConcurrentReplacements: Int { lock.withLock { maxInFlight } }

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

    func replaceReminders(with requests: [ReminderRequest]) async {
        lock.withLock {
            inFlight += 1
            maxInFlight = max(maxInFlight, inFlight)
        }
        try? await Task.sleep(for: .milliseconds(5))
        lock.withLock {
            inFlight -= 1
            replaced.append(requests)
        }
    }
}
