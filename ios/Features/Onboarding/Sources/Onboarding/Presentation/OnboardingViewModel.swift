import Core
import Observation

@MainActor
@Observable
public final class OnboardingViewModel {
    public static let maxSelection = 3
    public static let pageCount = 3

    public let starters: [StarterChecklistItem]
    public private(set) var currentPage = 0
    public private(set) var selectedIDs: Set<String> = []
    public private(set) var isCompleting = false
    public private(set) var completionFailed = false

    private let service: OnboardingService
    private let notificationPermission: OnboardingNotificationPermission

    public init(
        service: OnboardingService,
        notificationPermission: OnboardingNotificationPermission,
        starters: [StarterChecklistItem] = StarterChecklistItem.catalog
    ) {
        self.service = service
        self.notificationPermission = notificationPermission
        self.starters = starters
    }

    public var canContinueFromPicker: Bool { !selectedIDs.isEmpty }
    public var isSelectionFull: Bool { selectedIDs.count >= Self.maxSelection }

    // Catalog order, not tap order — stable for display and seeding.
    public var selectedStarters: [StarterChecklistItem] { starters.filter { selectedIDs.contains($0.id) } }

    public func isSelected(_ starter: StarterChecklistItem) -> Bool { selectedIDs.contains(starter.id) }

    public func toggle(_ starter: StarterChecklistItem) {
        if selectedIDs.contains(starter.id) {
            selectedIDs.remove(starter.id)
        } else if selectedIDs.count < Self.maxSelection {
            selectedIDs.insert(starter.id)
        }
    }

    /// Source-anchored so a stale/double tap from an already-left page can't skip a screen.
    public func advance(from page: Int) {
        guard currentPage == page, currentPage < Self.pageCount - 1 else { return }
        currentPage += 1
    }

    public func back() {
        if currentPage > 0 { currentPage -= 1 }
    }

    public func complete(requestingReminders: Bool) async -> Bool {
        guard !isCompleting else { return false }
        guard !selectedIDs.isEmpty else { return false }
        isCompleting = true
        completionFailed = false
        defer { isCompleting = false }
        do {
            try await service.completeOnboarding(with: selectedStarters)
            if requestingReminders {
                _ = await notificationPermission.requestAuthorization()
            }
            return true
        } catch {
            completionFailed = true
            return false
        }
    }
}
