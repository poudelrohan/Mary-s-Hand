import SwiftUI
import SwiftData

struct ContentView: View {
    @StateObject var appState = AppState()
    @State private var showSplash = true
    @State private var showOnboarding = false
    @State private var onboardingName = ""

    init() {
        UITabBar.appearance().isHidden = true
    }

    var body: some View {
        ZStack {
            ZStack {
                // Global Background
                AuroraBackgroundView()
                    .onTapGesture { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }

                VStack(spacing: 0) {
                    // Main Content
                    Group {
                        switch appState.selectedTab {
                        case 0: HomeView().ignoresSafeArea(.keyboard, edges: .bottom)
                        case 1: CommunityView().ignoresSafeArea(.keyboard, edges: .bottom)
                        case 2: AuraMapView().ignoresSafeArea(.keyboard, edges: .bottom)
                        case 3: KitchenAIView()
                        default: HomeView().ignoresSafeArea(.keyboard, edges: .bottom)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.98)),
                        removal: .opacity
                    ))
                    .animation(AccessibilityHelper.prefersReducedMotion ? .none : .spring(response: 0.25, dampingFraction: 0.9), value: appState.selectedTab)

                    // Custom Glass Tab Bar
                    HStack {
                        TabButton(icon: "house.fill", title: "Home", isSelected: appState.selectedTab == 0) { appState.selectedTab = 0 }
                        Spacer()
                        TabButton(icon: "person.3.fill", title: "Share", isSelected: appState.selectedTab == 1) { appState.selectedTab = 1 }
                        Spacer()
                        TabButton(icon: "map.fill", title: "Map", isSelected: appState.selectedTab == 2) { appState.selectedTab = 2 }
                        Spacer()
                        TabButton(icon: "sparkles", title: "AI", isSelected: appState.selectedTab == 3) { appState.selectedTab = 3 }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
                    .padding(.bottom, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(.horizontal, 8)
                    .padding(.bottom, 2)
                    .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
                    .ignoresSafeArea(.keyboard, edges: .bottom)
                }
            }

            // Splash screen overlay
            if showSplash {
                SplashScreenView()
                    .ignoresSafeArea()
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            showSplash = false
                        }
                    }
            }
        }
        .statusBarHidden(true)
        .environmentObject(appState)
        .preferredColorScheme(appState.resolvedColorScheme)
        .environment(\.appFontDesign, appState.fontDesign)
        .environment(\.isDyslexicFont, appState.isDyslexicFont)
        .fontDesign(appState.isDyslexicFont ? nil : appState.fontDesign)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .onAppear {
            if !appState.hasCompletedOnboarding {
                showOnboarding = true
            }
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(
                onboardingName: $onboardingName,
                showOnboarding: $showOnboarding
            )
            .environmentObject(appState)
        }
    }
}

struct TabButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            action()
        }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                    .symbolEffect(.bounce, value: isSelected)

                Text(title)
                    .font(.caption2)
                    .fontWeight(.medium)
            }
            .foregroundStyle(isSelected ? Color.sunGold : Color.textSecondary)
            .scaleEffect(isSelected ? 1.1 : 1.0)
            .animation(AccessibilityHelper.prefersReducedMotion ? .none : .spring(response: 0.35, dampingFraction: 0.6, blendDuration: 0), value: isSelected)
            .frame(width: 60)
        }
        .accessibilityLabel("\(title) tab")
        .accessibilityHint("Double tap to switch to this tab")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Onboarding View
struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Binding var onboardingName: String
    @Binding var showOnboarding: Bool

    private var trimmedName: String {
        onboardingName.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        ZStack {
            Color.surfacePrimary.ignoresSafeArea()
            AuroraBackgroundView()

            VStack(spacing: 30) {
                Spacer()

                // App icon area
                Image(systemName: "hands.and.sparkles.fill")
                    .font(.system(size: 70))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.bcuMaroon, Color.sunGold],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Text("Mary's Hand")
                    .font(.largeTitle.bold())
                    .glassText()

                Text("Eat well on any budget")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)

                Spacer()

                // Name input
                VStack(alignment: .leading, spacing: 8) {
                    Text("What should we call you?")
                        .font(.headline)
                        .glassText()

                    TextField("Your name", text: $onboardingName)
                        .foregroundStyle(Color.textPrimary)
                        .padding()
                        .glassContainer(cornerRadius: 15)
                }
                .padding(.horizontal, 30)

                // Get Started button
                LiquidGlassButton(title: "Get Started", icon: "arrow.right", action: {
                    appState.userName = trimmedName
                    if appState.userName.isEmpty { appState.userName = "Friend" }
                    appState.hasCompletedOnboarding = true
                    SeedData.personalizeData(context: modelContext, userName: appState.userName)
                    showOnboarding = false
                })
                .padding(.horizontal, 30)
                .disabled(trimmedName.isEmpty)
                .opacity(trimmedName.isEmpty ? 0.5 : 1)

                Spacer()
            }
        }
        .preferredColorScheme(appState.resolvedColorScheme)
        .interactiveDismissDisabled()
    }
}

#Preview {
    ContentView()
}
