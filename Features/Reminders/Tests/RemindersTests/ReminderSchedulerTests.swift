import Testing
import Foundation
import Core
@testable import Reminders

@Suite("ReminderScheduler")
struct ReminderSchedulerTests {
    @Test("schedule(for:) schedules the mapped request when the habit has a cue time")
    func scheduleWithCueSchedules() async throws {
        let spy = SpyReminderService()
        let scheduler = ReminderScheduler(service: spy)
        let habit = makeHabit(title: "Read", cueTime: DateComponents(hour: 8, minute: 0))

        await scheduler.schedule(for: habit)

        #expect(spy.scheduledRequests == [try #require(ReminderRequest(habit: habit))])
        #expect(spy.cancelledHabitIds.isEmpty)
    }

    @Test("schedule(for:) cancels instead when the habit has no cue time")
    func scheduleWithoutCueCancels() async {
        let spy = SpyReminderService()
        let scheduler = ReminderScheduler(service: spy)
        let habit = makeHabit(title: "Read", cueTime: nil)

        await scheduler.schedule(for: habit)

        #expect(spy.scheduledRequests.isEmpty)
        #expect(spy.cancelledHabitIds == [habit.id])
    }

    @Test("cancel(habitId:) forwards to the service")
    func cancelForwards() async {
        let spy = SpyReminderService()
        let scheduler = ReminderScheduler(service: spy)
        let id = UUID()

        await scheduler.cancel(habitId: id)

        #expect(spy.cancelledHabitIds == [id])
    }

    @Test("rescheduleAll schedules cued habits and cancels cue-less ones")
    func rescheduleAllMixed() async {
        let spy = SpyReminderService()
        let scheduler = ReminderScheduler(service: spy)
        let cued = makeHabit(title: "Read", cueTime: DateComponents(hour: 8, minute: 0))
        let cueless = makeHabit(title: "Stretch", cueTime: nil)

        await scheduler.rescheduleAll(for: [cued, cueless])

        #expect(spy.scheduledRequests.map(\.habitId) == [cued.id])
        #expect(spy.cancelledHabitIds == [cueless.id])
    }

    @Test("requestAuthorization returns the service result")
    func requestAuthorizationReturnsResult() async {
        let spy = SpyReminderService(authResult: .success(true))
        let scheduler = ReminderScheduler(service: spy)

        #expect(await scheduler.requestAuthorization() == true)
        #expect(spy.authorizationCallCount == 1)
    }

    @Test("requestAuthorization returns false when the service throws")
    func requestAuthorizationFalseOnThrow() async {
        let spy = SpyReminderService(authResult: .failure(SpyError.denied))
        let scheduler = ReminderScheduler(service: spy)

        #expect(await scheduler.requestAuthorization() == false)
    }

    private func makeHabit(title: String, cueTime: DateComponents?) -> Habit {
        Habit(id: UUID(), title: title, tinyVersion: "tiny", schedule: .daily, cueTime: cueTime, createdAt: Date(timeIntervalSince1970: 0))
    }
}

private enum SpyError: Error { case denied }

private final class SpyReminderService: ReminderService, @unchecked Sendable {
    private let lock = NSLock()
    private var scheduled: [ReminderRequest] = []
    private var cancelled: [UUID] = []
    private var authCalls = 0
    private let authResult: Result<Bool, Error>

    init(authResult: Result<Bool, Error> = .success(true)) {
        self.authResult = authResult
    }

    var scheduledRequests: [ReminderRequest] { lock.withLock { scheduled } }
    var cancelledHabitIds: [UUID] { lock.withLock { cancelled } }
    var authorizationCallCount: Int { lock.withLock { authCalls } }

    func requestAuthorization() async throws -> Bool {
        lock.withLock { authCalls += 1 }
        return try authResult.get()
    }

    func schedule(_ request: ReminderRequest) async throws {
        lock.withLock { scheduled.append(request) }
    }

    func cancel(habitId: UUID) async {
        lock.withLock { cancelled.append(habitId) }
    }

    func pendingCount() async -> Int {
        lock.withLock { scheduled.count }
    }
}
