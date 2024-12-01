//
//  TaskView.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI

struct TaskView: View {
    @Binding var task: PresentationTask
    private let viewModel: QuestViewModel
    
    init(task: Binding<PresentationTask>, viewModel: QuestViewModel) {
        self._task = task
        self.viewModel = viewModel
    }

    var body: some View {
        HStack() {
            VStack {
                Image(systemName: task.isCompleted ? "checkmark.square" : "square")
                    .resizable()
                    
                    .font(.system(size: 20, weight: .light))
                    .foregroundColor(task.isCompleted ? Color(.completedText) : Color(.primaryText))
                    .frame(width: 20, height: 20)
                    .opacity(task.isCompleted ? 0.8 : 1)
            }
            .padding(8)
            .onTapGesture {
                task.isCompleted.toggle()
                Task {
                    await viewModel.toggleTask(task)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(DesignSystem.primaryTextFont)
                    .foregroundStyle(task.isCompleted ? Color(.completedText) : Color(.primaryText))
                
                if !task.description.isEmpty {
                    Text(task.description)
                        .font(DesignSystem.secondaryTextFont)
                        .foregroundStyle(task.isCompleted ? Color(.completedText) : Color(.secondaryText))
                        .font(DesignSystem.secondaryTextFont)
                        
                }
            }
            .padding(.vertical, 16)
            Spacer()
        }
        .opacity(task.isCompleted ? 0.8 : 1)
        .background(Color(.rowBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .animation(.default, value: task.isCompleted)
        
    }
}

