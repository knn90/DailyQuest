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
    @State private var isEdited = false
    @State private var showConfirmationDialog = false
    
    @State private var originalTitle: String
    @State private var originalDescription: String
    
    init(viewModel: TaskDetailsViewModel) {
        self._viewModel = State(wrappedValue: viewModel)
        self._originalTitle = State(initialValue: viewModel.task.title)
        self._originalDescription = State(initialValue: viewModel.task.description)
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
                        .onChange(of: viewModel.task.title) { _, _ in isEdited = checkIfEdited() }
                }
                .listRowInsets(EdgeInsets())
                
                Section("Description") {
                    TextEditor(text: $viewModel.task.description)
                        .font(DesignSystem.secondaryTextFont)
                        .padding()
                        .frame(minHeight: 250)
                        .background(Color(.rowBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .onChange(of: viewModel.task.description) { _, _ in isEdited = checkIfEdited() }
                }
                .listRowInsets(EdgeInsets())
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(Color(.primaryBackground))
            .scrollDismissesKeyboard(.interactively)
            
            Button(action: {
                Task {
                    await viewModel.updateTask()
                    dismiss()
                }
            }, label: {
                Image(systemName: "pencil.circle")
                    .resizable()
            })
            .buttonStyle(.plain)
            .foregroundColor(Color(.primaryButtonBackground))
            .font(.system(size: 20, weight: .regular))
            .frame(width: 48, height: 48)
            .padding(.bottom, 24)
            .disabled(viewModel.task.title.isEmpty)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: {
                    if isEdited {
                        showConfirmationDialog = true
                    } else {
                        dismiss()
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.primary)
                        .font(.system(size: 18, weight: .bold))
                }
            }
        }
        
        if showConfirmationDialog {
            Color.black.opacity(0.4)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 16) {
                HStack {
                    Spacer()
                    Button(action: {
                        showConfirmationDialog = false
                    }) {
                        Image(systemName: "xmark")
                            .foregroundColor(.gray)
                            .font(.title2)
                    }
                }
                .padding(.trailing)
                
                Text("Unsaved Changes")
                    .font(.headline)
                    .bold()
                
                Text("If you leave this page, any changes you have made will be lost.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                HStack {
                    
                    Button("Discard Changes") {
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.gray.opacity(0.4))
                    .foregroundColor(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .bold()
                    
                    Button("Save Changes") {
                        Task {
                            await viewModel.updateTask()
                            dismiss()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange.opacity(1.2))
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .bold()
                }
                .padding(.horizontal)
            }
            .frame(width: 300)
            .padding()
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(radius: 10)
        }
    }
    
    private func checkIfEdited() -> Bool {
        return viewModel.task.title != originalTitle || viewModel.task.description != originalDescription
    }
}
