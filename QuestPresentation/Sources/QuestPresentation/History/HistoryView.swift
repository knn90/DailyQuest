//
//  HistoryView.swift
//  QuestPresentation
//
//  Created by Khoi Nguyen on 28/11/24.
//

import SwiftUI

struct HistoryView: View {
    @State private var date = Date()
    @State private var shouldShowCalendar = false
    var body: some View {
        VStack {
            HStack {
                Text("Start Date")
                Spacer()
                Text("28 Nov 2424")
            }
            .animation(/*@START_MENU_TOKEN@*/.easeIn/*@END_MENU_TOKEN@*/, value: shouldShowCalendar)
            .onTapGesture {
                withAnimation {
                    shouldShowCalendar.toggle()
                }
                
            }
            
            .listRowBackground(Color(.clear))
            .listRowSeparator(.hidden)
            .padding()
            .background(Color(.rowBackground))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            if shouldShowCalendar {
                datePicker
            }
            
//            List {
//                Section {
//                    
//                    
//                }
//            }
//            .listStyle(.plain)
//            .scrollContentBackground(.hidden)
//            Spacer()
        }
        .padding()
        
    }
    
    @ViewBuilder
    private var datePicker: some View {
        DatePicker(
            "Start Date",
            selection: $date,
            displayedComponents: [.date]
        )
        .datePickerStyle(.graphical)
        .background(Color.red)
        .frame(height: 400)
        
    }
}

#Preview {
    HistoryView()
}
