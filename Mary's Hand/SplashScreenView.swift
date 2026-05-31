import SwiftUI

struct SplashScreenView: View {
    @State private var showLogo = false
    @State private var showTitle = false
    @State private var showSubtitle = false
    @State private var fadeOut = false

    var body: some View {
        ZStack {
            // Dark background
            Color(red: 0.02, green: 0.02, blue: 0.04)
                .ignoresSafeArea()

            // Subtle aurora blobs (static, no animation needed)
            Circle()
                .fill(Color.bcuMaroon.opacity(0.5))
                .frame(width: 300, height: 300)
                .blur(radius: 100)
                .offset(x: -50, y: -100)

            Circle()
                .fill(Color.sunGold.opacity(0.3))
                .frame(width: 250, height: 250)
                .blur(radius: 100)
                .offset(x: 60, y: 80)

            VStack(spacing: 20) {
                // Logo
                Image("splash_logo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 160, height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .scaleEffect(showLogo ? 1.0 : 0.3)
                    .opacity(showLogo ? 1 : 0)

                // App name
                Text("Mary's Hand")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .opacity(showTitle ? 1 : 0)
                    .offset(y: showTitle ? 0 : 20)

                // Tagline
                Text("Your community, always within reach.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .opacity(showSubtitle ? 1 : 0)
                    .offset(y: showSubtitle ? 0 : 10)
            }
        }
        .opacity(fadeOut ? 0 : 1)
        .onAppear {
            if AccessibilityHelper.prefersReducedMotion {
                // Skip animations, show everything immediately
                showLogo = true
                showTitle = true
                showSubtitle = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    fadeOut = true
                }
            } else {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    showLogo = true
                }
                withAnimation(.easeOut(duration: 0.5).delay(0.4)) {
                    showTitle = true
                }
                withAnimation(.easeOut(duration: 0.5).delay(0.7)) {
                    showSubtitle = true
                }
                withAnimation(.easeInOut(duration: 0.4).delay(2.1)) {
                    fadeOut = true
                }
            }
        }
    }
}
