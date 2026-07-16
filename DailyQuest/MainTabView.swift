import HabitEditor
import SwiftUI
import Today

struct MainTabView: View {
    let viewFactory: ViewFactory

    // Single screen for now — rendered directly so no tab bar shows.
    // Re-wrap in a TabView (with tabItem labels) once a second tab exists.
    var body: some View {
        TodayTab(viewFactory: viewFactory)
            .task { await viewFactory.syncRemindersOnLaunch() }
    }
}

/// Hosts the Today screen and owns presentation of the habit editor so it can
/// reload Today after a create / edit / archive.
@MainActor
private struct TodayTab: View {
    let viewFactory: ViewFactory
    @State private var viewModel: TodayViewModel
    @State private var route: EditorRoute?
    @State private var selectedHabitId: UUID?

    init(viewFactory: ViewFactory) {
        self.viewFactory = viewFactory
        _viewModel = State(initialValue: viewFactory.makeTodayViewModel())
    }

    var body: some View {
        NavigationStack {
            TodayView(
                viewModel: viewModel,
                onAddHabit: { route = EditorRoute(mode: .create) },
                onEditHabit: { route = EditorRoute(mode: .edit($0.id)) },
                onArchiveHabit: { habit in
                    Task {
                        await viewFactory.archiveHabit(id: habit.id)
                        await viewModel.load()
                    }
                },
                onDeleteHabit: { habit in
                    Task {
                        await viewFactory.deleteHabit(id: habit.id)
                        await viewModel.load()
                    }
                },
                onSelectHabit: { selectedHabitId = $0.id }
            )
            .navigationDestination(item: $selectedHabitId) { habitId in
                viewFactory.makeHabitDetailView(habitId: habitId)
            }
        }
        .sheet(item: $route, onDismiss: { Task { await viewModel.load() } }) { route in
            viewFactory.makeHabitEditView(mode: route.mode) { self.route = nil }
        }
    }
}

private struct EditorRoute: Identifiable {
    let id = UUID()
    let mode: HabitEditViewModel.Mode
}

#if DEBUG
#Preview {
    MainTabView(viewFactory: .preview)
}
#endif
