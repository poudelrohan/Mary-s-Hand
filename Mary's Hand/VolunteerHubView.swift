import SwiftUI
import SwiftData
import MapKit

// MARK: - Events Feed View
struct EventsFeedView: View {
    @EnvironmentObject var appState: AppState
    @Query(sort: \VolunteerEvent.eventDate) private var events: [VolunteerEvent]
    @Environment(\.modelContext) private var modelContext
    @State private var showCreateEvent = false
    @State private var selectedEvent: VolunteerEvent?

    private var signedUpCount: Int {
        events.filter(\.isSignedUp).count
    }

    private var impactHours: Int {
        signedUpCount * 2
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // Stats row
                HStack(spacing: 6) {
                    Image(systemName: "person.2.fill")
                        .font(.caption2)
                        .foregroundStyle(Color.textSecondary)
                    Text("\(signedUpCount)/\(events.count) events")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                    Text("\u{00B7}")
                        .foregroundStyle(Color.textTertiary)
                    Text("\(impactHours)h impact")
                        .font(.caption)
                        .foregroundStyle(Color.sunGold)
                }
                .padding(.horizontal)
                .padding(.bottom, 8)

                // Events Scroll
                if events.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.system(size: 44))
                            .foregroundStyle(Color.sunGold.opacity(0.7))

                        Text("No events yet")
                            .font(.headline)
                            .foregroundStyle(Color.textPrimary)

                        Text("Create an event to get your community involved")
                            .font(.subheadline)
                            .foregroundStyle(Color.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        Button {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                showCreateEvent = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                Text("Create Event")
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
                    .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(events) { event in
                                EventCard(event: event)
                                    .onTapGesture {
                                        selectedEvent = event
                                    }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 90)
                    }
                }
            }

            // Floating Create Event button (compact FAB)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                            showCreateEvent = true
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(Color.textPrimary)
                            .frame(width: 56, height: 56)
                            .background(Color.bcuMaroon.opacity(0.9))
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.borderSubtle, lineWidth: 1))
                            .shadow(color: .bcuMaroon.opacity(0.5), radius: 10)
                    }
                    .accessibilityLabel("Create new event")
                    .padding(.trailing, 20)
                    .padding(.bottom, 70)
                }
            }
        }
        .sheet(isPresented: $showCreateEvent) {
            CreateEventSheet()
                .environmentObject(appState)
        }
        .sheet(item: $selectedEvent) { event in
            EventDetailSheet(event: event)
                .environmentObject(appState)
                .presentationDetents([.large])
                .presentationBackground(.clear)
        }
    }
}

// MARK: - Create Event Sheet
struct CreateEventSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title = ""
    @State private var eventDescription = ""
    @State private var clubName = ""
    @State private var date = Date()
    @State private var time = ""
    @State private var rolesText = ""
    @State private var eventCoordinate: CLLocationCoordinate2D?

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        !clubName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.surfacePrimary.ignoresSafeArea()
                AuroraBackgroundView()

                ScrollView {
                    VStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Event Name")
                                .font(.caption.bold())
                                .foregroundStyle(Color.textSecondary)
                            TextField("e.g. Food Pantry Sort", text: $title)
                                .foregroundStyle(Color.textPrimary)
                                .padding()
                                .glassContainer(cornerRadius: 12)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.caption.bold())
                                .foregroundStyle(Color.textSecondary)
                            TextField("What's this event about?", text: $eventDescription, axis: .vertical)
                                .lineLimit(3...5)
                                .foregroundStyle(Color.textPrimary)
                                .padding()
                                .glassContainer(cornerRadius: 12)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Club / Organization")
                                .font(.caption.bold())
                                .foregroundStyle(Color.textSecondary)
                            TextField("e.g. CS Club", text: $clubName)
                                .foregroundStyle(Color.textPrimary)
                                .padding()
                                .glassContainer(cornerRadius: 12)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Date")
                                .font(.caption.bold())
                                .foregroundStyle(Color.textSecondary)
                            DatePicker("", selection: $date, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .tint(Color.sunGold)
                                .padding()
                                .glassContainer(cornerRadius: 12)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Roles Needed (comma separated)")
                                .font(.caption.bold())
                                .foregroundStyle(Color.textSecondary)
                            TextField("e.g. Sorting, Bagging, Driving", text: $rolesText)
                                .foregroundStyle(Color.textPrimary)
                                .padding()
                                .glassContainer(cornerRadius: 12)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Event Location")
                                .font(.caption.bold())
                                .foregroundStyle(Color.textSecondary)
                            Text("Drag the map to set where people should go")
                                .font(.caption2)
                                .foregroundStyle(Color.textTertiary)
                            LocationPickerMapView(coordinate: $eventCoordinate)
                        }

                        LiquidGlassButton(title: "Create Event", icon: "calendar.badge.plus", action: {
                            createEvent()
                        })
                        .opacity(isValid ? 1 : 0.4)
                        .disabled(!isValid)
                        .padding(.top, 10)
                    }
                    .padding()
                    .padding(.top, 10)
                }
            }
            .navigationTitle("New Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.sunGold)
                }
            }
        }
    }

    private func createEvent() {
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "h:mm a"
        let timeStr = timeFormatter.string(from: date)

        let roles = rolesText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let event = VolunteerEvent(
            title: title.trimmingCharacters(in: .whitespaces),
            eventDescription: eventDescription.trimmingCharacters(in: .whitespaces),
            clubName: clubName.trimmingCharacters(in: .whitespaces),
            eventDate: date,
            time: timeStr,
            roles: roles.isEmpty ? ["Volunteer"] : roles,
            isSignedUp: false,
            latitude: eventCoordinate?.latitude,
            longitude: eventCoordinate?.longitude,
            createdByName: appState.userName
        )

        withAnimation {
            modelContext.insert(event)
        }
        appState.addXP(25)
        dismiss()
    }
}

// MARK: - Event Card
struct EventCard: View {
    @Bindable var event: VolunteerEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Row: Date & Club
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.dateString)
                        .font(.caption.bold())
                        .foregroundStyle(Color.sunGold)
                    Text(event.title)
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)
                }
                Spacer()
                if event.isSignedUp {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                        Text("Signed Up")
                            .font(.caption2.bold())
                    }
                    .foregroundStyle(.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.15))
                    .clipShape(Capsule())
                    .accessibilityLabel("You are signed up for this event")
                }
                Text(event.clubName)
                    .font(.caption2)
                    .foregroundStyle(Color.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.surfaceSecondary)
                    .clipShape(Capsule())
            }

            // Description
            if !event.eventDescription.isEmpty {
                Text(event.eventDescription)
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
            }

            // Middle: Roles & Time
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                        .foregroundStyle(Color.textSecondary)
                    Text(event.time)
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }

                Spacer()

                HStack(spacing: 4) {
                    ForEach(event.roles.prefix(2), id: \.self) { role in
                        Text(role)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.surfaceSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            .foregroundStyle(Color.textSecondary)
                    }
                    if event.roles.count > 2 {
                        Text("+\(event.roles.count - 2)")
                            .font(.caption2)
                            .foregroundStyle(Color.textTertiary)
                    }
                }
            }

        }
        .padding(16)
        .contentShape(Rectangle())
        .glassContainer(cornerRadius: 20)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(event.title), \(event.dateString), \(event.clubName)")
        .accessibilityHint("Double tap to view event details")
    }
}

// MARK: - Event Detail Sheet
struct EventDetailSheet: View {
    @EnvironmentObject var appState: AppState
    @Bindable var event: VolunteerEvent
    @Environment(\.dismiss) var dismiss
    @State private var showVolunteerConfirmation = false

    var body: some View {
        ZStack {
            Color.surfacePrimary.ignoresSafeArea()
            AuroraBackgroundView()

            ScrollView {
                VStack(spacing: 24) {
                    // Drag indicator
                    Capsule()
                        .fill(Color.textTertiary)
                        .frame(width: 40, height: 5)
                        .padding(.top, 12)

                    // Title
                    Text(event.title)
                        .font(.title.bold())
                        .foregroundStyle(Color.textPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    // Club badge
                    Text(event.clubName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(Color.borderSubtle, lineWidth: 1)
                        )

                    // Description
                    if !event.eventDescription.isEmpty {
                        Text(event.eventDescription)
                            .font(.subheadline)
                            .foregroundStyle(Color.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // Date & Time section
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: "calendar")
                                .font(.title3)
                                .foregroundStyle(Color.sunGold)
                                .frame(width: 30)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Date")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                                Text(event.dateString)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Color.textPrimary)
                            }
                            Spacer()
                        }

                        HStack(spacing: 12) {
                            Image(systemName: "clock")
                                .font(.title3)
                                .foregroundStyle(Color.sunGold)
                                .frame(width: 30)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Time")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                                Text(event.time)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Color.textPrimary)
                            }
                            Spacer()
                        }

                        if !event.createdByName.isEmpty {
                            HStack(spacing: 12) {
                                Image(systemName: "person.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color.sunGold)
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Organized by")
                                        .font(.caption)
                                        .foregroundStyle(Color.textSecondary)
                                    Text(event.createdByName)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(Color.textPrimary)
                                }
                                Spacer()
                            }
                        }
                    }
                    .padding(16)
                    .glassContainer(cornerRadius: 16)
                    .padding(.horizontal)

                    // Roles section
                    if !event.roles.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Roles Needed")
                                .font(.subheadline.bold())
                                .foregroundStyle(Color.textSecondary)

                            // Wrapping chip layout using flow
                            FlowLayout(spacing: 8) {
                                ForEach(event.roles, id: \.self) { role in
                                    Text(role)
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(.ultraThinMaterial)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color.borderSubtle, lineWidth: 1)
                                        )
                                        .foregroundStyle(Color.textPrimary)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Location map + directions
                    if let coordinate = event.coordinate {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Location")
                                .font(.subheadline.bold())
                                .foregroundStyle(Color.textSecondary)
                                .padding(.horizontal)

                            Map(initialPosition: .region(MKCoordinateRegion(
                                center: coordinate,
                                span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
                            ))) {
                                Marker(event.title, coordinate: coordinate)
                                    .tint(Color.bcuMaroon)
                            }
                            .frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.borderSubtle, lineWidth: 1)
                            )
                            .allowsHitTesting(false)
                            .padding(.horizontal)

                            // Get Directions button
                            Button {
                                let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
                                let mapItem = MKMapItem(location: location, address: nil)
                                mapItem.name = event.title
                                mapItem.openInMaps(launchOptions: [
                                    MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
                                ])
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "arrow.triangle.turn.up.right.fill")
                                        .font(.subheadline.weight(.semibold))
                                    Text("Get Directions")
                                        .font(.subheadline.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.blue.opacity(0.15))
                                .foregroundStyle(Color.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .padding(.horizontal)
                            .accessibilityLabel("Get directions to \(event.title)")
                        }
                    }

                    Spacer(minLength: 20)

                    // Volunteer / Cancel Signup button
                    if !showVolunteerConfirmation {
                        Button {
                            if event.isSignedUp {
                                withAnimation(.spring()) {
                                    event.isSignedUp = false
                                }
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                UIAccessibility.post(notification: .announcement, argument: "Cancelled signup for \(event.title)")
                            } else {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                    showVolunteerConfirmation = true
                                }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: event.isSignedUp ? "xmark.circle.fill" : "hand.raised.fill")
                                Text(event.isSignedUp ? "Cancel Signup" : "Volunteer")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                event.isSignedUp
                                    ? Color.red.opacity(0.4)
                                    : Color.bcuMaroon.opacity(0.8)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(
                                        event.isSignedUp
                                            ? Color.red.opacity(0.5)
                                            : Color.borderSubtle,
                                        lineWidth: 1
                                    )
                            )
                        }
                        .foregroundStyle(Color.textPrimary)
                        .padding(.horizontal)
                        .padding(.bottom, 30)
                    }
                }
            }

            // Confirmation bar overlay
            if showVolunteerConfirmation {
                VStack {
                    Spacer()
                    ConfirmationBarView(
                        message: "Signing up for \(event.title)...",
                        icon: "hand.raised.fill",
                        duration: 1.8,
                        onConfirm: {
                            withAnimation(.spring()) {
                                event.isSignedUp = true
                            }
                            appState.addXP(20)
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            UIAccessibility.post(notification: .announcement, argument: "Signed up for \(event.title)")
                            withAnimation(.spring(response: 0.3)) {
                                showVolunteerConfirmation = false
                            }
                        },
                        onCancel: {
                            withAnimation(.spring(response: 0.3)) {
                                showVolunteerConfirmation = false
                            }
                        }
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 30)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

// MARK: - Flow Layout for Role Chips
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func arrangeSubviews(proposal: ProposedViewSize, subviews: Subviews) -> (positions: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (positions, CGSize(width: maxWidth, height: y + rowHeight))
    }
}

#Preview {
    EventsFeedView()
        .environmentObject(AppState())
        .modelContainer(for: VolunteerEvent.self, inMemory: true)
}
