import SwiftUI
import SwiftData
import CoreLocation

enum ItemStatus: String, Codable, CaseIterable {
    case available = "Available"
    case claimed = "Claimed"
    case expired = "Expired"

    var icon: String {
        switch self {
        case .available: return "checkmark.circle.fill"
        case .claimed: return "hand.raised.fill"
        case .expired: return "clock.badge.exclamationmark.fill"
        }
    }
}

@Model
final class FoodItem {
    var id: UUID
    var title: String
    var category: String
    var itemDescription: String
    var imageData: Data?
    var latitude: Double?
    var longitude: Double?
    var postedDate: Date
    var expirationDate: Date?
    var statusRaw: String
    var postedByName: String
    var claimedByName: String?
    var claimedDate: Date?

    var status: ItemStatus {
        get { ItemStatus(rawValue: statusRaw) ?? .available }
        set { statusRaw = newValue.rawValue }
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var categoryIcon: String {
        switch category {
        case "Produce": return "leaf.fill"
        case "Canned": return "cylinder.fill"
        case "Meal": return "fork.knife"
        case "Dairy": return "cup.and.saucer.fill"
        case "Bakery": return "birthday.cake.fill"
        case "Frozen": return "snowflake"
        default: return "bag.fill"
        }
    }

    var isExpired: Bool {
        if let exp = expirationDate { return exp < Date() }
        return false
    }

    init(
        title: String,
        category: String,
        itemDescription: String = "",
        imageData: Data? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        postedDate: Date = Date(),
        expirationDate: Date? = nil,
        status: ItemStatus = .available,
        postedByName: String = ""
    ) {
        self.id = UUID()
        self.title = title
        self.category = category
        self.itemDescription = itemDescription
        self.imageData = imageData
        self.latitude = latitude
        self.longitude = longitude
        self.postedDate = postedDate
        self.expirationDate = expirationDate
        self.statusRaw = status.rawValue
        self.postedByName = postedByName
    }
}
