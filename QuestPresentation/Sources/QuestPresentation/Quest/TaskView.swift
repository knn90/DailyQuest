//
//  TaskView.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 17/02/2024.
//

import SwiftUI

struct TaskView: View {
    @Binding var task: PresentationTask
    private let taskToggle: () -> Void

    init(task: Binding<PresentationTask>, taskToggle: @escaping () -> Void) {
        self._task = task
        self.taskToggle = taskToggle
    }

    var body: some View {
        HStack() {
            VStack {
                Image(systemName: task.isCompleted ? "checkmark.square" : "square")
                    .frame(width: 32, height: 32)
            }
            .padding(8)
            .onTapGesture {
                task.isCompleted.toggle()
                taskToggle()
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(DesignSystem.primaryTextFont)
                    .foregroundStyle(task.isCompleted ? Color(.completedText) : Color(.primaryText))
                    .strikethrough(task.isCompleted, color: Color(.completedText))
                if !task.description.isEmpty {
                    Text(task.description)
                        .font(DesignSystem.secondaryTextFont)
                        .foregroundStyle(task.isCompleted ? Color(.completedText) : Color(.secondaryText))
                        .font(DesignSystem.secondaryTextFont)
                        
                }
            }
            .padding(.vertical, 8)
            Spacer()
        }
        .animation(.default, value: task.isCompleted)
    }
}

#Preview {
    VStack {
        TaskView(task: .constant(PresentationTask(id: "1", title: "title", description: "description", createdAt: Date(), isCompleted: true)), taskToggle: {})
        TaskView(task: .constant(PresentationTask(id: "2", title: "Long long long long long long long long long long long long title", description: "description", createdAt: Date(), isCompleted: true)), taskToggle: {})
    }
}

