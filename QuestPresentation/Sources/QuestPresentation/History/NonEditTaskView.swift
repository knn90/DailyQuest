//
//  NonEditTaskView.swift
//
//
//  Created by Khoi Nguyen on 1/12/24.
//

import SwiftUI

struct NonEditTaskView: View {
    @State private var task: PresentationTask
    
    init(task: PresentationTask) {
        self._task = State(wrappedValue: task)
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


#Preview {
    NonEditTaskView(task: PresentationTask(
        id: "id",
        title: "Reading book",
        description: "100 pages",
        isCompleted: true,
        timestamp: Date()
    ))
}
