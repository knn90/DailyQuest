//
//  TabbarContainerView.swift
//  QuestPresentation
//
//  Created by Khoi Nguyen on 28/11/24.
//

import SwiftUI

struct TabbarContainerView: View {
    private let questView: () -> QuestView
    private let historyView: () -> HistoryView
    
    init(@ViewBuilder questView: @escaping () -> QuestView, historyView: @escaping () -> HistoryView) {
        self.questView = questView
        self.historyView = historyView
    }
    
    var body: some View {
        TabView {
            
            questView()
                .tabItem {
                    Label("Today", systemImage: "list.dash")
                }
            historyView()
                .tabItem {
                    Label("History", systemImage: "calendar.badge.clock")
                }
        }
    }
}
