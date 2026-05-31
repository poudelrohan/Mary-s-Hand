import SwiftUI
import SwiftData
import MapKit

struct ClaimConfirmationView: View {
    let item: FoodItem
    let onConfirm: () -> Void

    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var showClaimBar = false

    private var isExpiringSoon: Bool {
        guard let exp = item.expirationDate else { return false }
        return exp.timeIntervalSince(Date()) < 24 * 60 * 60 && exp > Date()
    }

    private var placeholderColor: Color {
        switch item.category {
        case "Produce": return .green
        case "Canned": return .brown
        case "Meal": return .orange
        case "Dairy": return .blue
        case "Bakery": return .pink
        case "Frozen": return .cyan
        default: return .gray
        }
    }

    var body: some View {
        ZStack {
            Color.surfacePrimary.opacity(0.6).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {

                    // MARK: - Header with Close Button
                    HStack {
                        Text("Claim Item")
                            .font(.headline)
                            .glassText()
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.textSecondary)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(.ultraThinMaterial))
                                .overlay(Circle().stroke(Color.borderSubtle, lineWidth: 1))
                        }
                        .accessibilityLabel("Close")
                    }

                    // MARK: - Item Photo
                    if item.imageData != nil {
                        CachedItemImage(item: item)
                            .frame(height: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 20)
                                .fill(placeholderColor.opacity(0.7))
                                .frame(height: 200)

                            Image(systemName: item.categoryIcon)
                                .font(.system(size: 50))
                                .foregroundStyle(Color.textSecondary)
                        }
                    }

                    // MARK: - Title
                    Text(item.title)
                        .font(.headline)
                        .glassText()

                    // MARK: - Description
                    if !item.itemDescription.isEmpty {
                        Text(item.itemDescription)
                            .font(.subheadline)
                            .foregroundStyle(Color.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    // MARK: - Expiration Info
                    if let exp = item.expirationDate {
                        HStack(spacing: 6) {
                            Image(systemName: "clock.badge.exclamationmark")
                                .font(.caption)
                            Text("Expires: \(exp, format: .dateTime.month(.abbreviated).day())")
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(isExpiringSoon ? .orange : Color.textSecondary)
                    }

                    // MARK: - Posted By
                    HStack(spacing: 6) {
                        Image(systemName: "person.circle")
                            .font(.caption)
                        Text("Posted by \(item.postedByName.isEmpty ? "Anonymous" : item.postedByName)")
                            .font(.subheadline)
                    }
                    .foregroundStyle(Color.textSecondary)

                    // MARK: - Mini Map
                    if let coordinate = item.coordinate {
                        let region = MKCoordinateRegion(
                            center: coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
                        )
                        Map(initialPosition: .region(region)) {
                            Marker(item.title, coordinate: coordinate)
                                .tint(Color.bcuMaroon)
                        }
                        .frame(height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .allowsHitTesting(false)
                    }

                    // MARK: - Buttons
                    if !showClaimBar {
                        VStack(spacing: 12) {
                            Button {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                    showClaimBar = true
                                }
                            } label: {
                            HStack {
                                Image(systemName: "hand.raised.fill")
                                Text("Claim Item")
                                    .fontWeight(.semibold)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.bcuMaroon.opacity(0.8))
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                            .overlay(
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(Color.borderSubtle, lineWidth: 1)
                            )
                            .shadow(color: Color.bcuMaroon.opacity(0.4), radius: 10, x: 0, y: 5)
                        }
                        .foregroundStyle(Color.textPrimary)

                        Button {
                            dismiss()
                        } label: {
                            Text("Cancel")
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }
                    }
                }
                .padding(24)
            }
            .glassContainer(cornerRadius: 25)
            .padding(.horizontal, 16)
            .padding(.vertical, 40)

            // Confirmation bar overlay
            if showClaimBar {
                VStack {
                    Spacer()
                    ConfirmationBarView(
                        message: "Claiming \(item.title)...",
                        icon: "hand.raised.fill",
                        duration: 1.8,
                        onConfirm: {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            onConfirm()
                            appState.addXP(10)
                            UIAccessibility.post(notification: .announcement, argument: "Item claimed successfully")
                            dismiss()
                        },
                        onCancel: {
                            withAnimation(.spring(response: 0.3)) {
                                showClaimBar = false
                            }
                        }
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 50)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}
