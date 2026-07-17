import Foundation

/// Shared deep-link the widget's `widgetURL` opens. The app is effectively single-screen (Today),
/// so tapping just needs to foreground the app; this constant is the forward-compat seam for
/// routing once there are multiple destinations.
public enum WidgetDeepLink {
    public static let today = URL(string: "dailyquest://today")!
}
