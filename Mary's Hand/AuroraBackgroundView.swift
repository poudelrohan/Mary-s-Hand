import SwiftUI

struct AuroraBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var animate = false
    @State private var pulse = false

    var body: some View {
        ZStack {
            // Base background
            (colorScheme == .dark ? Color(red: 0.02, green: 0.02, blue: 0.04) : Color.white)
                .ignoresSafeArea()

            // Blob 1: BCU Maroon — large, slow drift
            Circle()
                .fill(Color.bcuMaroon.opacity(colorScheme == .dark ? 0.9 : 0.15))
                .frame(width: 400, height: 400)
                .blur(radius: colorScheme == .dark ? 70 : 100)
                .offset(x: animate ? -120 : 120, y: animate ? -80 : 120)

            // Blob 2: Sun Gold — opposite drift
            Circle()
                .fill(Color.sunGold.opacity(colorScheme == .dark ? 0.7 : 0.12))
                .frame(width: 350, height: 350)
                .blur(radius: colorScheme == .dark ? 70 : 100)
                .offset(x: animate ? 130 : -110, y: animate ? 100 : -120)

            // Blob 3: Deep Maroon accent
            Circle()
                .fill(
                    colorScheme == .dark
                        ? Color.bcuMaroon.opacity(0.6)
                        : Color(red: 0.96, green: 0.92, blue: 0.84).opacity(0.08)
                )
                .frame(width: 280, height: 280)
                .blur(radius: colorScheme == .dark ? 55 : 100)
                .offset(x: pulse ? -60 : 70, y: pulse ? 160 : -140)
        }
        .drawingGroup() // Rasterize blur stack into single Metal texture
        .ignoresSafeArea()
        .onAppear {
            if !AccessibilityHelper.prefersReducedMotion {
                withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                    animate.toggle()
                }
                withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true).delay(1.5)) {
                    pulse.toggle()
                }
            }
        }
    }
}

#Preview("Dark Mode") {
    AuroraBackgroundView()
        .preferredColorScheme(.dark)
}

#Preview("Light Mode") {
    AuroraBackgroundView()
        .preferredColorScheme(.light)
}
