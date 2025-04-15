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
    
    init(viewModel: TaskDetailsViewModel) {
        self._viewModel = State(wrappedValue: viewModel)
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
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
            
            HStack {
                Button(action: {
                    if viewModel.task.title.isEmpty {
                        showEmptyTitleAlert = true
                    } else if viewModel.strictModeEnabled && viewModel.task.description.isEmpty {
                        showEmptyDescriptionAlert = true
                    } else if viewModel.isEdited {
                        Task {
                            await viewModel.updateTask()
                            dismiss()
                        }
                    } else {
                        dismiss()
                    }
                    
                }) {
                    Text("Edit")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .cornerRadius(12)
                }
                .padding(.leading, 24)
                
                Spacer()
                
                Button(action: {
                    if viewModel.task.title.isEmpty {
                        showEmptyTitleAlert = true
                    } else if viewModel.strictModeEnabled && viewModel.task.description.isEmpty {
                        showEmptyDescriptionAlert = true
                    } else {
                        Task {
                            await viewModel.completeTask()
                            dismiss()
                        }
                    }
                }) {
                    Text("Done")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .cornerRadius(12)
                }
                .padding(.trailing, 24)
            }
            .padding(.bottom, 24)
            
            if showConfirmationDialog {
                UnsavedChangesAlert(
                    onDiscard: { dismiss() },
                    onSave: { Task { await viewModel.updateTask(); dismiss() } },
                    onClose: { showConfirmationDialog = false }
                )
            }
        }
        .alert("Title cannot be empty", isPresented: $showEmptyTitleAlert) {
            Button("OK", role: .cancel) { }
        }
        .alert("Description cannot be empty when strict mode is enabled", isPresented: $showEmptyDescriptionAlert) {
            Button("OK", role: .cancel) { }
        }
        .toolbar(.hidden, for: .tabBar)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                backButton
            }
        }
    }
    
    private var backButton: some View {
        Button {
            if viewModel.task.title.isEmpty {
                showEmptyTitleAlert = true
            } else if  viewModel.strictModeEnabled && viewModel.task.description.isEmpty {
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
