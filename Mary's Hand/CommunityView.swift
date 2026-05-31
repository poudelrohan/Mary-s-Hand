import SwiftData
import SwiftUI

struct CommunityView: View {
    @EnvironmentObject var appState: AppState
    @Query(sort: \VolunteerEvent.eventDate) private var events: [VolunteerEvent]
    @State private var segment = 0

    private var impactHours: Int {
        events.filter(\.isSignedUp).count * 2
    }

    var body: some View {
        ZStack {
            Color.clear.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header - compact, single line
                HStack(alignment: .center) {
                    Text(segment == 0 ? "Food Board" : "Events")
                        .font(.title2.bold())
                        .glassText()
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "heart.fill")
                            .font(.caption)
                            .foregroundStyle(Color.sunGold)
                        Text("\(impactHours)h")
                            .font(.caption.bold())
                            .foregroundStyle(Color.sunGold)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.surfaceSecondary)
                    .clipShape(Capsule())
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 8)

                // Segmented control
                Picker("", selection: $segment) {
                    Text("Food Board").tag(0)
                    Text("Events").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.bottom, 10)

                // Content
                if segment == 0 {
                    MarketplaceFeedView()
                } else {
                    EventsFeedView()
                }
            }
        }
    }
}

#Preview {
    CommunityView()
        .environmentObject(AppState())
}
