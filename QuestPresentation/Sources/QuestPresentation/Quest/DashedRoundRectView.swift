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
    let duration: CGFloat
    let dashColor: DashColor
    let dashPhase: CGFloat
    let dashLength: CGFloat
    
    @Binding var phaseAnimation: Bool
    
    init(
        lineWidth: CGFloat,
        dashCount: Int,
        size: CGSize,
        cornerRadius: CGFloat,
        duration: CGFloat,
        dashColor: DashColor,
        phaseAnimation: Binding<Bool>
    ) {
        self.lineWidth = lineWidth
        self.dashCount = dashCount
        self.size = size
        self.cornerRadius = cornerRadius
        self.duration = duration
        self.dashColor = dashColor
        self._phaseAnimation = phaseAnimation
        
        let perimeter = 2 * (size.width + size.height)
        - (lineWidth * 4) // subtracted to remove the overlaps at the corners.
        - (8 * cornerRadius) // subtracted to remove the lenght of rounded corner part
        + (2 * .pi * cornerRadius) // added 4 rounded corder which is a whole circle
        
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
                       ? Animation.linear(duration: duration).repeatForever(autoreverses: false)
                       : Animation.default, value: phaseAnimation)
    }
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
            .frame(width: 200, height: 300)
            .overlay {
                GeometryReader(content: { geometry in
                    DashedRoundRectView(
                        lineWidth: 3,
                        dashCount: 4,
                        size: geometry.size,
                        cornerRadius: 20,
                        duration: 2,
                        dashColor: LinearGradient(
                            gradient: Gradient(colors: [Color.cyan, Color.purple, Color.green]),
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        phaseAnimation: $isAnimating
                    )
                })
            }
            .onAppear {
                isAnimating = true
            }
            .background(Color.black.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .indigo.opacity(0.5), radius: 20, x: 0, y: 10)
            .padding()
        }
    }
}

#Preview {
    ContentPreviewView()
}
