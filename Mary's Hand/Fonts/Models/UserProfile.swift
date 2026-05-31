import SwiftUI
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var joinDate: Date
    var itemsDonated: Int
    var itemsClaimed: Int
    var eventsVolunteered: Int

    init(name: String, joinDate: Date = Date()) {
        self.id = UUID()
        self.name = name
        self.joinDate = joinDate
        self.itemsDonated = 0
        self.itemsClaimed = 0
        self.eventsVolunteered = 0
    }
}
