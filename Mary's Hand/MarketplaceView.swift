import SwiftUI
import SwiftData
import PhotosUI
import MapKit

enum SortOption: String, CaseIterable {
    case newest = "Newest"
    case expiringSoon = "Expiring Soon"
}

struct MarketplaceFeedView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodItem.postedDate, order: .reverse) private var items: [FoodItem]

    @Namespace private var animationNamespace
    @State private var isGiving = false // Morph state

    // Search & Filter state
    @State private var searchText = ""
    @State private var selectedFilter: String? = nil
    @State private var sortOption: SortOption = .newest

    // Form state
    @State private var donationTitle = ""
    @State private var donationDescription = ""
    @State private var selectedCategory = "Produce"
    @State private var selectedImage: UIImage?
    @State private var showCamera = false
    @State private var showPhotoLibrary = false
    @State private var photoItem: PhotosPickerItem?
    @State private var dropPinCoordinate: CLLocationCoordinate2D?
    @State private var expirationDate: Date = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
    @State private var hasExpiration = false
    @State private var itemToClaim: FoodItem?
    @State private var selectedDetail: FoodItem?
    @State private var appearedItems: Set<UUID> = []
    @State private var isFirstLoad = true

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    private let categories = ["Produce", "Canned", "Meal", "Dairy", "Bakery", "Frozen", "Other"]
    private let filterChips = ["All", "Produce", "Canned", "Meal", "Dairy", "Bakery", "Frozen", "Other"]

    // MARK: - Filtered Items
    private var filteredItems: [FoodItem] {
        var result = items

        // Exclude expired items
        result = result.filter { $0.status != .expired && !$0.isExpired }

        // Filter by search text
        if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.title.lowercased().contains(query) ||
                $0.category.lowercased().contains(query)
            }
        }

        // Filter by selected category
        if let filter = selectedFilter {
            result = result.filter { $0.category == filter }
        }

        // Sort
        switch sortOption {
        case .newest:
            result.sort { $0.postedDate > $1.postedDate }
        case .expiringSoon:
            result.sort { item1, item2 in
                let exp1 = item1.expirationDate ?? .distantFuture
                let exp2 = item2.expirationDate ?? .distantFuture
                return exp1 < exp2
            }
        }

        return result
    }

    var body: some View {
        ZStack {
            // Transparent background so parent aurora shows through
            Color.clear.ignoresSafeArea()

            if !isGiving {
                // MARK: - Feed View
                VStack(alignment: .leading, spacing: 0) {
                    // Search bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Color.textTertiary)
                        TextField("Search items...", text: $searchText)
                            .foregroundStyle(Color.textPrimary)
                            .accessibilityLabel("Search food items")
                    }
                    .padding(12)
                    .glassContainer(cornerRadius: 12)
                    .padding(.horizontal)
                    .padding(.top, 8)

                    // Category filter chips + sort
                    VStack(spacing: 8) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(filterChips, id: \.self) { chip in
                                    let isSelected = (chip == "All" && selectedFilter == nil) ||
                                                     (chip != "All" && selectedFilter == chip)
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            if chip == "All" || selectedFilter == chip {
                                                selectedFilter = nil
                                            } else {
                                                selectedFilter = chip
                                            }
                                        }
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: chipIcon(for: chip))
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(isSelected ? .white : chipColor(for: chip))
                                            Text(chip)
                                                .font(.caption.weight(.semibold))
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(
                                            isSelected
                                                ? chipColor(for: chip)
                                                : chipColor(for: chip).opacity(0.12)
                                        )
                                        .clipShape(Capsule())
                                        .overlay(
                                            Capsule()
                                                .stroke(
                                                    isSelected ? chipColor(for: chip) : chipColor(for: chip).opacity(0.3),
                                                    lineWidth: 1
                                                )
                                        )
                                        .foregroundStyle(isSelected ? .white : Color.textPrimary)
                                        .scaleEffect(isSelected ? 1.05 : 1.0)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(chip) filter")
                                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                                }
                            }
                            .padding(.horizontal)
                        }

                        // Sort row
                        HStack {
                            Text("\(filteredItems.count) items")
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)

                            Spacer()

                            Menu {
                                ForEach(SortOption.allCases, id: \.self) { option in
                                    Button {
                                        sortOption = option
                                    } label: {
                                        if sortOption == option {
                                            Label(option.rawValue, systemImage: "checkmark")
                                        } else {
                                            Text(option.rawValue)
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.up.arrow.down")
                                        .font(.caption2)
                                    Text(sortOption.rawValue)
                                        .font(.caption)
                                }
                                .foregroundStyle(Color.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .glassContainer(cornerRadius: 8)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.top, 10)
                    .padding(.bottom, 5)

                    // Feed content
                    if isFirstLoad && filteredItems.isEmpty {
                        // Shimmer skeleton while data loads
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 20) {
                                ForEach(0..<4, id: \.self) { _ in
                                    VStack(alignment: .leading, spacing: 8) {
                                        RoundedRectangle(cornerRadius: 15)
                                            .fill(Color.surfaceSecondary)
                                            .frame(height: 120)
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.surfaceSecondary)
                                            .frame(height: 14)
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.surfaceSecondary)
                                            .frame(width: 80, height: 10)
                                    }
                                    .padding(10)
                                    .glassContainer(cornerRadius: 20)
                                    .shimmer()
                                }
                            }
                            .padding()
                        }
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                isFirstLoad = false
                            }
                        }
                    } else if filteredItems.isEmpty {
                        // Empty state
                        Spacer()
                        VStack(spacing: 16) {
                            let isSearching = !searchText.trimmingCharacters(in: .whitespaces).isEmpty || selectedFilter != nil

                            Image(systemName: isSearching ? "magnifyingglass" : "leaf.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(isSearching ? Color.textTertiary : Color.sunGold.opacity(0.7))

                            Text(isSearching ? "No items found" : "No food shared yet")
                                .font(.headline)
                                .foregroundStyle(Color.textPrimary)

                            Text(isSearching ? "Try a different search" : "Be the first to share food with your community!")
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)

                            if !isSearching {
                                Button {
                                    withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                                        isGiving = true
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "plus.circle.fill")
                                        Text("Share Food")
                                            .fontWeight(.semibold)
                                    }
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                                    .background(Color.bcuMaroon.opacity(0.8))
                                    .foregroundStyle(Color.textPrimary)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(Color.borderSubtle, lineWidth: 1))
                                }
                                .padding(.top, 4)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 20) {
                                ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
                                    let hasAppeared = appearedItems.contains(item.id)
                                    Button {
                                        selectedDetail = item
                                    } label: {
                                        ItemCard(item: item) {
                                            claimItem(item)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(item.title), \(item.category) category, posted by \(item.postedByName)")
                                    .accessibilityHint("Double tap to view details")
                                    .opacity(hasAppeared ? 1 : 0)
                                    .offset(y: hasAppeared ? 0 : 20)
                                    .onAppear {
                                        guard !appearedItems.contains(item.id) else { return }
                                        let delay = AccessibilityHelper.prefersReducedMotion ? 0 : min(Double(index) * 0.05, 0.3)
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(delay)) {
                                            appearedItems.insert(item.id)
                                        }
                                    }
                                }
                            }
                            .padding()
                            .padding(.bottom, 90)
                        }
                    }
                }
                .transition(.opacity)

                // Floating Action Button (compact FAB)
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                                isGiving = true
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(Color.textPrimary)
                                .frame(width: 56, height: 56)
                                .background(Color.bcuMaroon.opacity(0.9))
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.borderSubtle, lineWidth: 1))
                                .shadow(color: .bcuMaroon.opacity(0.5), radius: 15)
                        }
                        .matchedGeometryEffect(id: "DonateContainer", in: animationNamespace)
                        .accessibilityLabel("Donate food")
                        .accessibilityHint("Opens the donation form")
                        .padding(.trailing, 20)
                        .padding(.bottom, 70)
                    }
                }
            } else {
                // MARK: - Donation Form (Morphed)
                VStack {
                    HStack {
                        Button {
                            withAnimation(.spring()) {
                                resetForm()
                                isGiving = false
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.title2)
                                .foregroundStyle(Color.textPrimary)
                                .padding()
                                .glassContainer(cornerRadius: 12)
                        }
                        Spacer()
                        Text("New Donation")
                            .font(.headline)
                            .glassText()
                        Spacer()
                        // Invisible spacer for balance
                        Image(systemName: "chevron.left").hidden().padding()
                    }
                    .padding(.top, 10)
                    .padding(.horizontal)

                    ScrollView {
                        VStack(spacing: 25) {
                            // Photo section
                            ZStack {
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(.ultraThinMaterial)
                                    .frame(height: 200)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color.borderSubtle, lineWidth: 1)
                                    )

                                if let image = selectedImage {
                                    // Show selected image
                                    Image(uiImage: image)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(height: 200)
                                        .clipShape(RoundedRectangle(cornerRadius: 20))
                                        .overlay(alignment: .topTrailing) {
                                            Button {
                                                selectedImage = nil
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.title2)
                                                    .foregroundStyle(Color.textPrimary)
                                                    .shadow(radius: 3)
                                                    .padding(8)
                                            }
                                        }
                                } else {
                                    // Camera/library buttons
                                    HStack(spacing: 20) {
                                        Button {
                                            showCamera = true
                                        } label: {
                                            VStack(spacing: 8) {
                                                Image(systemName: "camera.fill")
                                                    .font(.system(size: 28))
                                                Text("Camera")
                                                    .font(.caption.bold())
                                            }
                                            .foregroundStyle(Color.textSecondary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 20)
                                            .glassContainer(cornerRadius: 15)
                                        }

                                        PhotosPicker(selection: $photoItem, matching: .images) {
                                            VStack(spacing: 8) {
                                                Image(systemName: "photo.stack")
                                                    .font(.system(size: 28))
                                                Text("Library")
                                                    .font(.caption.bold())
                                            }
                                            .foregroundStyle(Color.textSecondary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 20)
                                            .glassContainer(cornerRadius: 15)
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                            .sheet(isPresented: $showCamera) {
                                CameraPickerView(image: $selectedImage)
                                    .ignoresSafeArea()
                            }
                            .onChange(of: photoItem) {
                                Task {
                                    if let data = try? await photoItem?.loadTransferable(type: Data.self),
                                       let uiImage = UIImage(data: data) {
                                        selectedImage = uiImage
                                    }
                                }
                            }

                            // Form Fields
                            VStack(alignment: .leading, spacing: 15) {
                                Text("Details")
                                    .font(.title3.bold())
                                    .glassText()

                                TextField("Title (e.g. 5 Apples)", text: $donationTitle)
                                    .foregroundStyle(Color.textPrimary)
                                    .padding()
                                    .glassContainer(cornerRadius: 15)

                                TextField("Description (optional)", text: $donationDescription)
                                    .foregroundStyle(Color.textPrimary)
                                    .padding()
                                    .glassContainer(cornerRadius: 15)

                                // Category chips - wrapping layout
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(categories, id: \.self) { cat in
                                            Text(cat)
                                                .font(.caption.weight(.medium))
                                                .padding(.horizontal, 15)
                                                .padding(.vertical, 8)
                                                .background(
                                                    selectedCategory == cat
                                                        ? AnyShapeStyle(Color.bcuMaroon.opacity(0.7))
                                                        : AnyShapeStyle(.ultraThinMaterial)
                                                )
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .stroke(
                                                            Color.borderSubtle,
                                                            lineWidth: 1
                                                        )
                                                )
                                                .shadow(
                                                    color: selectedCategory == cat
                                                        ? Color.bcuMaroon.opacity(0.3)
                                                        : Color.clear,
                                                    radius: 6
                                                )
                                                .foregroundStyle(selectedCategory == cat ? Color.textPrimary : Color.textSecondary)
                                                .onTapGesture {
                                                    withAnimation(.easeInOut(duration: 0.2)) {
                                                        selectedCategory = cat
                                                    }
                                                }
                                        }
                                    }
                                }

                                // Expiration date toggle + picker
                                Toggle(isOn: $hasExpiration) {
                                    Label("Set Expiration", systemImage: "clock.badge.exclamationmark")
                                        .font(.subheadline)
                                        .glassText()
                                }
                                .tint(Color.bcuMaroon)
                                .padding(.horizontal, 4)

                                if hasExpiration {
                                    DatePicker(
                                        "Expires",
                                        selection: $expirationDate,
                                        in: Date()...,
                                        displayedComponents: [.date, .hourAndMinute]
                                    )
                                    .datePickerStyle(.compact)
                                    .tint(Color.bcuMaroon)
                                    .foregroundStyle(Color.textSecondary)
                                    .padding()
                                    .glassContainer(cornerRadius: 15)
                                }
                            }

                            // Location - interactive mini map
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Pickup Location")
                                    .font(.title3.bold())
                                    .glassText()

                                Text("Drag the map to set the pickup spot")
                                    .font(.caption)
                                    .foregroundStyle(Color.textTertiary)

                                LocationPickerMapView(coordinate: $dropPinCoordinate)
                            }

                            Spacer(minLength: 50)

                            LiquidGlassButton(
                                title: "Post to Marketplace",
                                icon: "arrow.up.circle.fill",
                                action: postDonation
                            )
                            .opacity(donationTitle.trimmingCharacters(in: .whitespaces).isEmpty ? 0.4 : 1.0)
                            .disabled(donationTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .padding()
                    }
                }
                .background(Color.bcuMaroon.opacity(0.2).ignoresSafeArea())
                .matchedGeometryEffect(id: "DonateContainer", in: animationNamespace)
            }
        }
        .sheet(item: $itemToClaim) { item in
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
        .sheet(item: $selectedDetail) { item in
            ItemDetailView(item: item)
                .environmentObject(appState)
                .presentationDetents([.large])
                .presentationBackground(.clear)
        }
    }

    // MARK: - Helpers

    private func postDonation() {
        let trimmed = donationTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        let newItem = FoodItem(
            title: trimmed,
            category: selectedCategory,
            itemDescription: donationDescription.trimmingCharacters(in: .whitespaces),
            imageData: selectedImage?.jpegData(compressionQuality: 0.7),
            latitude: dropPinCoordinate?.latitude,
            longitude: dropPinCoordinate?.longitude,
            postedDate: Date(),
            expirationDate: hasExpiration ? expirationDate : nil,
            status: .available,
            postedByName: appState.userName
        )

        withAnimation(.spring()) {
            modelContext.insert(newItem)
            resetForm()
            isGiving = false
        }
        appState.addXP(15)
        UIAccessibility.post(notification: .announcement, argument: "Item posted to food board")
    }

    private func resetForm() {
        donationTitle = ""
        donationDescription = ""
        selectedCategory = "Produce"
        selectedImage = nil
        dropPinCoordinate = nil
        photoItem = nil
        hasExpiration = false
        expirationDate = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
    }

    private func claimItem(_ item: FoodItem) {
        itemToClaim = item
    }

    private func chipIcon(for chip: String) -> String {
        switch chip {
        case "All": return "square.grid.2x2"
        case "Produce": return "leaf.fill"
        case "Canned": return "cylinder.fill"
        case "Meal": return "fork.knife"
        case "Dairy": return "cup.and.saucer.fill"
        case "Bakery": return "birthday.cake.fill"
        case "Frozen": return "snowflake"
        default: return "bag.fill"
        }
    }

    private func chipColor(for chip: String) -> Color {
        switch chip {
        case "All": return Color.bcuMaroon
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

// MARK: - Category Color Helper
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

// MARK: - Item Card
struct ItemCard: View {
    let item: FoodItem
    var onClaim: () -> Void

    private var isClaimed: Bool { item.status == .claimed }
    private var isExpired: Bool { item.isExpired }
    private var placeholderColor: Color { categoryColor(for: item.category) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Image area
            ZStack {
                if item.imageData != nil {
                    CachedItemImage(item: item)
                        .frame(height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .opacity(isClaimed || isExpired ? 0.4 : 1.0)
                } else {
                    // Colored placeholder based on category
                    RoundedRectangle(cornerRadius: 15)
                        .fill(placeholderColor.opacity(isClaimed || isExpired ? 0.3 : 0.7))
                        .frame(height: 120)

                    // Category icon
                    Image(systemName: item.categoryIcon)
                        .font(.system(size: 30))
                        .foregroundStyle(Color.textTertiary)
                }

                // Claimed badge overlay (subtle capsule, top-left)
                if isClaimed {
                    VStack {
                        HStack {
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption)
                                Text("Claimed")
                                    .font(.caption2.bold())
                            }
                            .foregroundStyle(Color.sunGold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.surfacePrimary.opacity(0.6))
                            .clipShape(Capsule())
                            .padding(8)
                            Spacer()
                        }
                        Spacer()
                    }
                    .frame(height: 120)
                }

                // Expired badge overlay (subtle capsule, top-left)
                if isExpired && !isClaimed {
                    VStack {
                        HStack {
                            HStack(spacing: 4) {
                                Image(systemName: "clock.badge.exclamationmark")
                                    .font(.caption)
                                Text("Expired")
                                    .font(.caption2.bold())
                            }
                            .foregroundStyle(.red.opacity(0.9))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.surfacePrimary.opacity(0.6))
                            .clipShape(Capsule())
                            .padding(8)
                            Spacer()
                        }
                        Spacer()
                    }
                    .frame(height: 120)
                }

                // Time badge (top-right) — always shown
                VStack {
                    HStack {
                        Spacer()
                        Text(timeSincePosted(item.postedDate))
                            .font(.caption2.bold())
                            .padding(5)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                            .padding(8)
                    }
                    Spacer()
                }
                .frame(height: 120)
            }

            Text(item.title)
                .font(.headline)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)

            HStack {
                Image(systemName: item.categoryIcon)
                    .font(.caption2)
                    .foregroundStyle(Color.textTertiary)
                Text(item.category)
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
            }

            // Always reserve space for description (2 lines) to keep uniform height
            Text(item.itemDescription.isEmpty ? " " : item.itemDescription)
                .font(.caption2)
                .foregroundStyle(item.itemDescription.isEmpty ? Color.textTertiary.opacity(0.0) : Color.textTertiary)
                .lineLimit(2)
        }
        .padding(10)
        .frame(minHeight: 200)
        .glassContainer(cornerRadius: 20)
    }

    /// Returns a human-readable time string like "Just now", "5m ago", "2h ago"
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
}

#Preview {
    MarketplaceFeedView()
        .environmentObject(AppState())
        .modelContainer(for: FoodItem.self, inMemory: true)
}
