//
//  DashedCircleView.swift
//
//
//  Created by Khoi Nguyen on 12/11/24.
//

import SwiftUI

struct DashedCircleView<DashColor: ShapeStyle>: View {
    
    let lineWidth: CGFloat
    let dashCount: Int
    let radius: CGFloat
    let dashPhase: CGFloat
    let dashLength: CGFloat
    let duration: CGFloat
    let dashColor: DashColor
    @Binding var phaseAnimation: Bool
    
    init(
        lineWidth: CGFloat,
        dashCount: Int,
        radius: CGFloat,
        duration: CGFloat,
        dashColor: DashColor,
        phaseAnimation: Binding<Bool>
    ) {
        self.lineWidth = lineWidth
        self.dashCount = dashCount
        self.radius = radius
        self.duration = duration
        self.dashColor = dashColor
        self._phaseAnimation = phaseAnimation
        
        let perimeter = 2 * .pi * (radius - lineWidth)
        self.dashLength =  perimeter / (CGFloat(dashCount) * 4)
        self.dashPhase = dashLength * 2
    }
    
    var body: some View {
        Circle()
            .strokeBorder(dashColor,
                          style: StrokeStyle(
                            lineWidth: lineWidth,
                            dash: [dashLength],
                            dashPhase: phaseAnimation ? dashPhase : 0)
            )
            .animation(phaseAnimation
                       ? Animation.linear(duration: duration).repeatForever(autoreverses: false)
                       : Animation.interactiveSpring, value: phaseAnimation)
    }
}

#Preview {
    ContentPreviewView()
}

private struct ContentPreviewView: View {
    
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()
            Button(action: {
                isAnimating.toggle()
            }, label: {
                Text(isAnimating ? "Stop" : "Start")
                    .font(.title2)
                    .foregroundStyle(Color.white)
            })
            .frame(width: 200, height: 200)
            .overlay {
                GeometryReader(content: { geometry in
                    DashedCircleView(
                        lineWidth: 4,
                        dashCount: 4,
                        radius: geometry.size.width,
                        duration: 2,
                        dashColor: LinearGradient(
                            gradient: Gradient(colors: [Color.cyan, Color.purple, Color.green]),
                            startPoint: .leading,
                            endPoint: .trailing),
                        phaseAnimation: $isAnimating
                    )
                })
            }
            .onAppear {
                isAnimating = true
            }
            .background(Color.black.opacity(0.8))
            .clipShape(Circle())
            .shadow(color: .indigo.opacity(0.5), radius: 20, x: 0, y: 10)
            .padding()
        }
    }
}
