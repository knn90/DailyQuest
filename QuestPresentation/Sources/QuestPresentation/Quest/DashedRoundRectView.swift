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
        
        let average = (size.width + size.height) / 2.0
        let edge = average - lineWidth - (cornerRadius / 2.0)
        self.dashLength =  edge * 2.0 / CGFloat(dashCount)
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
}
