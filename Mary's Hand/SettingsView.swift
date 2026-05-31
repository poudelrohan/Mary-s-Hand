import SwiftUI
import SwiftData

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query var items: [FoodItem]
    @Query var events: [VolunteerEvent]

    @State private var editableName: String = ""
    @State private var showClearDataAlert = false

    // MARK: - Computed Stats

    private var itemsShared: Int {
        items.filter { $0.postedByName == appState.userName }.count
    }

    private var itemsClaimed: Int {
        items.filter { $0.claimedByName == appState.userName }.count
    }

    private var hoursVolunteered: Int {
        events.filter(\.isSignedUp).count * 2
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            Color.surfacePrimary.ignoresSafeArea()
            AuroraBackgroundView()

            ScrollView {
                VStack(spacing: 24) {
                    header
                    appearanceSection
                    profileSection
                    aboutSection
                    dataSection
                    Spacer(minLength: 40)
                }
                .padding(.top, 16)
            }
        }
        .onAppear {
            editableName = appState.userName
        }
        .alert("Clear All Data?", isPresented: $showClearDataAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Clear Everything", role: .destructive) {
                clearAllData()
            }
        } message: {
            Text("This will permanently delete all your food items, volunteer events, and reset your name. This cannot be undone.")
        }
        .preferredColorScheme(appState.resolvedColorScheme)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.title3)
                    .foregroundStyle(Color.textSecondary)
                    .padding(10)
                    .glassContainer(cornerRadius: 12)
            }
            Spacer()
            Text("Settings")
                .font(.headline)
                .glassText()
            Spacer()
            Image(systemName: "xmark")
                .hidden()
                .padding(10)
        }
        .padding(.horizontal)
    }

    // MARK: - Section 1: Appearance

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("APPEARANCE")
                .font(.caption)
                .foregroundStyle(Color.textTertiary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                // Theme Row
                HStack {
                    Text("Theme")
                        .foregroundStyle(Color.textPrimary)

                    Spacer()

                    HStack(spacing: 4) {
                        themeOption(icon: "sun.max.fill", label: "Light", value: "light")
                        themeOption(icon: "circle.lefthalf.filled", label: "System", value: "system")
                        themeOption(icon: "moon.fill", label: "Dark", value: "dark")
                    }
                    .padding(3)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding()

                Divider()
                    .overlay(Color.borderSubtle)

                // Font Row
                VStack(alignment: .leading, spacing: 10) {
                    Text("Font")
                        .foregroundStyle(Color.textPrimary)

                    HStack(spacing: 10) {
                        fontCard(label: "System", fontPreview: .system(.body, design: .default), value: "system")
                        fontCard(label: "Rounded", fontPreview: .system(.body, design: .rounded), value: "rounded")
                        fontCard(label: "Dyslexic", fontPreview: .custom("OpenDyslexic", size: 16), value: "dyslexic")
                    }
                }
                .padding()
            }
            .glassContainer(cornerRadius: 16)
        }
        .padding(.horizontal)
    }

    private func themeOption(icon: String, label: String, value: String) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                appState.themeMode = value
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                Text(label)
                    .font(.caption2.weight(.medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                appState.themeMode == value
                    ? Color.bcuMaroon.opacity(0.7)
                    : Color.clear
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .foregroundStyle(
            appState.themeMode == value
                ? Color.white
                : Color.textSecondary
        )
    }

    private func fontCard(label: String, fontPreview: Font, value: String) -> some View {
        let isSelected = appState.fontChoice == value
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                appState.fontChoice = value
            }
        } label: {
            Text(label)
                .font(fontPreview)
                .foregroundStyle(Color.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(
                            isSelected ? Color.bcuMaroon : Color.borderSubtle,
                            lineWidth: isSelected ? 2 : 1
                        )
                )
        }
    }

    // MARK: - Section 2: Profile

    private var profileSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PROFILE")
                .font(.caption)
                .foregroundStyle(Color.textTertiary)
                .padding(.horizontal, 4)

            VStack(spacing: 16) {
                // Avatar + Name
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.bcuMaroon.opacity(0.2))
                            .frame(width: 60, height: 60)
                            .overlay(
                                Circle()
                                    .stroke(Color.sunGold, lineWidth: 2)
                            )

                        Text(appState.userInitials)
                            .font(.title2.bold())
                            .foregroundStyle(Color.bcuMaroon)
                    }

                    TextField("Your Name", text: $editableName)
                        .foregroundStyle(Color.textPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.borderSubtle, lineWidth: 1)
                        )
                        .onChange(of: editableName) {
                            appState.userName = editableName
                        }
                }

                // Stats Row
                HStack(spacing: 12) {
                    statBox(value: itemsShared, label: "Items Shared", icon: "arrow.up.circle.fill")
                    statBox(value: itemsClaimed, label: "Items Claimed", icon: "arrow.down.circle.fill")
                    statBox(value: hoursVolunteered, label: "Hours Volunteered", icon: "clock.fill")
                }
            }
            .padding()
            .glassContainer(cornerRadius: 16)
        }
        .padding(.horizontal)
    }

    private func statBox(value: Int, label: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(Color.sunGold)

            Text("\(value)")
                .font(.title3.bold())
                .foregroundStyle(Color.textPrimary)

            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.textTertiary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.borderSubtle, lineWidth: 1)
        )
    }

    // MARK: - Section 3: About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ABOUT")
                .font(.caption)
                .foregroundStyle(Color.textTertiary)
                .padding(.horizontal, 4)

            VStack(spacing: 16) {
                // App Identity
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.bcuMaroon)
                            .frame(width: 52, height: 52)

                        Image(systemName: "hand.raised.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                    }

                    Text("Mary's Hand")
                        .font(.title3.bold())
                        .foregroundStyle(Color.textPrimary)

                    Text("v1.0")
                        .font(.caption)
                        .foregroundStyle(Color.textTertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 4)

                // Mission Statement
                Text("Built for the Bethune-Cookman University community to connect neighbors, reduce food waste, and ensure no one goes hungry. Share what you can, take what you need.")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.borderSubtle, lineWidth: 1)
                    )

                Text("Made with love at BCU")
                    .font(.caption)
                    .foregroundStyle(Color.textTertiary)

                Divider()
                    .overlay(Color.borderSubtle)

                // Action Rows
                VStack(spacing: 0) {
                    aboutRow(icon: "star.fill", label: "Rate the App")

                    Divider()
                        .overlay(Color.borderSubtle)
                        .padding(.leading, 44)

                    aboutRow(icon: "envelope.fill", label: "Send Feedback")
                }
            }
            .padding()
            .glassContainer(cornerRadius: 16)
        }
        .padding(.horizontal)
    }

    private func aboutRow(icon: String, label: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(Color.bcuMaroon)
                .frame(width: 24)

            Text(label)
                .foregroundStyle(Color.textPrimary)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(Color.textTertiary)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Section 4: Data

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DATA")
                .font(.caption)
                .foregroundStyle(Color.textTertiary)
                .padding(.horizontal, 4)

            Button {
                showClearDataAlert = true
            } label: {
                HStack {
                    Image(systemName: "trash.fill")
                    Text("Clear All My Data")
                        .fontWeight(.medium)
                }
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.red.opacity(0.3), lineWidth: 1)
                )
            }
            .glassContainer(cornerRadius: 16)
        }
        .padding(.horizontal)
    }

    // MARK: - Actions

    private func clearAllData() {
        do {
            try modelContext.delete(model: FoodItem.self)
            try modelContext.delete(model: VolunteerEvent.self)
            try modelContext.save()
        } catch {
            print("Failed to clear data: \(error)")
        }
        appState.userName = ""
        editableName = ""
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState())
        .modelContainer(for: [FoodItem.self, VolunteerEvent.self], inMemory: true)
}
