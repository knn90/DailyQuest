import Core
import SwiftUI

struct TodayView: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("Today")
                .font(.dqTitle)
                .foregroundStyle(Color.dqPrimary)
            Text("Your habits will appear here.")
                .font(.dqBody)
                .foregroundStyle(Color.dqAccent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.dqBackground)
    }
}

#Preview {
    TodayView()
}
