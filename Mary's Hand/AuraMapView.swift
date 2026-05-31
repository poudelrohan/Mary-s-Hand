import SwiftUI
import SwiftData
import MapKit

// MARK: - AuraMapView
struct AuraMapView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.modelContext) private var modelContext

    @Query(filter: #Predicate<FoodItem> { $0.statusRaw == "Available" })
    private var availableItems: [FoodItem]

    @Query(sort: \VolunteerEvent.eventDate) private var events: [VolunteerEvent]

    @StateObject private var locationManager = LocationManager.shared

    @State private var position: MapCameraPosition = .region(AppLocation.bcuRegion)

    @State private var selectedItem: FoodItem?
    @State private var selectedEvent: VolunteerEvent?
    @State private var selectedBank: FoodBank?
    @State private var mapHasMoved = false
    @State private var showFoodBanks = false
    @State private var showClaimConfirmation = false
    @State private var pendingClaimItem: FoodItem?

    enum MapFilter: String, CaseIterable {
        case all = "All"
        case food = "Food"
        case events = "Events"
        case banks = "Banks"

        var icon: String {
            switch self {
            case .all: return "square.grid.2x2"
            case .food: return "leaf.fill"
            case .events: return "calendar"
            case .banks: return "building.2.fill"
            }
        }
    }

    @State private var mapFilter: MapFilter = .all

    /// Items that have a valid coordinate
    private var mappableItems: [FoodItem] {
        availableItems.filter { $0.latitude != nil && $0.longitude != nil }
    }

    var body: some View {
        ZStack {
            // MARK: Map
            Map(position: $position) {
                // Blue pulsing dot for user location
                UserAnnotation()

                if mapFilter == .all || mapFilter == .food {
                    ForEach(mappableItems) { item in
                        if let coord = item.coordinate {
                        Annotation(item.title, coordinate: coord) {
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    selectedItem = item
                                    position = .region(
                                        MKCoordinateRegion(
                                            center: coord,
                                            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                        )
                                    )
                                }
                            } label: {
                                FoodAnnotationPin(item: item)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(item.title), \(item.category)")
                        }
                        }
                    }
                }

                // Food bank pins (secondary layer)
                if mapFilter == .banks || (mapFilter == .all && showFoodBanks) {
                    ForEach(appState.foodBanks) { bank in
                        Annotation(bank.name, coordinate: bank.coordinate) {
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    selectedItem = nil
                                    selectedBank = bank
                                    position = .region(
                                        MKCoordinateRegion(
                                            center: bank.coordinate,
                                            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                        )
                                    )
                                }
                            } label: {
                                Image(systemName: "building.2.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.textPrimary)
                                    .padding(8)
                                    .background(Color.sunGold.opacity(0.9))
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.borderSubtle, lineWidth: 1.5))
                                    .shadow(color: Color.surfacePrimary.opacity(0.3), radius: 4, y: 2)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(bank.name), \(bank.status)")
                        }
                    }
                }

                // Event pins
                if mapFilter == .all || mapFilter == .events {
                    ForEach(events.filter { $0.latitude != nil && $0.longitude != nil }) { event in
                        if let coord = event.coordinate {
                            Annotation(event.title, coordinate: coord) {
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        selectedItem = nil
                                        selectedBank = nil
                                        selectedEvent = event
                                        position = .region(
                                            MKCoordinateRegion(
                                                center: coord,
                                                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                            )
                                        )
                                    }
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(Color.sunGold.opacity(0.9))
                                            .frame(width: 36, height: 36)
                                            .shadow(color: Color.sunGold.opacity(0.5), radius: 6, y: 2)
                                        Image(systemName: "calendar")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .mapControls {
                MapUserLocationButton()
                    .mapControlVisibility(.visible)
            }
            .safeAreaPadding(.top, 30)
            .onMapCameraChange { _ in
                if !mapHasMoved { mapHasMoved = true }
            }
            .ignoresSafeArea()
            .onAppear {
                // Ensure location permission is requested
                _ = locationManager.authorizationStatus
                // If we have a real location, center on it
                if let loc = locationManager.userLocation {
                    position = .region(MKCoordinateRegion(
                        center: loc,
                        span: MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
                    ))
                }
            }
            .onReceive(locationManager.$userLocation) { newLoc in
                // Center on user's first real location update
                if let loc = newLoc, !mapHasMoved {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        position = .region(MKCoordinateRegion(
                            center: loc,
                            span: MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
                        ))
                    }
                }
            }

            // Dismiss selected item/event on tap outside
            if selectedItem != nil || selectedEvent != nil {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            selectedItem = nil
                            selectedEvent = nil
                        }
                    }
            }

            // MARK: Header + Filter bar
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Explore")
                        .font(.title2.bold())
                        .glassText()
                    Spacer()
                    Image(systemName: "map.fill")
                        .font(.title2)
                        .foregroundStyle(Color.sunGold)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 6)

                // Filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MapFilter.allCases, id: \.self) { filter in
                            Button {
                                withAnimation(.spring(response: 0.3)) {
                                    mapFilter = filter
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: filter.icon)
                                        .font(.caption2.weight(.semibold))
                                    Text(filter.rawValue)
                                        .font(.caption.weight(.semibold))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(mapFilter == filter ? Color.bcuMaroon : Color.surfacePrimary.opacity(0.8))
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Color.borderSubtle, lineWidth: 1))
                                .foregroundStyle(mapFilter == filter ? .white : Color.textPrimary)
                                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }

                Spacer()
            }
            .background(
                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [.black.opacity(0.5), .black.opacity(0.3), .black.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 120)
                    Spacer()
                }
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
            )

            // MARK: Floating buttons (bottom-right, Apple Maps style)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 10) {
                        // Location button
                        Button {
                            // Request permission if needed
                            if locationManager.authorizationStatus == .notDetermined {
                                CLLocationManager().requestWhenInUseAuthorization()
                            }
                            withAnimation(.easeInOut(duration: 0.4)) {
                                if let loc = locationManager.userLocation {
                                    position = .region(MKCoordinateRegion(
                                        center: loc,
                                        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                    ))
                                } else {
                                    position = .region(AppLocation.bcuRegion)
                                }
                            }
                        } label: {
                            Image(systemName: locationManager.userLocation != nil ? "location.fill" : "location")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(locationManager.userLocation != nil ? Color.accentColor : Color.textPrimary)
                                .frame(width: 44, height: 44)
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.borderSubtle, lineWidth: 1))
                                .shadow(color: Color.surfacePrimary.opacity(0.3), radius: 6, y: 3)
                        }
                        .accessibilityLabel("Center map on my location")
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, (selectedItem != nil || selectedBank != nil || selectedEvent != nil) ? 220 : 70)
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: selectedItem != nil)
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: selectedBank != nil)
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: selectedEvent != nil)
                }
            }


            // MARK: Selected Item Detail Card
            if let item = selectedItem {
                VStack {
                    Spacer()

                    VStack(spacing: 12) {
                        // Top row: image + info + close
                        HStack(spacing: 14) {
                            Group {
                                if item.imageData != nil {
                                    CachedItemImage(item: item)
                                } else {
                                    ZStack {
                                        categoryColor(for: item.category)
                                        Image(systemName: item.categoryIcon)
                                            .font(.title2)
                                            .foregroundStyle(Color.textSecondary)
                                    }
                                }
                            }
                            .frame(width: 70, height: 70)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(.headline)
                                    .glassText()
                                    .lineLimit(1)

                                HStack(spacing: 5) {
                                    Image(systemName: item.categoryIcon)
                                        .font(.caption)
                                        .foregroundStyle(categoryColor(for: item.category))
                                    Text(item.category)
                                        .font(.subheadline)
                                        .foregroundStyle(Color.textSecondary)
                                }

                                HStack(spacing: 4) {
                                    Image(systemName: "person.fill")
                                        .font(.caption2)
                                    Text(item.postedByName)
                                        .font(.caption)
                                }
                                .foregroundStyle(Color.textTertiary)
                            }

                            Spacer()

                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    selectedItem = nil
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color.textTertiary)
                            }
                        }

                        // Description
                        if !item.itemDescription.isEmpty {
                            Text(item.itemDescription)
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        // Expiration row
                        if let exp = item.expirationDate {
                            HStack(spacing: 6) {
                                Image(systemName: "clock")
                                    .font(.caption2)
                                let isExpiringSoon = exp.timeIntervalSince(Date()) < 24 * 60 * 60 && exp > Date()
                                Text("Expires \(exp, format: .dateTime.month(.abbreviated).day())")
                                    .font(.caption)
                                    .foregroundStyle(isExpiringSoon ? .orange : Color.textTertiary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .foregroundStyle(Color.textTertiary)
                        }

                        Divider().background(Color.borderSubtle)

                        // Action buttons — changes based on claimed state
                        if item.status == .claimed {
                            // After claiming: show Directions prominently
                            HStack(spacing: 12) {
                                LiquidGlassButton(
                                    title: "Claimed",
                                    icon: "checkmark.circle.fill",
                                    action: {},
                                    color: .gray
                                )

                                LiquidGlassButton(
                                    title: "Directions",
                                    icon: "arrow.triangle.turn.up.right.fill",
                                    action: { openInMaps(item) },
                                    color: .blue
                                )
                            }
                        } else {
                            HStack(spacing: 12) {
                                LiquidGlassButton(
                                    title: "Claim",
                                    icon: "hand.raised.fill",
                                    action: { claimItem(item) },
                                    color: .bcuMaroon
                                )

                                LiquidGlassButton(
                                    title: "Directions",
                                    icon: "arrow.triangle.turn.up.right.fill",
                                    action: { openInMaps(item) },
                                    color: .blue
                                )
                            }
                        }
                    }
                    .padding(20)
                    .glassContainer(cornerRadius: 20)
                    .accessibilityElement(children: .combine)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 60)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // MARK: Claim Confirmation Bar
            if showClaimConfirmation, let item = pendingClaimItem {
                VStack {
                    Spacer()
                    ConfirmationBarView(
                        message: "Claiming \(item.title)...",
                        icon: "hand.raised.fill",
                        duration: 1.8,
                        onConfirm: {
                            confirmClaim(item)
                            withAnimation(.spring(response: 0.3)) {
                                showClaimConfirmation = false
                                pendingClaimItem = nil
                            }
                        },
                        onCancel: {
                            withAnimation(.spring(response: 0.3)) {
                                showClaimConfirmation = false
                                pendingClaimItem = nil
                            }
                        }
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 130)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(10)
            }

            // MARK: Food Bank Detail Card
            if let bank = selectedBank {
                VStack {
                    Spacer()
                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(bank.name)
                                    .font(.headline)
                                    .glassText()
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(bank.status == "Open Now" ? Color.green : Color.orange)
                                        .frame(width: 8, height: 8)
                                    Text(bank.status)
                                        .font(.subheadline)
                                        .foregroundStyle(Color.textSecondary)
                                }
                            }
                            Spacer()
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    selectedBank = nil
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color.textTertiary)
                            }
                        }
                        Divider().background(Color.borderSubtle)
                        HStack(spacing: 12) {
                            LiquidGlassButton(title: "Call", icon: "phone.fill", action: {
                                if let url = URL(string: "tel://\(bank.phone)") {
                                    UIApplication.shared.open(url)
                                }
                            }, color: .bcuMaroon)
                            LiquidGlassButton(title: "Directions", icon: "arrow.triangle.turn.up.right.fill", action: {
                                let location = CLLocation(latitude: bank.coordinate.latitude, longitude: bank.coordinate.longitude)
                                let mapItem = MKMapItem(location: location, address: nil)
                                mapItem.name = bank.name
                                mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
                            }, color: .blue)
                        }
                    }
                    .padding(20)
                    .glassContainer(cornerRadius: 20)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 60)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // MARK: Event Detail Card
            if let event = selectedEvent {
                VStack {
                    Spacer()
                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(event.title)
                                    .font(.headline)
                                    .glassText()
                                Text(event.clubName)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.textSecondary)
                            }
                            Spacer()
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    selectedEvent = nil
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color.textTertiary)
                            }
                        }

                        if !event.eventDescription.isEmpty {
                            Text(event.eventDescription)
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        HStack(spacing: 16) {
                            HStack(spacing: 5) {
                                Image(systemName: "calendar")
                                    .font(.caption)
                                    .foregroundStyle(Color.sunGold)
                                Text(event.dateString)
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                            HStack(spacing: 5) {
                                Image(systemName: "clock")
                                    .font(.caption)
                                    .foregroundStyle(Color.sunGold)
                                Text(event.time)
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if !event.roles.isEmpty {
                            HStack(spacing: 5) {
                                Image(systemName: "person.2.fill")
                                    .font(.caption)
                                    .foregroundStyle(Color.sunGold)
                                Text("Roles: \(event.roles.joined(separator: ", "))")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Divider().background(Color.borderSubtle)

                        HStack(spacing: 12) {
                            LiquidGlassButton(
                                title: event.isSignedUp ? "Signed Up" : "Volunteer",
                                icon: event.isSignedUp ? "checkmark.circle.fill" : "hand.raised.fill",
                                action: {
                                    if !event.isSignedUp {
                                        event.isSignedUp = true
                                        appState.addXP(15)
                                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                                    }
                                },
                                color: event.isSignedUp ? .gray : .bcuMaroon
                            )

                            if let coord = event.coordinate {
                                LiquidGlassButton(
                                    title: "Directions",
                                    icon: "arrow.triangle.turn.up.right.fill",
                                    action: {
                                        let location = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
                                        let mapItem = MKMapItem(location: location, address: nil)
                                        mapItem.name = event.title
                                        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
                                    },
                                    color: .blue
                                )
                            }
                        }
                    }
                    .padding(20)
                    .glassContainer(cornerRadius: 20)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 60)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    // MARK: - Helpers

    private func categoryColor(for category: String) -> Color {
        switch category {
        case "Produce": return .green
        case "Canned": return .brown
        case "Meal": return .orange
        case "Dairy": return .blue
        case "Bakery": return .pink
        case "Frozen": return .cyan
        default: return .gray
        }
    }

    private func claimItem(_ item: FoodItem) {
        pendingClaimItem = item
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            showClaimConfirmation = true
        }
    }

    private func confirmClaim(_ item: FoodItem) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            item.status = .claimed
            item.claimedByName = appState.userName
            item.claimedDate = Date()
            selectedItem = item
        }
        appState.addXP(10)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        UIAccessibility.post(notification: .announcement, argument: "\(item.title) claimed successfully")
    }

    private func openInMaps(_ item: FoodItem) {
        guard let coordinate = item.coordinate else { return }
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let mapItem = MKMapItem(location: location, address: nil)
        mapItem.name = item.title
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
        ])
    }
}

// MARK: - Helper View for Stats
struct StatBox: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(Color.textSecondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(Color.sunGold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.surfacePrimary.opacity(0.3))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Food Annotation Pin (photo or icon)
private struct FoodAnnotationPin: View {
    let item: FoodItem

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if item.imageData != nil {
                    CachedItemImage(item: item)
                        .frame(width: 40, height: 40)
                        .clipShape(Circle())
                } else {
                    ZStack {
                        Circle()
                            .fill(categoryColor(for: item.category))
                            .frame(width: 40, height: 40)
                        Image(systemName: item.categoryIcon)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .overlay(
                Circle()
                    .stroke(Color.white, lineWidth: 2.5)
                    .frame(width: 40, height: 40)
            )
            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)

            // Pin tail
            Triangle()
                .fill(Color.white)
                .frame(width: 12, height: 6)
                .offset(y: -1)
        }
    }

    private func categoryColor(for category: String) -> Color {
        switch category {
        case "Produce": return .green
        case "Canned": return .brown
        case "Meal": return .orange
        case "Dairy": return .blue
        case "Bakery": return .pink
        case "Frozen": return .cyan
        default: return .gray
        }
    }
}

// Small triangle shape for pin tail
private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    AuraMapView()
        .environmentObject(AppState())
}
