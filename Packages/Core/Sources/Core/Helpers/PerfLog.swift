import Foundation
import OSLog

/// Temporary instrumentation for the first-completion hang investigation.
/// Logs the wall-clock duration of a labelled span to the `perf` category.
///
/// Read it with:
///   log stream --predicate 'subsystem == "co.kndev.DailyQuest" && category == "perf"'
/// or filter on "perf" in the Xcode console.
public enum PerfLog {
    private static let logger = Logger(subsystem: "co.kndev.DailyQuest", category: "perf")

    /// Marks a point in time rather than a span — useful for "we got here" ordering.
    public static func mark(_ label: String) {
        logger.info("• \(label, privacy: .public)")
    }

    public static func measure<T>(_ label: String, _ work: () throws -> T) rethrows -> T {
        let start = ContinuousClock.now
        defer { log(label, since: start) }
        return try work()
    }

    /// `isolation:` makes this inherit the caller's actor, so `work` never crosses an isolation
    /// boundary and stays non-`Sendable`-friendly under Swift 6.
    public static func measureAsync<T>(
        _ label: String,
        isolation: isolated (any Actor)? = #isolation,
        _ work: () async throws -> T
    ) async rethrows -> T {
        let start = ContinuousClock.now
        defer { log(label, since: start) }
        return try await work()
    }

    private static func log(_ label: String, since start: ContinuousClock.Instant) {
        let elapsed = (ContinuousClock.now - start).components
        let ms = Double(elapsed.seconds) * 1000 + Double(elapsed.attoseconds) / 1e15
        let flag = ms >= 100 ? " ⚠️" : ""
        logger.info("\(label, privacy: .public) took \(ms, format: .fixed(precision: 1))ms\(flag, privacy: .public)")
    }
}
