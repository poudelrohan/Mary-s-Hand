import SwiftUI

// MARK: - Accessibility Helpers
struct AccessibilityHelper {
    static var prefersReducedMotion: Bool {
        UIAccessibility.isReduceMotionEnabled
    }
    static var prefersBoldText: Bool {
        UIAccessibility.isBoldTextEnabled
    }
    static var prefersReducedTransparency: Bool {
        UIAccessibility.isReduceTransparencyEnabled
    }
}

// MARK: - Design Constants
enum AppSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
}
enum AppRadius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 14
    static let lg: CGFloat = 20
    static let xl: CGFloat = 28
}

// MARK: - Colors
extension Color {
    static let bcuMaroon = Color(hex: 0x860038)
    static let sunGold = Color(hex: 0xFDB913)

    // Helper init for hex colors
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 08) & 0xff) / 255,
            blue: Double((hex >> 00) & 0xff) / 255,
            opacity: alpha
        )
    }
}

// MARK: - Semantic Colors (adaptive)
extension Color {
    // Primary text
    static let textPrimary = Color(.label)
    static let textSecondary = Color(.secondaryLabel)
    static let textTertiary = Color(.tertiaryLabel)

    // Surfaces
    static let surfacePrimary = Color(.systemBackground)
    static let surfaceSecondary = Color(.secondarySystemBackground)

    // Borders
    static let borderSubtle = Color(.separator)
    static let borderMedium = Color(.opaqueSeparator)
}

// MARK: - App Font Environment Keys
struct AppFontDesignKey: EnvironmentKey {
    static let defaultValue: Font.Design = .default
}

struct AppDyslexicKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var appFontDesign: Font.Design {
        get { self[AppFontDesignKey.self] }
        set { self[AppFontDesignKey.self] = newValue }
    }
    var isDyslexicFont: Bool {
        get { self[AppDyslexicKey.self] }
        set { self[AppDyslexicKey.self] = newValue }
    }
}

// MARK: - App Font Modifier
struct AppFontModifier: ViewModifier {
    let style: Font.TextStyle
    let weight: Font.Weight

    @Environment(\.appFontDesign) private var fontDesign
    @Environment(\.isDyslexicFont) private var isDyslexic

    func body(content: Content) -> some View {
        content.font(resolvedFont)
    }

    private var resolvedFont: Font {
        if isDyslexic {
            return Font.custom("OpenDyslexic", size: sizeFor(style), relativeTo: style)
        } else if fontDesign == .rounded {
            return Font.system(style, design: .rounded).weight(weight)
        } else {
            return Font.system(style, design: fontDesign).weight(weight)
        }
    }

    private func sizeFor(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline: return 17
        case .body: return 17
        case .subheadline: return 15
        case .caption: return 12
        case .caption2: return 11
        default: return 17
        }
    }
}

extension View {
    func appFont(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> some View {
        self.modifier(AppFontModifier(style: style, weight: weight))
    }
}

// MARK: - Glass Text Styles
struct GlassTextStyle: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.textPrimary)
            .shadow(
                color: colorScheme == .dark ? .black.opacity(0.3) : .clear,
                radius: 2, x: 0, y: 1
            )
    }
}

// MARK: - Glass Container
struct GlassEffectContainer: ViewModifier {
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .background(
                AccessibilityHelper.prefersReducedTransparency
                    ? AnyShapeStyle(Color.surfaceSecondary)
                    : AnyShapeStyle(.ultraThinMaterial)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.borderSubtle, lineWidth: 1)
            )
    }
}

// MARK: - Liquid Glass Button
struct LiquidGlassButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    var color: Color = .bcuMaroon

    var body: some View {
        Button(action: {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            action()
        }) {
            HStack {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .fontWeight(.semibold)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(
                ZStack {
                    Rectangle()
                        .fill(color.opacity(0.6))
                    Rectangle()
                        .fill(.ultraThinMaterial)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(.white.opacity(0.3), lineWidth: 1)
            )
            .shadow(color: color.opacity(0.3), radius: 10, x: 0, y: 5)
        }
        .buttonStyle(LiquidGlassPressStyle())
        .foregroundStyle(Color.textPrimary)
    }
}

// Pressed state: subtle scale + dim
private struct LiquidGlassPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Typing Indicator
struct TypingIndicator: View {
    @State private var animating = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.white.opacity(0.6))
                    .frame(width: 8, height: 8)
                    .scaleEffect(animating ? 1.0 : 0.5)
                    .opacity(animating ? 1.0 : 0.3)
                    .animation(
                        .easeInOut(duration: 0.6)
                        .repeatForever()
                        .delay(Double(index) * 0.2),
                        value: animating
                    )
            }
        }
        .onAppear { animating = true }
    }
}

// MARK: - Quick Action Chip
struct QuickActionChip: View {
    let title: String
    let icon: String
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            action()
        }) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .medium))
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                Capsule()
                    .stroke(Color.borderSubtle, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.15), radius: 5, x: 0, y: 3)
        }
        .foregroundStyle(Color.textSecondary)
        .buttonStyle(ChipButtonStyle())
    }
}

// Chip button style with bcuMaroon tint on press
struct ChipButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Capsule()
                    .fill(Color.bcuMaroon.opacity(configuration.isPressed ? 0.4 : 0.0))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Section Header
struct SectionHeader: View {
    let title: String
    var showSeeAll: Bool = true
    var action: (() -> Void)?

    var body: some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .glassText()
            Spacer()
            if showSeeAll, let action {
                Button(action: action) {
                    HStack(spacing: 4) {
                        Text("See All")
                            .font(.subheadline)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                    }
                    .foregroundStyle(Color.sunGold)
                }
            }
        }
    }
}

// MARK: - Compact Bank Card
struct CompactBankCard: View {
    let name: String
    let status: String
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "building.2.fill")
                    .font(.title3)
                    .foregroundStyle(Color.sunGold)
                Text(name)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 4) {
                    Circle()
                        .fill(status == "Open Now" ? Color.green : Color.orange)
                        .frame(width: 6, height: 6)
                    Text(status)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .frame(width: 150, alignment: .leading)
            .padding(12)
            .glassContainer(cornerRadius: 16)
        }
    }
}

// MARK: - Compact Item Row
struct CompactItemRow: View {
    let title: String
    let category: String
    let distance: String
    let categoryIcon: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: categoryIcon)
                .font(.title3)
                .foregroundStyle(Color.sunGold)
                .frame(width: 36, height: 36)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Text(category)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            Text(distance)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .padding(12)
        .glassContainer(cornerRadius: 14)
    }
}

// MARK: - Mini Event Card
struct MiniEventCard: View {
    let title: String
    let date: String
    let clubName: String
    let time: String
    var onVolunteer: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(date)
                        .font(.caption.bold())
                        .foregroundStyle(Color.sunGold)
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)
                }
                Spacer()
                Text(clubName)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Capsule())
                    .foregroundStyle(.white.opacity(0.7))
            }

            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    Text(time)
                        .font(.caption)
                }
                .foregroundStyle(.white.opacity(0.6))

                Spacer()

                Button(action: onVolunteer) {
                    Text("Volunteer")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.bcuMaroon.opacity(0.7))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(.white.opacity(0.2), lineWidth: 1)
                        )
                }
            }
        }
        .padding(16)
        .glassContainer(cornerRadius: 20)
    }
}

// MARK: - Glass Text Field
struct GlassTextField: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.textPrimary)
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md))
            .overlay(RoundedRectangle(cornerRadius: AppRadius.md).stroke(Color.borderSubtle, lineWidth: 1))
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let status: ItemStatus
    var body: some View {
        Text(status.rawValue)
            .font(.caption2.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(statusColor)
            .clipShape(Capsule())
    }
    private var statusColor: Color {
        switch status {
        case .available: return .green
        case .claimed: return .blue
        case .expired: return .red
        }
    }
}

// MARK: - Empty State View
struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.3))
            Text(title)
                .font(.headline)
                .foregroundStyle(.white.opacity(0.5))
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.3))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - User Avatar View
struct UserAvatarView: View {
    let initials: String
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: "person.crop.circle.fill")
            .font(.system(size: size * 0.65, weight: .medium))
            .foregroundStyle(Color.sunGold)
            .frame(width: size, height: size)
            .background(Color.bcuMaroon.opacity(0.8))
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.sunGold.opacity(0.6), lineWidth: 2))
            .accessibilityLabel("Profile picture")
    }
}

// MARK: - Shimmer Loading Modifier
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0),
                            Color.white.opacity(0.15),
                            Color.white.opacity(0)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: geo.size.width * 2)
                    .offset(x: geo.size.width * phase)
                    .onAppear {
                        withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                            phase = 1
                        }
                    }
                }
                .clipped()
            )
    }
}

extension View {
    func shimmer() -> some View {
        modifier(ShimmerModifier())
    }
}

// MARK: - View Extensions
extension View {
    func glassContainer(cornerRadius: CGFloat = 20) -> some View {
        self.modifier(GlassEffectContainer(cornerRadius: cornerRadius))
    }

    func glassText() -> some View {
        self.modifier(GlassTextStyle())
    }

    func glassTextField() -> some View { modifier(GlassTextField()) }
}
