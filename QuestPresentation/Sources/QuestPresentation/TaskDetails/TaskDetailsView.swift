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
    @State private var isEdited = false
    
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
                        .onChange(of: viewModel.task.title) { _, _ in
                            isEdited = true
                        }
                }
                .listRowInsets(EdgeInsets())
                
                Section("Description") {
                    TextEditor(text: $viewModel.task.description)
                        .font(DesignSystem.secondaryTextFont)
                        .padding()
                        .frame(minHeight: 250)
                        .background(Color(.rowBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .onChange(of: viewModel.task.description) { _, _ in
                            isEdited = true
                        }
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
                    isEdited = false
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
            if isEdited {
                showConfirmationDialog = true
            } else {
                dismiss()
            }
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .bold))
        }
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
