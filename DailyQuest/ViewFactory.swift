import Core
import HabitDetail
import HabitEditor
import SwiftData
import SwiftUI
import Today

@MainActor
struct ViewFactory {
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func makeTodayViewModel() -> TodayViewModel {
        let store = SwiftDataHabitStore(modelContainer: modelContainer)
        return TodayViewModel(service: LocalTodayService(store: store))
    }

    func makeOnboardingView(onFinish: @escaping () -> Void) -> some View {
        OnboardingFlowView(onFinish: onFinish)
    }

    func makeHabitEditView(
        mode: HabitEditViewModel.Mode,
        onClose: @escaping () -> Void
    ) -> some View {
        let service = LocalHabitEditorService(store: SwiftDataHabitStore(modelContainer: modelContainer))
        return HabitEditView(
            viewModel: HabitEditViewModel(mode: mode, service: service),
            onClose: onClose
        )
    }

    func archiveHabit(id: UUID) async {
        let service = LocalHabitEditorService(store: SwiftDataHabitStore(modelContainer: modelContainer))
        try? await service.archive(id: id)
    }

    func makeHabitDetailView(habitId: UUID) -> some View {
        let service = LocalHabitDetailService(store: SwiftDataHabitStore(modelContainer: modelContainer))
        return HabitDetailView(viewModel: HabitDetailViewModel(habitId: habitId, service: service))
    }
}

#if DEBUG
extension ViewFactory {
    static var preview: ViewFactory {
        ViewFactory(modelContainer: try! ModelContainerFactory.make(inMemory: true))
    }
}
#endif
