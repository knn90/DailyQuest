import Testing
import Foundation
import Core
@testable import Onboarding

@Suite("OnboardingViewModel")
@MainActor
struct OnboardingViewModelTests {
    @Test("starts on the first page")
    func startsAtZero() {
        let sut = makeSUT()

        #expect(sut.currentPage == 0)
    }

    @Test("advance and back move within bounds and clamp at the ends")
    func paging() {
        let sut = makeSUT()

        sut.back()

        #expect(sut.currentPage == 0)

        sut.advance(from: 0)
        sut.advance(from: 1)

        #expect(sut.currentPage == 2)

        sut.advance(from: 2)

        #expect(sut.currentPage == 2)

        sut.back()

        #expect(sut.currentPage == 1)
    }

    @Test("advance from a stale page is ignored (a double tap can't skip a screen)")
    func advanceIsSourceAnchored() {
        let sut = makeSUT()

        sut.advance(from: 0)          // → 1
        sut.advance(from: 0)          // stale (currentPage is 1) → no-op

        #expect(sut.currentPage == 1)
    }

    @Test("toggle selects then deselects a starter")
    func toggleSelectDeselect() {
        let sut = makeSUT()
        let first = sut.starters[0]

        sut.toggle(first)

        #expect(sut.isSelected(first))

        sut.toggle(first)

        #expect(!sut.isSelected(first))
    }

    @Test("selecting a 4th starter is ignored")
    func capAtThree() {
        let sut = makeSUT()

        for starter in sut.starters.prefix(4) { sut.toggle(starter) }

        #expect(sut.selectedStarters.count == 3)
        #expect(!sut.isSelected(sut.starters[3]))
    }

    @Test("canContinueFromPicker requires at least one selection")
    func continueRequiresSelection() {
        let sut = makeSUT()

        #expect(!sut.canContinueFromPicker)

        sut.toggle(sut.starters[0])

        #expect(sut.canContinueFromPicker)
    }

    @Test("selectedStarters follows catalog order regardless of tap order")
    func selectionOrder() {
        let sut = makeSUT()

        sut.toggle(sut.starters[2])
        sut.toggle(sut.starters[0])

        #expect(sut.selectedStarters.map(\.id) == [sut.starters[0].id, sut.starters[2].id])
    }

    @Test("complete forwards the selected starters and returns true")
    func completeForwards() async {
        let service = SpyOnboardingService()
        let sut = makeSUT(service: service)
        sut.toggle(sut.starters[0])
        sut.toggle(sut.starters[1])

        let ok = await sut.complete(requestingReminders: false)

        #expect(ok)
        #expect(service.completed.count == 1)
        #expect(service.completed.first?.map(\.id) == sut.selectedStarters.map(\.id))
    }

    @Test("allowing reminders asks for authorization and completes whatever the answer", arguments: [true, false])
    func remindersAllowed(granted: Bool) async {
        let service = SpyOnboardingService()
        let permission = SpyNotificationPermission(granted: granted)
        let sut = makeSUT(service: service, permission: permission)
        sut.toggle(sut.starters[0])

        let completed = await sut.complete(requestingReminders: true)

        #expect(completed)
        #expect(service.completed.count == 1)
        #expect(permission.authorizationCallCount == 1)
    }

    @Test("allowing reminders asks for permission after the starter Tasks are saved")
    func asksPermissionAfterSeeding() async {
        let log = SpyCallLog()
        let sut = makeSUT(service: SpyOnboardingService(log: log), permission: SpyNotificationPermission(log: log))
        sut.toggle(sut.starters[0])

        _ = await sut.complete(requestingReminders: true)

        #expect(log.calls == [.completeOnboarding, .requestAuthorization])
    }

    @Test("choosing maybe later never asks for authorization but still seeds")
    func remindersSkipped() async {
        let service = SpyOnboardingService()
        let permission = SpyNotificationPermission()
        let sut = makeSUT(service: service, permission: permission)
        sut.toggle(sut.starters[0])

        let completed = await sut.complete(requestingReminders: false)

        #expect(completed)
        #expect(service.completed.count == 1)
        #expect(permission.authorizationCallCount == 0)
    }

    @Test("complete returns false and flags failure when the service throws")
    func completeFailure() async {
        let service = SpyOnboardingService()
        service.error = StubError.boom
        let sut = makeSUT(service: service)
        sut.toggle(sut.starters[0])

        let completed = await sut.complete(requestingReminders: true)

        #expect(completed == false)
        #expect(sut.completionFailed)
    }

    @Test("complete with no selection returns false without calling the service")
    func completeWithoutSelection() async {
        let service = SpyOnboardingService()
        let permission = SpyNotificationPermission()
        let sut = makeSUT(service: service, permission: permission)

        let completed = await sut.complete(requestingReminders: true)

        #expect(completed == false)
        #expect(service.completed.isEmpty)
        #expect(permission.authorizationCallCount == 0)
    }

    @Test("a second complete while one is in flight is ignored")
    func completeIsNotReentrant() async {
        let service = SpyGatedOnboardingService()
        let sut = makeSUT(service: service)
        sut.toggle(sut.starters[0])

        // Kick off the first completion and wait until it is suspended inside the service.
        await withCheckedContinuation { entered in
            service.onEntered = { entered.resume() }
            Task { _ = await sut.complete(requestingReminders: false) }
        }

        let second = await sut.complete(requestingReminders: false)   // guard should reject this immediately

        #expect(second == false)
        #expect(service.callCount == 1)

        service.release()
    }

    // MARK: - Helpers

    private func makeSUT(
        service: OnboardingService = SpyOnboardingService(),
        permission: OnboardingNotificationPermission = SpyNotificationPermission()
    ) -> OnboardingViewModel {
        OnboardingViewModel(service: service, notificationPermission: permission)
    }
}

private enum StubError: Error { case boom }

private enum OnboardingCall: Equatable { case completeOnboarding, requestAuthorization }

@MainActor
private final class SpyCallLog {
    private(set) var calls: [OnboardingCall] = []

    func record(_ call: OnboardingCall) {
        calls.append(call)
    }
}

@MainActor
private final class SpyOnboardingService: OnboardingService {
    var error: Error?
    private let log: SpyCallLog?
    private(set) var completed: [[StarterChecklistItem]] = []

    init(log: SpyCallLog? = nil) {
        self.log = log
    }

    func completeOnboarding(with selection: [StarterChecklistItem]) async throws {
        if let error { throw error }
        completed.append(selection)
        log?.record(.completeOnboarding)
    }
}

@MainActor
private final class SpyNotificationPermission: OnboardingNotificationPermission {
    let granted: Bool
    private let log: SpyCallLog?
    private(set) var authorizationCallCount = 0

    init(granted: Bool = true, log: SpyCallLog? = nil) {
        self.granted = granted
        self.log = log
    }

    func requestAuthorization() async -> Bool {
        authorizationCallCount += 1
        log?.record(.requestAuthorization)
        return granted
    }
}

/// Suspends inside `completeOnboarding` until `release()` is called, so a second call can be made
/// while the first is deterministically in flight.
@MainActor
private final class SpyGatedOnboardingService: OnboardingService {
    private(set) var callCount = 0
    var onEntered: (() -> Void)?
    private var gate: CheckedContinuation<Void, Never>?

    func completeOnboarding(with selection: [StarterChecklistItem]) async throws {
        callCount += 1
        await withCheckedContinuation { continuation in
            gate = continuation
            onEntered?()
        }
    }

    func release() {
        gate?.resume()
        gate = nil
    }
}
