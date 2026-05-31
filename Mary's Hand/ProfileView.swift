import SwiftUI
import SwiftData

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @Query(sort: \FoodItem.postedDate, order: .reverse) private var allItems: [FoodItem]
    @Query(sort: \VolunteerEvent.eventDate) private var allEvents: [VolunteerEvent]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage("joinDate") private var joinDateTimestamp: Double = 0
    @State private var appeared = false

    // MARK: - Computed Stats

    private var donatedItems: [FoodItem] {
        allItems.filter { $0.postedByName == appState.userName }
    }

    private var claimedItems: [FoodItem] {
        allItems.filter { $0.claimedByName == appState.userName }
    }

    private var signedUpEvents: [VolunteerEvent] {
        allEvents.filter { $0.isSignedUp }
    }

    private var recentActivity: [(id: String, icon: String, title: String, date: Date, status: String, statusColor: Color)] {
        var activities: [(id: String, icon: String, title: String, date: Date, status: String, statusColor: Color)] = []

        for item in donatedItems {
            let status: String
            let color: Color
            switch item.status {
            case .available:
                status = "Available"
                color = .green
            case .claimed:
                status = "Claimed"
                color = Color.sunGold
            case .expired:
                status = "Expired"
                color = .red
            }
            activities.append((
                id: item.id.uuidString + "-donated",
                icon: "arrow.up.circle.fill",
                title: item.title,
                date: item.postedDate,
                status: status,
                statusColor: color
            ))
        }

        for item in claimedItems {
            activities.append((
                id: item.id.uuidString + "-claimed",
                icon: "arrow.down.circle.fill",
                title: item.title,
                date: item.claimedDate ?? item.postedDate,
                status: "Picked Up",
                statusColor: .blue
            ))
        }

        return activities.sorted { $0.date > $1.date }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            Color.clear.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 24) {

                    // MARK: Close Button
                    HStack {
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Color.textSecondary)
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(.ultraThinMaterial))
                                .overlay(Circle().stroke(Color.borderSubtle, lineWidth: 1))
                        }
                    }
                    .padding(.top, 12)
                    .padding(.horizontal)

                    // MARK: Profile Circle & Name
                    VStack(spacing: 12) {
                        UserAvatarView(initials: appState.userInitials, size: 80)
                            .shadow(color: Color.bcuMaroon.opacity(0.4), radius: 10, x: 0, y: 5)
                            .scaleEffect(appeared ? 1 : 0.5)
                            .opacity(appeared ? 1 : 0)

                        Text(appState.userName)
                            .font(.title2.bold())
                            .glassText()
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 10)

                        Text("Member since \(memberSinceDateString)")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                            .opacity(appeared ? 1 : 0)
                    }

                    // MARK: Level Card
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            Image(systemName: appState.currentLevel.icon)
                                .font(.title2)
                                .foregroundStyle(appState.currentLevel.color)
                                .frame(width: 40, height: 40)
                                .background(appState.currentLevel.color.opacity(0.15))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(appState.currentLevel.name)
                                    .font(.headline)
                                    .foregroundStyle(Color.textPrimary)
                                Text("\(appState.userXP) XP")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                            }

                            Spacer()

                            if let next = appState.nextLevel {
                                Text("\(next.minXP - appState.userXP) XP to \(next.name)")
                                    .font(.caption2)
                                    .foregroundStyle(Color.textTertiary)
                            } else {
                                Text("Max level reached!")
                                    .font(.caption2)
                                    .foregroundStyle(Color.sunGold)
                            }
                        }

                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.surfaceSecondary)
                                    .frame(height: 8)

                                Capsule()
                                    .fill(appState.currentLevel.color)
                                    .frame(width: geo.size.width * appState.levelProgress, height: 8)
                            }
                        }
                        .frame(height: 8)
                    }
                    .padding(16)
                    .glassContainer(cornerRadius: 16)
                    .padding(.horizontal)

                    // MARK: Stats Row
                    HStack(spacing: 12) {
                        StatCard(value: "\(donatedItems.count)", label: "Donated", icon: "arrow.up.circle.fill")
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 15)
                        StatCard(value: "\(claimedItems.count)", label: "Claimed", icon: "arrow.down.circle.fill")
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 15)
                        StatCard(value: "\(signedUpEvents.count)", label: "Events", icon: "calendar.badge.checkmark")
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 15)
                    }
                    .padding(.horizontal)

                    // MARK: Impact Summary
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 6) {
                            Image(systemName: "heart.circle.fill")
                                .foregroundStyle(Color.bcuMaroon)
                            Text("Your Impact")
                                .font(.headline)
                                .glassText()
                        }
                        .padding(.horizontal)

                        HStack(spacing: 12) {
                            ImpactCard(
                                value: "\(signedUpEvents.count * 2)",
                                label: "Volunteer Hours",
                                icon: "clock.fill",
                                color: .blue
                            )
                            ImpactCard(
                                value: "\(donatedItems.count + claimedItems.count)",
                                label: "Meals Shared",
                                icon: "fork.knife",
                                color: .green
                            )
                            ImpactCard(
                                value: "\(max(1, donatedItems.count + claimedItems.count + signedUpEvents.count))",
                                label: "People Helped",
                                icon: "person.2.fill",
                                color: .sunGold
                            )
                        }
                        .padding(.horizontal)
                    }

                    // MARK: Achievements
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 6) {
                            Image(systemName: "trophy.fill")
                                .foregroundStyle(Color.sunGold)
                            Text("Achievements")
                                .font(.headline)
                                .glassText()
                        }
                        .padding(.horizontal)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            AchievementBadge(
                                icon: "hand.raised.fill",
                                title: "First Claim",
                                subtitle: "Claimed your first item",
                                unlocked: !claimedItems.isEmpty,
                                color: .blue
                            )
                            AchievementBadge(
                                icon: "arrow.up.heart.fill",
                                title: "Generous Soul",
                                subtitle: "Donated your first item",
                                unlocked: !donatedItems.isEmpty,
                                color: .green
                            )
                            AchievementBadge(
                                icon: "calendar.badge.checkmark",
                                title: "Community Spirit",
                                subtitle: "Signed up for an event",
                                unlocked: !signedUpEvents.isEmpty,
                                color: .purple
                            )
                            AchievementBadge(
                                icon: "star.fill",
                                title: "Helper Level",
                                subtitle: "Reached 50 XP",
                                unlocked: appState.userXP >= 50,
                                color: .orange
                            )
                            AchievementBadge(
                                icon: "flame.fill",
                                title: "On a Roll",
                                subtitle: "Donated 3+ items",
                                unlocked: donatedItems.count >= 3,
                                color: .red
                            )
                            AchievementBadge(
                                icon: "sparkles",
                                title: "Early Adopter",
                                subtitle: "Joined during beta",
                                unlocked: true,
                                color: .sunGold
                            )
                        }
                        .padding(.horizontal)
                    }

                    // MARK: My Activity
                    VStack(alignment: .leading, spacing: 12) {
                        Text("My Activity")
                            .font(.headline)
                            .glassText()
                            .padding(.horizontal)

                        if recentActivity.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Color.sunGold.opacity(0.7))
                                Text("No activity yet")
                                    .font(.headline)
                                    .foregroundStyle(Color.textPrimary)
                                Text("Share food, claim items, or volunteer to get started")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                            .padding(.horizontal)
                            .glassContainer(cornerRadius: 16)
                            .padding(.horizontal)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(recentActivity, id: \.id) { activity in
                                    ActivityRow(
                                        icon: activity.icon,
                                        title: activity.title,
                                        date: activity.date,
                                        status: activity.status,
                                        statusColor: activity.statusColor
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(.bottom, 30)
            }
        }
        .presentationBackground(.ultraThinMaterial)
        .onAppear {
            guard !appeared else { return }
            withAnimation(
                AccessibilityHelper.prefersReducedMotion
                    ? .none
                    : .spring(response: 0.5, dampingFraction: 0.75).delay(0.1)
            ) {
                appeared = true
            }
        }
    }

    // MARK: - Helpers

    private var memberSinceDateString: String {
        if joinDateTimestamp == 0 {
            DispatchQueue.main.async {
                joinDateTimestamp = Date().timeIntervalSince1970
            }
        }
        let date = joinDateTimestamp == 0 ? Date() : Date(timeIntervalSince1970: joinDateTimestamp)
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Stat Card

private struct StatCard: View {
    let value: String
    let label: String
    let icon: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.sunGold)

            Text(value)
                .font(.title2.bold())
                .foregroundStyle(Color.textPrimary)

            Text(label)
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .glassContainer(cornerRadius: 16)
    }
}

// MARK: - Activity Row

private struct ActivityRow: View {
    let icon: String
    let title: String
    let date: Date
    let status: String
    let statusColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.sunGold)
                .frame(width: 36, height: 36)
                .background(Color.sunGold.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
                Text(dateString)
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer()

            Text(status)
                .font(.caption2.bold())
                .foregroundStyle(statusColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.15))
                .clipShape(Capsule())
        }
        .padding(12)
        .glassContainer(cornerRadius: 14)
    }

    private var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Impact Card

private struct ImpactCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(Color.textPrimary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .glassContainer(cornerRadius: 14)
    }
}

// MARK: - Achievement Badge

private struct AchievementBadge: View {
    let icon: String
    let title: String
    let subtitle: String
    let unlocked: Bool
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(unlocked ? color : Color.textTertiary)
                .frame(width: 36, height: 36)
                .background((unlocked ? color : Color.textTertiary).opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.bold())
                    .foregroundStyle(unlocked ? Color.textPrimary : Color.textTertiary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(Color.textTertiary)
                    .lineLimit(1)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassContainer(cornerRadius: 12)
        .opacity(unlocked ? 1 : 0.5)
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color.surfacePrimary.ignoresSafeArea()
        ProfileView()
            .environmentObject(AppState())
            .modelContainer(for: [FoodItem.self, VolunteerEvent.self], inMemory: true)
    }
}
