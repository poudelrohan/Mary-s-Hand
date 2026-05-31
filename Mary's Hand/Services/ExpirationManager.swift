import SwiftUI
import SwiftData

enum ExpirationManager {
    @MainActor
    static func checkExpirations(context: ModelContext) {
        let predicate = #Predicate<FoodItem> { item in
            item.statusRaw == "Available"
        }
        let descriptor = FetchDescriptor<FoodItem>(predicate: predicate)

        guard let items = try? context.fetch(descriptor) else { return }

        let now = Date()
        for item in items {
            if let expDate = item.expirationDate, expDate < now {
                item.status = .expired
            }
        }

        try? context.save()
    }
}
