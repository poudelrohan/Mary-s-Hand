import SwiftUI
import SwiftData

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @Query(sort: \FoodItem.postedDate, order: .reverse) private var items: [FoodItem]
    @Query(sort: \VolunteerEvent.eventDate) private var events: [VolunteerEvent]
    @Environment(\.modelContext) private var modelContext
    @State private var showProfile = false
    @State private var showSettings = false
    @State private var showLevelMap = false
    @State private var selectedDetail: FoodItem?
    @State private var selectedEvent: VolunteerEvent?

    // MARK: - Computed properties

    private var itemsDonated: Int {
        items.filter { $0.postedByName == appState.userName }.count
    }

    private var itemsClaimed: Int {
        items.filter { $0.claimedByName == appState.userName }.count
    }

    private var eventsSignedUp: Int {
        events.filter { $0.isSignedUp }.count
    }

    private var expiringSoonItems: [FoodItem] {
        let now = Date()
        guard let cutoff = Calendar.current.date(byAdding: .hour, value: 48, to: now) else { return [] }
        return items.filter { item in
            guard let exp = item.expirationDate else { return false }
            return item.status == .available
                && exp > now
                && exp <= cutoff
        }
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {

                // MARK: - Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Hi, \(appState.userName)!")
                            .font(.largeTitle.bold())
                            .glassText()
                        HStack(spacing: 8) {
                            Text("Eat well on any budget")
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)

                            HStack(spacing: 4) {
                                Image(systemName: appState.currentLevel.icon)
                                    .font(.caption2)
                                Text(appState.currentLevel.name)
                                    .font(.caption2.bold())
                            }
                            .foregroundStyle(appState.currentLevel.color)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(appState.currentLevel.color.opacity(0.15))
                            .clipShape(Capsule())
                        }
                    }
                    Spacer()

                    // Settings gear
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(Color.textSecondary)
                            .padding(10)
                            .background(Circle().fill(Color.surfaceSecondary))
                    }
                    .accessibilityLabel("Settings")

                    // Profile circle
                    Button {
                        showProfile = true
                    } label: {
                        UserAvatarView(initials: appState.userInitials, size: 40)
                    }
                    .accessibilityLabel("Your profile, \(appState.userName)")
                }
                .padding(.top, 16)
                .padding(.horizontal)

                // MARK: - Your Activity Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "chart.bar.fill")
                            .foregroundStyle(Color.sunGold)
                        Text("Your Activity")
                            .font(.headline)
                            .glassText()
                    }
                    .padding(.horizontal)

                    HStack(spacing: 12) {
                        ActivityStatBox(
                            value: itemsDonated,
                            label: "Donated",
                            icon: "arrow.up.heart.fill",
                            color: Color.green
                        )
                        ActivityStatBox(
                            value: itemsClaimed,
                            label: "Claimed",
                            icon: "hand.raised.fill",
                            color: Color.sunGold
                        )
                        ActivityStatBox(
                            value: eventsSignedUp,
                            label: "Events",
                            icon: "calendar.badge.checkmark",
                            color: Color.blue
                        )
                    }
                    .padding(.horizontal)
                }

                // MARK: - XP Progress (tappable)
                Button { showLevelMap = true } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: appState.currentLevel.icon)
                                    .foregroundStyle(appState.currentLevel.color)
                                Text(appState.currentLevel.name)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Color.textPrimary)
                            }
                            Spacer()
                            HStack(spacing: 4) {
                                Text("\(appState.userXP) XP")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color.sunGold)
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(Color.textTertiary)
                            }
                        }

                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.surfaceSecondary)
                                    .frame(height: 8)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.bcuMaroon, Color.sunGold],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * appState.levelProgress, height: 8)
                            }
                        }
                        .frame(height: 8)

                        if let nextLevel = appState.nextLevel {
                            Text("\(nextLevel.minXP - appState.userXP) XP to \(nextLevel.name)")
                                .font(.caption2)
                                .foregroundStyle(Color.textTertiary)
                        } else {
                            Text("Max level reached!")
                                .font(.caption2)
                                .foregroundStyle(Color.sunGold)
                        }
                    }
                    .padding(14)
                    .glassContainer(cornerRadius: 14)
                }
                .buttonStyle(.plain)
                .padding(.horizontal)

                // MARK: - Nearby Food Banks
                VStack(alignment: .leading, spacing: 12) {
                    sectionHeader(title: "Nearby Food Banks") {
                        appState.selectedTab = 2
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(appState.foodBanks) { bank in
                                Button { appState.selectedTab = 2 } label: {
                                    FoodBankCard(bank: bank)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                // MARK: - Expiring Soon
                if !expiringSoonItems.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                Text("Expiring Soon")
                                    .font(.headline)
                                    .glassText()
                            }
                            Spacer()
                        }
                        .padding(.horizontal)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(expiringSoonItems) { item in
                                    Button { selectedDetail = item } label: {
                                        ExpiringItemCard(item: item)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // MARK: - Community Board
                VStack(alignment: .leading, spacing: 12) {
                    sectionHeader(title: "Community Board") {
                        appState.selectedTab = 1
                    }

                    VStack(spacing: 10) {
                        ForEach(Array(items.prefix(3))) { item in
                            Button { selectedDetail = item } label: {
                                CommunityItemRow(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                // MARK: - Upcoming Event
                if let nextEvent = events.first(where: { !$0.isSignedUp }) {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeader(title: "Upcoming Event") {
                            appState.selectedTab = 1
                        }

                        UpcomingEventCard(event: nextEvent) {
                            let wasSignedUp = nextEvent.isSignedUp
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                nextEvent.isSignedUp.toggle()
                            }
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            UIAccessibility.post(notification: .announcement, argument: wasSignedUp ? "Cancelled signup" : "Signed up for \(nextEvent.title)")
                        }
                        .onTapGesture { selectedEvent = nextEvent }
                        .padding(.horizontal)
                    }
                }

                // MARK: - Ask Mary AI
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Ask Mary AI")
                            .font(.headline)
                            .glassText()
                        Spacer()
                    }
                    .padding(.horizontal)

                    AskMaryCard {
                        appState.selectedTab = 3
                    }
                    .padding(.horizontal)
                }

                // MARK: - Quick Tips
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundStyle(Color.sunGold)
                        Text("Quick Tips")
                            .font(.headline)
                            .glassText()
                    }
                    .padding(.horizontal)

                    VStack(spacing: 10) {
                        TipRow(
                            icon: "snowflake",
                            color: .cyan,
                            tip: "Freeze bread before it expires — it keeps for up to 3 months"
                        )
                        TipRow(
                            icon: "carrot.fill",
                            color: .orange,
                            tip: "Store carrots in water in the fridge to keep them crispy for weeks"
                        )
                        TipRow(
                            icon: "dollarsign.circle.fill",
                            color: .green,
                            tip: "Rice & beans together make a complete protein — cheap and nutritious"
                        )
                    }
                    .padding(.horizontal)
                }

                // MARK: - Quick Post Button
                Button {
                    appState.selectedTab = 1
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                        Text("Share Food")
                            .font(.headline)
                    }
                    .foregroundStyle(Color.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [Color.bcuMaroon, Color.bcuMaroon.opacity(0.7)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.sunGold.opacity(0.4), lineWidth: 1)
                    )
                    .shadow(color: Color.bcuMaroon.opacity(0.4), radius: 8, y: 4)
                }
                .accessibilityLabel("Share food with the community")
                .padding(.horizontal)
            }
            .padding(.bottom, 60)
        }
        .sheet(isPresented: $showProfile) {
            ProfileView()
                .environmentObject(appState)
                .presentationBackground(.ultraThinMaterial)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(appState)
        }
        .sheet(item: $selectedDetail) { item in
            ItemDetailView(item: item)
                .environmentObject(appState)
                .presentationDetents([.large])
                .presentationBackground(.clear)
        }
        .sheet(item: $selectedEvent) { event in
            EventDetailSheet(event: event)
                .environmentObject(appState)
                .presentationDetents([.large])
                .presentationBackground(.clear)
        }
        .sheet(isPresented: $showLevelMap) {
            LevelMapSheet()
                .environmentObject(appState)
                .presentationDetents([.medium])
                .presentationBackground(.ultraThinMaterial)
        }
    }

    // MARK: - Section Header Builder
    @ViewBuilder
    private func sectionHeader(title: String, seeAllAction: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.headline)
                .glassText()
            Spacer()
            Button(action: seeAllAction) {
                Text("See All \(Image(systemName: "arrow.right"))")
                    .font(.subheadline)
                    .foregroundStyle(Color.sunGold)
            }
            .accessibilityLabel("See all \(title)")
        }
        .padding(.horizontal)
    }
}

// MARK: - Activity Stat Box
private struct ActivityStatBox: View {
    let value: Int
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(color)

            Text("\(value)")
                .font(.title2.bold())
                .foregroundStyle(Color.textPrimary)

            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .glassContainer(cornerRadius: 14)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(value) \(label)")
    }
}

// MARK: - Expiring Item Card
private struct ExpiringItemCard: View {
    let item: FoodItem

    private var timeRemaining: String {
        guard let exp = item.expirationDate else { return "" }
        let interval = exp.timeIntervalSince(Date())
        let hours = Int(interval / 3600)
        if hours < 1 { return "<1h left" }
        if hours < 24 { return "\(hours)h left" }
        let days = hours / 24
        return "\(days)d left"
    }

    private var urgencyColor: Color {
        guard let exp = item.expirationDate else { return .orange }
        let hours = exp.timeIntervalSince(Date()) / 3600
        return hours < 12 ? .red : .orange
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(urgencyColor)
                    .frame(width: 8, height: 8)
                Text(timeRemaining)
                    .font(.caption2.bold())
                    .foregroundStyle(urgencyColor)
            }

            Text(item.title)
                .font(.subheadline.bold())
                .foregroundStyle(Color.textPrimary)
                .lineLimit(2)

            Spacer(minLength: 0)

            Image(systemName: item.categoryIcon)
                .font(.caption)
                .foregroundStyle(urgencyColor.opacity(0.7))
        }
        .padding(12)
        .frame(width: 140, height: 110)
        .glassContainer(cornerRadius: 14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(urgencyColor.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Food Bank Card
private struct FoodBankCard: View {
    let bank: FoodBank

    var isOpen: Bool { bank.status == "Open Now" }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(isOpen ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text(bank.status)
                    .font(.caption2)
                    .foregroundStyle(isOpen ? Color.green : Color.orange)
            }

            Text(bank.name)
                .font(.subheadline.bold())
                .foregroundStyle(Color.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)

            Image(systemName: "mappin.circle.fill")
                .font(.title3)
                .foregroundStyle(Color.sunGold.opacity(0.7))
        }
        .padding(14)
        .frame(width: 160, height: 130)
        .glassContainer(cornerRadius: 16)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(bank.name), \(bank.status)")
    }
}

// MARK: - Community Item Row
private struct CommunityItemRow: View {
    let item: FoodItem

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.sunGold.opacity(0.25))
                    .frame(width: 40, height: 40)
                Image(systemName: item.categoryIcon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.sunGold)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
                Text(item.postedByName)
                    .font(.caption)
                    .foregroundStyle(Color.textTertiary)
            }

            Spacer()

            Text(item.category)
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(Color.surfaceSecondary)
                )
        }
        .padding(12)
        .glassContainer(cornerRadius: 14)
    }
}

// MARK: - Upcoming Event Card
private struct UpcomingEventCard: View {
    let event: VolunteerEvent
    let onVolunteer: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(event.title)
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    Text(event.clubName)
                        .font(.caption)
                        .foregroundStyle(Color.sunGold)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(event.dateString)
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.textPrimary)
                    Text(event.time)
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
            }

            if !event.eventDescription.isEmpty {
                Text(event.eventDescription)
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
            }

            HStack {
                HStack(spacing: 6) {
                    ForEach(event.roles.prefix(3), id: \.self) { role in
                        Text(role)
                            .font(.caption2)
                            .foregroundStyle(Color.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.surfaceSecondary))
                    }
                }

                Spacer()

                Button(action: onVolunteer) {
                    HStack(spacing: 4) {
                        Image(systemName: event.isSignedUp ? "checkmark.circle.fill" : "hand.raised.fill")
                            .font(.caption)
                        Text(event.isSignedUp ? "Joined" : "Volunteer")
                            .font(.caption.bold())
                    }
                    .foregroundStyle(event.isSignedUp ? Color.green : Color.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(event.isSignedUp ? Color.green.opacity(0.2) : Color.bcuMaroon.opacity(0.6))
                    )
                    .overlay(
                        Capsule()
                            .stroke(event.isSignedUp ? Color.green.opacity(0.4) : Color.borderSubtle, lineWidth: 1)
                    )
                }
            }
        }
        .padding(16)
        .glassContainer(cornerRadius: 18)
    }
}

// MARK: - Ask Mary AI Card
private struct AskMaryCard: View {
    let onTapChip: () -> Void

    private let chips: [(String, String)] = [
        ("Ration Plan", "list.clipboard.fill"),
        ("Storage Tips", "archivebox.fill"),
        ("Cheap Meals", "fork.knife.circle.fill")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundStyle(Color.sunGold)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Need food advice?")
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                    Text("Ask Mary anything about food and budgeting")
                        .font(.caption)
                        .foregroundStyle(Color.textTertiary)
                }
            }

            HStack(spacing: 10) {
                ForEach(chips, id: \.0) { chip in
                    Button(action: onTapChip) {
                        HStack(spacing: 5) {
                            Image(systemName: chip.1)
                                .font(.system(size: 12, weight: .medium))
                            Text(chip.0)
                                .font(.caption.weight(.medium))
                        }
                        .foregroundStyle(Color.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(Color.surfaceSecondary)
                        )
                        .overlay(
                            Capsule()
                                .stroke(Color.borderSubtle, lineWidth: 1)
                        )
                    }
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.bcuMaroon.opacity(0.7), Color.surfacePrimary.opacity(0.5)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .glassContainer(cornerRadius: 20)
    }
}

// MARK: - Tip Row
private struct TipRow: View {
    let icon: String
    let color: Color
    let tip: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(tip)
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(2)
        }
        .padding(12)
        .glassContainer(cornerRadius: 14)
    }
}

// MARK: - Level Map Sheet
private struct LevelMapSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Text("Level Journey")
                    .font(.title3.bold())
                    .glassText()
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.textTertiary)
                }
            }
            .padding(.horizontal)
            .padding(.top, 16)

            // Levels list
            VStack(spacing: 0) {
                ForEach(Array(AppState.levels.enumerated()), id: \.offset) { index, level in
                    let isCurrentLevel = level.name == appState.currentLevel.name
                    let isUnlocked = appState.userXP >= level.minXP
                    let isLast = index == AppState.levels.count - 1

                    HStack(spacing: 14) {
                        // Level icon + connector line
                        VStack(spacing: 0) {
                            ZStack {
                                Circle()
                                    .fill(isUnlocked ? level.color : Color.surfaceSecondary)
                                    .frame(width: 40, height: 40)
                                if isCurrentLevel {
                                    Circle()
                                        .stroke(level.color, lineWidth: 3)
                                        .frame(width: 48, height: 48)
                                }
                                Image(systemName: level.icon)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(isUnlocked ? .white : Color.textTertiary)
                            }

                            if !isLast {
                                Rectangle()
                                    .fill(isUnlocked ? level.color.opacity(0.4) : Color.surfaceSecondary)
                                    .frame(width: 3, height: 30)
                            }
                        }

                        // Level info
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(level.name)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(isUnlocked ? Color.textPrimary : Color.textTertiary)

                                if isCurrentLevel {
                                    Text("YOU")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(level.color)
                                        .clipShape(Capsule())
                                }
                            }

                            Text("\(level.minXP) XP required")
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)

                            if isCurrentLevel, let next = appState.nextLevel {
                                Text("\(next.minXP - appState.userXP) XP to next level")
                                    .font(.caption2)
                                    .foregroundStyle(Color.sunGold)
                            }
                        }

                        Spacer()

                        if isUnlocked {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(level.color)
                        } else {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                    .padding(.horizontal)
                }
            }

            Spacer()
        }
    }
}

#Preview {
    ZStack {
        Color.surfacePrimary.ignoresSafeArea()
        HomeView()
            .environmentObject(AppState())
            .modelContainer(for: [FoodItem.self, VolunteerEvent.self], inMemory: true)
    }
}
