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

struct StreakCountView: View {
    private let delegate: StreakCountViewDelegate
    @State private var viewModel: StreakCountViewModel
    @State private var isAnimating: Bool = false
    
    init(delegate: StreakCountViewDelegate, viewModel: StreakCountViewModel) {
        self._viewModel = State(wrappedValue: viewModel)
        self.delegate = delegate
    }
    
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "fireworks")
                .symbolEffect(.bounce.up.byLayer, options: .repeat(4), value: viewModel.streakDayCount)
            Text("\(viewModel.streakDayCount) day streak!")
        }
        .padding()
        .foregroundColor(Color(.primaryButtonBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            GeometryReader(content: { geometry in
                DashedRoundRectView(
                    lineWidth: 1,
                    dashCount: 2,
                    size: CGSize(width: geometry.size.width, height: geometry.size.height),
                    cornerRadius: 8,
                    duration: 1,
                    dashColor: LinearGradient(colors: [
                        Color(.primaryButtonBackground).opacity(0.3),
                        Color(.primaryButtonBackground).opacity(0.7),
                        Color(.primaryButtonBackground)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing),
                    phaseAnimation: $isAnimating)
            })
        }
        .task {
            isAnimating = true
            await delegate.getStreakCount()
        }
    }
}
