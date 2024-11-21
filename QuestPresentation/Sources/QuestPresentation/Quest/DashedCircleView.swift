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
    
    @State private var phaseAnimation: Bool = false
    
    init(
        lineWidth: CGFloat,
        dashCount: Int,
        radius: CGFloat,
        duration: CGFloat,
        dashColor: DashColor
    ) {
        self.lineWidth = lineWidth
        self.dashCount = dashCount
        self.radius = radius
        self.duration = duration
        self.dashColor = dashColor
        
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
            .frame(width: radius, height: radius)
            .animation(phaseAnimation
                       ? Animation.linear(duration: duration).repeatForever(autoreverses: false)
                       : Animation.interactiveSpring, value: phaseAnimation)
            .onAppear {
                phaseAnimation = true
            }
            .onDisappear {
                phaseAnimation = false
            }
            .padding()
    }
}

#Preview {
    ZStack {
        Color.black
            .ignoresSafeArea()
        Text("Content")
            .font(.title2)
            .foregroundStyle(Color.white)
            .overlay {
                DashedCircleView(
                    lineWidth: 4,
                    dashCount: 4,
                    radius: 300,
                    duration: 2,
                    dashColor: LinearGradient(
                        gradient: Gradient(colors: [Color.cyan, Color.purple, Color.green]),
                        startPoint: .leading,
                        endPoint: .trailing)
                )
            }
            .frame(width: 300, height: 300)
            .background(Color.black.opacity(0.8))
            .clipShape(Circle())
            .shadow(color: .indigo.opacity(0.5), radius: 20, x: 0, y: 0)
            .padding()
    }
    
    
}
