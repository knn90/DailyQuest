import Foundation

/// Adapter over the system's day-change notification, which fires at midnight and when the clock
/// or time zone moves the date while the app is running.
public enum SystemDayChanges {
    /// A fresh stream per call, since an `AsyncStream` has a single consumer and Today starts
    /// listening again each time it reappears.
    public static func stream() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let listening = Task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    continuation.yield()
                }
            }
            continuation.onTermination = { _ in listening.cancel() }
        }
    }
}
