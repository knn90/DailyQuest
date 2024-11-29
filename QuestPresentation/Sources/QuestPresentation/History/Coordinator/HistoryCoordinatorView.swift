//
//  HistoryCoordinatorView.swift
//
//
//  Created by Khoi Nguyen on 29/11/24.
//

import SwiftUI

@Observable
final class HistoryCoordinator {
    var path = NavigationPath()
}


public struct HistoryCoordinatorView: View {
    let dependency: QuestDependencyContainer
    @State var coordinator = HistoryCoordinator()
    @State var viewFactory: ViewFactory
    
    public init(dependency: QuestDependencyContainer) {
        self.dependency = dependency
        _viewFactory = State(wrappedValue: ViewFactory(dependency: dependency))
    }
    
    public var body: some View {
        NavigationStack(path: $coordinator.path) {
            viewFactory.makeHistoryView()
        }
        .tint(Color(.primaryButtonBackground))
        .environment(coordinator)
    }
        
}
