//
//  HistoryCoordinatorView.swift
//
//
//  Created by Khoi Nguyen on 29/11/24.
//

import SwiftUI

final class HistoryCoordinator: ObservableObject {
    @Published var path = NavigationPath()
}

public struct HistoryCoordinatorView: View {
    let dependency: QuestDependencyContainer
    @StateObject private var coordinator = QuestCoordinator()
    @State private var viewFactory: ViewFactory?
    
    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
    }
    
    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            if let viewFactory = viewFactory {
                viewFactory.makeHistoryView()
                    .navigationDestination(for: String.self) { destination in
                                            if destination == "settings" {
                                                SettingsView()
                                            }
                                        }
                    .tint(Color(.primaryButtonBackground))
                    .environmentObject(coordinator)
            } else {
                ProgressView() 
                    .onAppear {
                        self.viewFactory = ViewFactory(dependency: dependency, coordinator: coordinator)
                    }
            }
        }
        .tint(Color(.primaryButtonBackground))
        .environmentObject(coordinator)
    }
}
