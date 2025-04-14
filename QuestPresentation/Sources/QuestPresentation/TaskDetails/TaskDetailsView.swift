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
    @State private var showEmptyTitleAlert: Bool = false
    @State private var showEmptyDescriptionAlert: Bool = false
    
    @AppStorage("StrictMode") private var strictModeEnabled: Bool = false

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
                if viewModel.task.title.isEmpty {
                    showEmptyTitleAlert = true
                } else if strictModeEnabled && viewModel.task.description.isEmpty {
                    showEmptyDescriptionAlert = true
                } else if viewModel.isEdited {
                    Task {
                        await viewModel.updateTask()
                        dismiss()
                    }
                } else {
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
                backButton
            }
        }
        .alert("Title cannot be empty", isPresented: $showEmptyTitleAlert) {
            Button("OK", role: .cancel) { }
        }
        .alert("Description cannot be empty when strict mode is enabled", isPresented: $showEmptyDescriptionAlert) {
            Button("OK", role: .cancel) { }
        }
    }
    
    private var backButton: some View {
        Button {
            if viewModel.task.title.isEmpty {
                showEmptyTitleAlert = true
            } else if strictModeEnabled && viewModel.task.description.isEmpty {
                showEmptyDescriptionAlert = true
            } else if viewModel.isEdited {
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
