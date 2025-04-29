//
//  HistoryCoordinatorView.swift
//
//
//  Created by Khoi Nguyen on 29/11/24.
//

import SwiftUI

enum HistoryDestination: Hashable {
    case settings
    case chart
}

final class HistoryCoordinator: ObservableObject {
    @Published var path = NavigationPath()
    
    
    func navigateToSettings() {
        path.append(HistoryDestination.settings)
    }
    func navigateToChart() {
        path.append(HistoryDestination.chart)
    }
}

public struct HistoryCoordinatorView: View {
    let dependency: QuestDependencyContainer
    @StateObject private var coordinator = HistoryCoordinator()
    private let viewFactory: ViewFactory
    
    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
        self.viewFactory = ViewFactory(dependency: dependency)
    }
    
    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            viewFactory.makeHistoryView()
                .navigationDestination(for: HistoryDestination.self) { destination in
                    switch destination {
                    case .settings:
                        viewFactory.makeSettingsView()
                    case .chart:
                        viewFactory.makeChartView()
                    }
                }
                .tint(Color(.primaryButtonBackground))
                .environmentObject(coordinator)
        }
        .tint(Color(.primaryButtonBackground))
    }
}

