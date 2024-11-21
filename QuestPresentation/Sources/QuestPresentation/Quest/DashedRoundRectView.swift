//
//  DashedRoundRectView.swift
//
//
//  Created by Khoi Nguyen on 12/11/24.
//

import SwiftUI

struct DashedRoundRectView<DashColor: ShapeStyle>: View {
    let lineWidth: CGFloat
    let dashCount: Int
    let size: CGSize
    let cornerRadius: CGFloat
    let dashPhase: CGFloat
    let dashLength: CGFloat
    let dashColor: DashColor
    
    @State private var phaseAnimation: Bool = false
    
    init(
        lineWidth: CGFloat,
        dashCount: Int,
        size: CGSize,
        cornerRadius: CGFloat,
        dashColor: DashColor
    ) {
        self.lineWidth = lineWidth
        self.dashCount = dashCount
        self.size = size
        self.cornerRadius = cornerRadius
        self.dashColor = dashColor
        
        let perimeter = 2 * (size.width + size.height)
        - (lineWidth * 4)
        - (8 * cornerRadius)
        + (2 * .pi * cornerRadius)
        self.dashLength = perimeter / CGFloat(dashCount * 2)
        self.dashPhase = dashLength * 2.0
    }
    
    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .strokeBorder(dashColor,
                          style: StrokeStyle(
                            lineWidth: lineWidth,
                            lineCap: .round,
                            lineJoin: .round,
                            dash: [dashLength],
                            dashPhase: phaseAnimation ? dashPhase : 0))
            .frame(width: size.width, height: size.height)
            .animation(phaseAnimation 
                       ? Animation.linear(duration: 2).repeatForever(autoreverses: false)
                       : Animation.default, value: phaseAnimation)
            .onAppear {
                    phaseAnimation = true
            }
            .onDisappear {
                    phaseAnimation = false
            }
    }
}
#Preview {
    ZStack {
        Color.black
            .ignoresSafeArea()
        Text("Content")
            .font(.title2)
            .foregroundStyle(Color.white)
            .frame(width: 200, height: 300)
            .overlay {
                DashedRoundRectView(
                    lineWidth: 3,
                    dashCount: 4,
                    size: CGSize(width: 200, height: 300),
                    cornerRadius: 20,
                    dashColor: LinearGradient(
                        gradient: Gradient(colors: [Color.cyan, Color.purple, Color.green]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            }
            .background(Color.black.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .indigo.opacity(0.5), radius: 20, x: 0, y: 10)
            .padding()
    }
}
