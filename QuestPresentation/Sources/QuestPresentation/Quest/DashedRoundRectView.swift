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
    
    init(lineWidth: CGFloat, dashCount: Int, size: CGSize, cornerRadius: CGFloat, dashColor: DashColor) {
        self.lineWidth = lineWidth
        self.dashCount = dashCount
        self.size = size
        self.cornerRadius = cornerRadius
        self.dashColor = dashColor
        
        let perimeter = DashedRoundRectView.roundedRectanglePerimeter(
            width: size.width,
            height: size.height,
            cornerRadius: cornerRadius
        )
        self.dashLength = perimeter / CGFloat(dashCount * 2)
        self.dashPhase = dashLength * 2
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
                       ? Animation.linear(duration: 1).repeatForever(autoreverses: false)
                       : Animation.default, value: phaseAnimation)
            .onAppear {
                withAnimation {
                    phaseAnimation = true
                }
            }
            .onDisappear {
                withAnimation {
                    phaseAnimation = false
                }
            }
    }
    
    static private func roundedRectanglePerimeter(width: CGFloat, height: CGFloat, cornerRadius: CGFloat) -> CGFloat {
        let straightEdges = 2 * (width + height) - 8 * cornerRadius
        let cornerArcs = 2 * .pi * cornerRadius
        return straightEdges + cornerArcs
    }
}
#Preview {
    ZStack {
        Color.black
            .ignoresSafeArea()
        DashedRoundRectView(
            lineWidth: 3,
            dashCount: 2,
            size: CGSize(width: 200, height: 100),
            cornerRadius: 20,
            dashColor: LinearGradient(
                gradient: Gradient(colors: [Color.cyan, Color.white, Color.green]),
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .background(Color.black.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .cyan.opacity(0.5), radius: 15, x: 0, y: 10)
        .padding()
    }
}
