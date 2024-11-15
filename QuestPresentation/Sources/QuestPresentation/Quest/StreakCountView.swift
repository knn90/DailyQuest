//
//  StreakCountView.swift
//
//
//  Created by Khoi Nguyen on 14/11/24.
//

import SwiftUI

protocol StreakCountViewDelegate {
    func getStreakCount() async
}

final class StreakCountViewPresenter: StreakCountViewDelegate {
    weak var viewModel: StreakCountViewModel?
    
    init(viewModel: StreakCountViewModel) {
        self.viewModel = viewModel
    }
    
    func getStreakCount() async {
        viewModel?.streakDayCount = Int.random(in: 1...10000)
    }
}

struct StreakCountView: View {
    @Environment(\.today) private var today: Date
    @Environment(\.lastOpenedDate) private var lastOpenedDate: Date
    private let delegate: StreakCountViewDelegate
    @StateObject private var viewModel = StreakCountViewModel()
    
    init(delegate: StreakCountViewDelegate, viewModel: StreakCountViewModel) {
        _viewModel = StateObject<StreakCountViewModel>(wrappedValue: viewModel)
        self.delegate = delegate
    }
    
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "fireworks", variableValue: 23)
                .contentTransition(.numericText())
                .symbolEffect(.bounce.up.byLayer, options: .repeat(4), value: viewModel.streakDayCount)
            Text("\(viewModel.streakDayCount) day streak!")
        }
        .padding()
        .foregroundColor(Color(.primaryButtonBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            GeometryReader(content: { geometry in
                DashedRoundRectView(lineWidth: 1, dashCount: 2, size: CGSize(width: geometry.size.width, height: geometry.size.height), cornerRadius: 8, dashColor: LinearGradient(colors: [
                    Color(.primaryButtonBackground).opacity(0.3),
                    Color(.primaryButtonBackground),
                    Color(.primaryButtonBackground).opacity(0.3)
                ], startPoint: .topLeading, endPoint: .bottomTrailing))
            })
        }
        .task {
            await delegate.getStreakCount()
        }
    }
}
