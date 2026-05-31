import SwiftUI
import SwiftData
import MapKit

struct ItemDetailView: View {
    let item: FoodItem

    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var locationManager = LocationManager.shared

    @State private var showClaimSheet = false

    // MARK: - Computed Properties

    private var statusColor: Color {
        switch item.status {
        case .available: return .green
        case .claimed: return Color.sunGold
        case .expired: return .red
        }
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

    private var isExpiringSoon: Bool {
        guard let exp = item.expirationDate else { return false }
        return exp.timeIntervalSince(Date()) < 24 * 60 * 60 && exp > Date()
    }

    private var isClaimedByCurrentUser: Bool {
        item.status == .claimed && item.claimedByName == appState.userName
    }

    private var isClaimedByOther: Bool {
        item.status == .claimed && item.claimedByName != appState.userName
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            Color.surfacePrimary.opacity(0.6).ignoresSafeArea()

            VStack(spacing: 0) {
                // MARK: - Header
                headerBar

                // MARK: - Scrollable Content
                ScrollView {
                    VStack(spacing: 20) {
                        photoSection
                        titleAndCategory
                        expirationSection
                        descriptionSection
                        postedBySection
                        pickupLocationSection
                        actionButton
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                }
            }
        }
        .sheet(isPresented: $showClaimSheet) {
            ClaimConfirmationView(item: item) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    item.status = .claimed
                    item.claimedByName = appState.userName
                    item.claimedDate = Date()
                }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                UIAccessibility.post(notification: .announcement, argument: "\(item.title) claimed successfully")
            }
            .environmentObject(appState)
            .presentationDetents([.large])
            .presentationBackground(.clear)
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundStyle(Color.textPrimary)
                    .padding(10)
                    .glassContainer(cornerRadius: 12)
            }

            Spacer()

            Text("Item Details")
                .font(.headline)
                .glassText()

            Spacer()

            // Status badge
            Text(item.isExpired ? "Expired" : item.status.rawValue)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(statusColor.opacity(item.isExpired ? 0.3 : 0.25))
                .foregroundStyle(item.isExpired ? .red : statusColor)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(statusColor.opacity(0.4), lineWidth: 1)
                )
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    // MARK: - Photo Section

    private var photoSection: some View {
        Group {
            if item.imageData != nil {
                CachedItemImage(item: item)
                    .frame(maxWidth: .infinity)
                    .frame(height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(placeholderColor.opacity(0.6))
                        .frame(height: 250)

                    Image(systemName: item.categoryIcon)
                        .font(.system(size: 60))
                        .foregroundStyle(Color.textTertiary)
                }
            }
        }
    }

    // MARK: - Title & Category

    private var titleAndCategory: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(item.title)
                .font(.title2.bold())
                .glassText()

            HStack(spacing: 6) {
                Image(systemName: item.categoryIcon)
                    .font(.caption)
                    .foregroundStyle(placeholderColor)
                Text(item.category)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(placeholderColor.opacity(0.2))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(placeholderColor.opacity(0.3), lineWidth: 1)
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Expiration

    @ViewBuilder
    private var expirationSection: some View {
        if let exp = item.expirationDate {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.subheadline)
                    Text("Expires \(exp, format: .dateTime.month(.abbreviated).day().hour().minute())")
                        .font(.subheadline)
                }
                .foregroundStyle(Color.textSecondary)

                if item.isExpired {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                        Text("Expired")
                            .font(.caption.bold())
                    }
                    .foregroundStyle(.red)
                } else if isExpiringSoon {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                        Text("Expiring Soon!")
                            .font(.caption.bold())
                    }
                    .foregroundStyle(.orange)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .glassContainer(cornerRadius: 15)
        }
    }

    // MARK: - Description

    @ViewBuilder
    private var descriptionSection: some View {
        if !item.itemDescription.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Description")
                    .font(.subheadline.bold())
                    .glassText()

                Text(item.itemDescription)
                    .font(.body)
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .glassContainer(cornerRadius: 15)
        }
    }

    // MARK: - Posted By

    private var postedBySection: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.circle.fill")
                .font(.title3)
                .foregroundStyle(Color.sunGold)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.postedByName.isEmpty ? "Anonymous" : item.postedByName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.textPrimary)

                Text(timeSincePosted(item.postedDate))
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer()
        }
        .padding(14)
        .glassContainer(cornerRadius: 15)
    }

    // MARK: - Pickup Location

    @ViewBuilder
    private var pickupLocationSection: some View {
        if let coordinate = item.coordinate {
            VStack(alignment: .leading, spacing: 12) {
                Text("Pickup Location")
                    .font(.subheadline.bold())
                    .glassText()

                let region = MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
                )
                Map(initialPosition: .region(region)) {
                    Marker(item.title, coordinate: coordinate)
                        .tint(Color.bcuMaroon)
                }
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 15))
                .allowsHitTesting(false)

                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.caption)
                            .foregroundStyle(Color.sunGold)
                        Text(AppState.distanceString(from: locationManager.userLocation, to: item.coordinate))
                            .font(.subheadline)
                            .foregroundStyle(Color.textSecondary)
                    }

                    Spacer()

                    Button {
                        openDirections(to: coordinate)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                .font(.caption)
                            Text("Get Directions")
                                .font(.caption.bold())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.bcuMaroon.opacity(0.6))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(Color.borderSubtle, lineWidth: 1)
                        )
                    }
                    .foregroundStyle(Color.textPrimary)
                }
            }
            .padding(14)
            .glassContainer(cornerRadius: 15)
        }
    }

    // MARK: - Action Button

    private var actionButton: some View {
        Group {
            if item.isExpired {
                HStack {
                    Image(systemName: "clock.badge.exclamationmark")
                    Text("This item has expired")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.textTertiary)
                .padding()
                .frame(maxWidth: .infinity)
                .glassContainer(cornerRadius: 15)
            } else if isClaimedByCurrentUser {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.sunGold)
                    Text("You claimed this")
                        .foregroundStyle(Color.sunGold)
                }
                .font(.subheadline.weight(.medium))
                .padding()
                .frame(maxWidth: .infinity)
                .glassContainer(cornerRadius: 15)
            } else if isClaimedByOther {
                HStack {
                    Image(systemName: "person.fill.checkmark")
                    Text("Claimed by \(item.claimedByName ?? "someone")")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.textTertiary)
                .padding()
                .frame(maxWidth: .infinity)
                .glassContainer(cornerRadius: 15)
            } else {
                LiquidGlassButton(
                    title: "Claim This Item",
                    icon: "hand.raised.fill",
                    action: { showClaimSheet = true }
                )
            }
        }
    }

    // MARK: - Helpers

    private func timeSincePosted(_ date: Date) -> String {
        let seconds = Int(Date().timeIntervalSince(date))
        if seconds < 60 { return "Just now" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes)m ago" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)h ago" }
        let days = hours / 24
        return "\(days)d ago"
    }

    private func openDirections(to coordinate: CLLocationCoordinate2D) {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let mapItem = MKMapItem(location: location, address: nil)
        mapItem.name = item.title
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
        ])
    }
}

#Preview {
    ItemDetailView(item: FoodItem(
        title: "Fresh Apples",
        category: "Produce",
        itemDescription: "A bag of fresh red apples from the farmer's market.",
        postedByName: "John"
    ))
    .environmentObject(AppState())
    .modelContainer(for: FoodItem.self, inMemory: true)
}
