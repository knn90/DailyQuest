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
    
    @State private var originalTitle: String
    @State private var originalDescription: String
    
    private var isEdited: Bool {
        viewModel.task.title != originalTitle || viewModel.task.description != originalDescription
    }
    
    init(viewModel: TaskDetailsViewModel) {
        self._viewModel = State(wrappedValue: viewModel)
        _originalTitle = State(initialValue: viewModel.task.title)
        _originalDescription = State(initialValue: viewModel.task.description)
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
            
            FloatingActionButton(isDisabled: viewModel.task.title.isEmpty) {
                Task {
                    await viewModel.updateTask()
                    dismiss()
                }
            }
            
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
                BackButton
            }
        }
    }
    
    private var BackButton: some View {
        Button {
            showConfirmationDialog = isEdited
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .bold))
        }
    }
}

struct FloatingActionButton: View {
    var isDisabled: Bool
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
            .disabled(isDisabled)
        }
    }
}
