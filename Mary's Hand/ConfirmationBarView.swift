import SwiftUI

// MARK: - Uber Eats-style sliding confirmation bar
// Shows a 5-second progress bar. User can tap "Undo" to cancel before it completes.
struct ConfirmationBarView: View {
    let message: String
    let icon: String
    let duration: TimeInterval
    let onConfirm: () -> Void
    let onCancel: () -> Void

    @State private var progress: CGFloat = 0
    @State private var timer: Timer?
    @State private var cancelled = false

    init(
        message: String,
        icon: String = "checkmark.circle.fill",
        duration: TimeInterval = 2.5,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.message = message
        self.icon = icon
        self.duration = duration
        self.onConfirm = onConfirm
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.sunGold)

                Text(message)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)

                Spacer()

                Button {
                    cancelAction()
                } label: {
                    Text("Undo")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.bcuMaroon)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.bcuMaroon.opacity(0.15))
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Undo \(message)")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            // Progress bar
            GeometryReader { geo in
                Rectangle()
                    .fill(Color.sunGold)
                    .frame(width: geo.size.width * progress, height: 3)
                    .animation(.linear(duration: 0.05), value: progress)
            }
            .frame(height: 3)
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderSubtle, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
        .onAppear {
            startTimer()
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    private func startTimer() {
        let interval: TimeInterval = 0.05
        let steps = duration / interval
        var current: CGFloat = 0

        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { t in
            current += 1
            progress = current / CGFloat(steps)

            if progress >= 1.0 {
                t.invalidate()
                if !cancelled {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onConfirm()
                }
            }
        }
    }

    private func cancelAction() {
        cancelled = true
        timer?.invalidate()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        onCancel()
    }
}

// MARK: - View modifier for easy use
struct ConfirmationBarModifier: ViewModifier {
    @Binding var isPresented: Bool
    let message: String
    let icon: String
    let duration: TimeInterval
    let onConfirm: () -> Void

    func body(content: Content) -> some View {
        ZStack(alignment: .bottom) {
            content

            if isPresented {
                ConfirmationBarView(
                    message: message,
                    icon: icon,
                    duration: duration,
                    onConfirm: {
                        withAnimation(.spring(response: 0.3)) {
                            isPresented = false
                        }
                        onConfirm()
                    },
                    onCancel: {
                        withAnimation(.spring(response: 0.3)) {
                            isPresented = false
                        }
                    }
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 70)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: isPresented)
    }
}

extension View {
    func confirmationBar(
        isPresented: Binding<Bool>,
        message: String,
        icon: String = "checkmark.circle.fill",
        duration: TimeInterval = 2.5,
        onConfirm: @escaping () -> Void
    ) -> some View {
        modifier(ConfirmationBarModifier(
            isPresented: isPresented,
            message: message,
            icon: icon,
            duration: duration,
            onConfirm: onConfirm
        ))
    }
}
