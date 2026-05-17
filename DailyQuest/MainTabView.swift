import SwiftUI

struct MainTabView: View {
    let viewFactory: ViewFactory

    var body: some View {
        TabView {
            viewFactory.makeTodayView()
                .tabItem {
                    Label("Today", systemImage: "checkmark.circle")
                }
        }
    }
}

#Preview {
    MainTabView(viewFactory: .preview)
}
