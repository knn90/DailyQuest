//
//  CapsLockAwareSecureField.swift
//  QuestPresentation
//
//  Created by Đinh Trần Việt Anh on 26/5/25.
//

import SwiftUI
import UIKit

struct CapsLockAwareSecureField: UIViewRepresentable {
    @Binding var text: String
    var placeholder: String
    var onCapsLockChange: ((Bool) -> Void)? = nil

    func makeUIView(context: Context) -> UITextField {
        let textField = UITextField()
        textField.isSecureTextEntry = true
        textField.placeholder = placeholder
        textField.delegate = context.coordinator
        textField.addTarget(context.coordinator, action: #selector(Coordinator.textChanged(_:)), for: .editingChanged)
        return textField
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        uiView.text = text
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UITextFieldDelegate {
        var parent: CapsLockAwareSecureField

        init(_ parent: CapsLockAwareSecureField) {
            self.parent = parent
        }

        @objc func textChanged(_ textField: UITextField) {
            parent.text = textField.text ?? ""
        }

        func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            guard let firstChar = string.first else { return true }
            let isUppercase = string == string.uppercased()
            let isLowercase = string == string.lowercased()
            let shiftActive = isUppercase != isLowercase

            let capsLockOn = isUppercase && !shiftActive
            parent.onCapsLockChange?(capsLockOn)
            return true
        }
    }
}
