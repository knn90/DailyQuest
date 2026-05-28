import Core
import SwiftData
import SwiftUI
import Today

@MainActor
struct ViewFactory {
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func makeTodayView() -> some View {
        let store = SwiftDataHabitStore(modelContainer: modelContainer)
        let service = LocalTodayService(store: store)
        return TodayView(viewModel: TodayViewModel(service: service))
    }

    func makeOnboardingView(onFinish: @escaping () -> Void) -> some View {
        OnboardingFlowView(onFinish: onFinish)
    }

    func makeHabitEditView(habit: Habit?) -> some View {
        FeaturePlaceholderView(title: habit == nil ? "New Habit" : "Edit Habit")
    }

    func makeHabitDetailView(habit: Habit) -> some View {
        FeaturePlaceholderView(title: habit.title)
    }
}

private struct FeaturePlaceholderView: View {
    let title: String

    var body: some View {
        VStack(spacing: DQSpacing.large) {
            Text(title)
                .font(.dqTitle)
                .foregroundStyle(Color.dqPrimary)
            Text("Coming soon.")
                .font(.dqBody)
                .foregroundStyle(Color.dqAccent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.dqBackground)
    }
}

#if DEBUG
extension ViewFactory {
    static var preview: ViewFactory {
        ViewFactory(modelContainer: try! ModelContainerFactory.make(inMemory: true))
    }
}
#endif
