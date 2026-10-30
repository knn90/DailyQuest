import ChecklistItem
import SwiftUI
import Today

struct MainTabView: View {
    let viewFactory: ViewFactory
    @Environment(\.scenePhase) private var scenePhase

    // Single screen for now — rendered directly so no tab bar shows.
    // Re-wrap in a TabView (with tabItem labels) once a second tab exists.
    var body: some View {
        TodayTab(viewFactory: viewFactory)
            .task { await viewFactory.syncRemindersOnLaunch() }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await viewFactory.syncRemindersOnBecomingActive() }
            }
    }
}

/// Hosts the Today screen and owns presentation of the task editor so it can
/// reload Today after a create / edit / archive.
@MainActor
private struct TodayTab: View {
    let viewFactory: ViewFactory
    @State private var viewModel: TodayViewModel
    @State private var route: ChecklistItemRoute?

    init(viewFactory: ViewFactory) {
        self.viewFactory = viewFactory
        _viewModel = State(initialValue: viewFactory.makeTodayViewModel())
    }

    var body: some View {
        NavigationStack {
            TodayView(
                viewModel: viewModel,
                onAddChecklistItem: { route = ChecklistItemRoute(mode: .create) },
                onArchiveChecklistItem: { checklistItem in
                    Task {
                        await viewFactory.archiveChecklistItem(id: checklistItem.id)
                        await viewModel.load()
                    }
                },
                onDeleteChecklistItem: { checklistItem in
                    Task {
                        await viewFactory.deleteChecklistItem(id: checklistItem.id)
                        await viewModel.load()
                    }
                },
                onSelectChecklistItem: { route = ChecklistItemRoute(mode: .edit($0.id)) },
                onSelectOffScheduleChecklistItem: { route = ChecklistItemRoute(mode: .edit($0.id)) }
            )
        }
        .sheet(item: $route, onDismiss: { Task { await viewModel.load() } }) { route in
            viewFactory.makeChecklistItemView(mode: route.mode) { self.route = nil }
        }
    }
}

private struct ChecklistItemRoute: Identifiable {
    let id = UUID()
    let mode: ChecklistItemViewModel.Mode
}

#if DEBUG
#Preview {
    MainTabView(viewFactory: .preview)
}
#endif
