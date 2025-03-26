//
//  TaskDetailsView.swift
//
//
//  Created by Khoi Nguyen on 26/6/24.
//

import SwiftUI

struct TaskDetailsView: View {
    @State private var viewModel: TaskDetailsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showConfirmationDialog = false
    
    init(viewModel: TaskDetailsViewModel) {
        self._viewModel = State(wrappedValue: viewModel)
    }
    
    var body: some View {
            ZStack {
                Form {
                    Section("Title") {
                        TextField("Title", text: $viewModel.task.title)
                            .font(DesignSystem.primaryTextFont)
                            .padding()
                            .background(Color(.rowBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .listRowInsets(EdgeInsets())
                    
                    Section("Description") {
                        TextEditor(text: $viewModel.task.description)
                            .font(DesignSystem.secondaryTextFont)
                            .padding()
                            .frame(minHeight: 250)
                            .background(Color(.rowBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .listRowInsets(EdgeInsets())
                }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
                .background(Color(.primaryBackground))
                .scrollDismissesKeyboard(.interactively)
                
                FloatingActionButton {
                    Task {
                        await viewModel.updateTask()
                        dismiss()
                    }
                }
                .disabled(viewModel.task.title.isEmpty)
                
                if showConfirmationDialog {
                        UnsavedChangesAlert(
                            onDiscard: { dismiss() },
                            onSave: { Task { await viewModel.updateTask(); dismiss() } },
                            onClose: { showConfirmationDialog = false }
                        )
                    }
                }
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    backButton
                }
            }
        }
    
    private var backButton: some View {
        Button {
            if viewModel.isEdited {
                showConfirmationDialog = true
            } else {
                dismiss()
            }
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .bold))
        }
        .disabled(viewModel.task.title.isEmpty)
    }
}

struct FloatingActionButton: View {
    var action: () -> Void
    
    var body: some View {
        VStack {
            Spacer()
            Button(action: action) {
                Image(systemName: "pencil.circle")
                    .resizable()
                    .frame(width: 48, height: 48)
                    .foregroundColor(Color.orange)
            }
            .padding(.bottom, 24)
        }
    }
}

