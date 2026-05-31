import SwiftUI
import SwiftData
import CoreLocation

@Model
final class VolunteerEvent {
    var id: UUID
    var title: String
    var eventDescription: String
    var clubName: String
    var eventDate: Date
    var time: String
    var rolesRaw: String // Comma-separated
    var isSignedUp: Bool
    var latitude: Double?
    var longitude: Double?
    var createdByName: String

    var roles: [String] {
        get { rolesRaw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) } }
        set { rolesRaw = newValue.joined(separator: ",") }
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var dateString: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d"
        return fmt.string(from: eventDate)
    }

    init(
        title: String,
        eventDescription: String = "",
        clubName: String,
        eventDate: Date,
        time: String,
        roles: [String],
        isSignedUp: Bool = false,
        latitude: Double? = nil,
        longitude: Double? = nil,
        createdByName: String = ""
    ) {
        self.id = UUID()
        self.title = title
        self.eventDescription = eventDescription
        self.clubName = clubName
        self.eventDate = eventDate
        self.time = time
        self.rolesRaw = roles.joined(separator: ",")
        self.isSignedUp = isSignedUp
        self.latitude = latitude
        self.longitude = longitude
        self.createdByName = createdByName
    }
}
