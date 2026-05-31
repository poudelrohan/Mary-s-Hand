import SwiftUI
import SwiftData
import CoreText
import UIKit

@main
struct Mary_s_HandApp: App {

    init() {
        registerCustomFonts()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [FoodItem.self, VolunteerEvent.self, UserProfile.self]) { result in
            switch result {
            case .success(let container):
                SeedData.seedIfNeeded(context: container.mainContext)
                ExpirationManager.checkExpirations(context: container.mainContext)
                NotificationManager.requestPermission()
            case .failure(let error):
                print("SwiftData container failed: \(error)")
            }
        }
    }
}

// MARK: - Font Registration
private func registerCustomFonts() {
    let fontNames = ["OpenDyslexic-Regular", "OpenDyslexic-Bold"]
    for fontName in fontNames {
        guard let url = Bundle.main.url(forResource: fontName, withExtension: "otf", subdirectory: "Fonts") else {
            // Try without subdirectory (depends on how Xcode copies resources)
            if let flatURL = Bundle.main.url(forResource: fontName, withExtension: "otf") {
                CTFontManagerRegisterFontsForURL(flatURL as CFURL, .process, nil)
            }
            continue
        }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

// MARK: - Seed Data (first launch only)
enum SeedData {
    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        // Check if we already have data
        let itemCount = (try? context.fetchCount(FetchDescriptor<FoodItem>())) ?? 0
        guard itemCount == 0 else { return }

        // Helper to load bundled image as JPEG data
        func imageData(_ assetName: String) -> Data? {
            UIImage(named: assetName)?.jpegData(compressionQuality: 0.7)
        }

        // Seed food items — spread across ~5 mile radius around BCU (29.2146, -81.0303)
        // Ocean is EAST (~-81.00), so keep items WEST of -81.01
        // Dense cluster on campus, moderate nearby, sparse at community edges
        let items: [FoodItem] = [
            // === ON CAMPUS (tight cluster around BCU) ===
            FoodItem(title: "Grilled Panini Platter", category: "Meal", itemDescription: "Leftover catering from SGA meeting — grilled cheese paninis with dipping sauces", imageData: imageData("food_sandwiches"), latitude: 29.2085, longitude: -81.0395, expirationDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()), postedByName: "BCU SGA"),
            FoodItem(title: "Strawberry Panna Cotta Cups", category: "Dairy", itemDescription: "Homemade panna cotta with fresh strawberries, 6 jars. Pickup from Moore Hall", imageData: imageData("food_yogurt"), latitude: 29.2157, longitude: -81.0312, expirationDate: Calendar.current.date(byAdding: .day, value: 5, to: Date()), postedByName: "Jordan T."),
            FoodItem(title: "Chocolate & Candy Bar Box", category: "Other", itemDescription: "Assorted candy bars — Snickers, KitKat, Twix, Mars & more. Sealed box from event", imageData: imageData("food_granola_bars"), latitude: 29.2139, longitude: -81.0295, expirationDate: Calendar.current.date(byAdding: .month, value: 3, to: Date()), postedByName: "Tamika D."),
            FoodItem(title: "Penne Marinara Bowl", category: "Meal", itemDescription: "Made too much — penne pasta in homemade red sauce, serves 3", imageData: imageData("food_pasta"), latitude: 29.2163, longitude: -81.0308, expirationDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()), postedByName: "Jasmine L."),
            FoodItem(title: "Ripe Banana Bunch", category: "Produce", itemDescription: "5 bananas, perfect for smoothies or banana bread", imageData: imageData("food_bananas"), latitude: 29.2133, longitude: -81.0318, expirationDate: Calendar.current.date(byAdding: .day, value: 4, to: Date()), postedByName: "Priya N."),

            // === NEAR CAMPUS — walking distance (~0.5-1 mi) ===
            FoodItem(title: "Fresh Sliced Oranges", category: "Produce", itemDescription: "Freshly sliced Florida oranges, great for snacking or juice", imageData: imageData("food_oranges"), latitude: 29.2098, longitude: -81.0248, expirationDate: Calendar.current.date(byAdding: .day, value: 6, to: Date()), postedByName: "Aaliyah M."),
            FoodItem(title: "Herb Chicken Stir-Fry", category: "Meal", itemDescription: "Homemade chicken stir-fry with tomatoes, basil & parmesan — feeds 2", imageData: imageData("food_chicken_rice"), latitude: 29.2205, longitude: -81.0370, expirationDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()), postedByName: "DeShawn K."),
            FoodItem(title: "Fresh Baked Wheat Bread", category: "Bakery", itemDescription: "Baked this morning! Sliced whole grain loaf, pick up today", imageData: imageData("food_bread"), latitude: 29.2072, longitude: -81.0385, expirationDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()), postedByName: "Keisha W."),
            FoodItem(title: "BBQ Chicken Pizza", category: "Meal", itemDescription: "Homemade BBQ chicken pizza with red onions & cilantro, half left", imageData: imageData("food_pizza"), latitude: 29.2220, longitude: -81.0410, expirationDate: Calendar.current.date(byAdding: .day, value: 4, to: Date()), postedByName: "Marcus J."),

            // === DAYTONA COMMUNITY — driving distance (~2-4 mi, WEST of ocean) ===
            FoodItem(title: "Fresh Garden Strawberries", category: "Produce", itemDescription: "Picked fresh from the community garden, big ripe strawberries", imageData: imageData("food_canned_soup"), latitude: 29.1960, longitude: -81.0520, expirationDate: Calendar.current.date(byAdding: .day, value: 5, to: Date()), postedByName: "Maria R."),
            FoodItem(title: "Dry Pasta Variety Pack", category: "Other", itemDescription: "Spaghetti, penne & fettuccine — enough for several meals", imageData: imageData("food_black_beans"), latitude: 29.1870, longitude: -81.0450, expirationDate: Calendar.current.date(byAdding: .month, value: 10, to: Date()), postedByName: "Tyler B."),
            FoodItem(title: "Bag of Red Apples", category: "Produce", itemDescription: "Fresh red apples from Publix, bought too many", imageData: imageData("food_apples"), latitude: 29.2350, longitude: -81.0480, expirationDate: Calendar.current.date(byAdding: .day, value: 7, to: Date()), postedByName: "Chris P.")
        ]
        // Set a realistic join date (~3 weeks ago)
        if UserDefaults.standard.double(forKey: "joinDate") == 0 {
            let threeWeeksAgo = Calendar.current.date(byAdding: .day, value: -21, to: Date()) ?? Date()
            UserDefaults.standard.set(threeWeeksAgo.timeIntervalSince1970, forKey: "joinDate")
        }

        // Stagger posted dates so it looks like organic community activity
        items[0].postedDate = Calendar.current.date(byAdding: .hour, value: -4, to: Date()) ?? Date()
        items[1].postedDate = Calendar.current.date(byAdding: .hour, value: -18, to: Date()) ?? Date()
        items[2].postedDate = Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
        items[3].postedDate = Calendar.current.date(byAdding: .hour, value: -6, to: Date()) ?? Date()
        items[4].postedDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        items[5].postedDate = Calendar.current.date(byAdding: .hour, value: -10, to: Date()) ?? Date()
        items[6].postedDate = Calendar.current.date(byAdding: .hour, value: -3, to: Date()) ?? Date()
        items[7].postedDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        items[8].postedDate = Calendar.current.date(byAdding: .hour, value: -8, to: Date()) ?? Date()
        items[9].postedDate = Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date()
        items[10].postedDate = Calendar.current.date(byAdding: .day, value: -5, to: Date()) ?? Date()
        items[11].postedDate = Calendar.current.date(byAdding: .hour, value: -14, to: Date()) ?? Date()

        // Mark some items as claimed to simulate prior activity
        items[1].status = .claimed  // Panna Cotta
        items[1].claimedByName = "__USER__"
        items[1].claimedDate = Calendar.current.date(byAdding: .hour, value: -12, to: Date())

        items[5].status = .claimed  // Fresh Sliced Oranges
        items[5].claimedByName = "__USER__"
        items[5].claimedDate = Calendar.current.date(byAdding: .hour, value: -6, to: Date())

        items.forEach { context.insert($0) }

        // Add user-posted item
        let userItem = FoodItem(title: "Leftover Rice & Beans", category: "Meal", itemDescription: "Made a big pot of black beans and rice, enough for 4 servings", latitude: 29.2210, longitude: -81.0365, expirationDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()), postedByName: "__USER__")
        userItem.postedDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        context.insert(userItem)

        // Seed events — spread across campus + wider Daytona Beach community
        // Ocean EAST of -81.01, so all community events stay WEST
        let cal = Calendar.current
        let events: [VolunteerEvent] = [
            // === University events (on/near BCU campus) ===
            VolunteerEvent(title: "Wildcats Meal Share Night", eventDescription: "Join fellow Wildcats for a community dinner! We'll cook meals together and share with students in need. Bring your favorite recipe or just come hungry and ready to help.", clubName: "BCU Wildcats Care", eventDate: cal.date(byAdding: .day, value: 3, to: Date())!, time: "6:00 PM", roles: ["Cooking", "Serving", "Cleanup"], latitude: 29.2160, longitude: -81.0315, createdByName: "Marcus J."),
            VolunteerEvent(title: "SGA Canned Food Drive", eventDescription: "Help SGA collect non-perishable food items for students facing food insecurity. Drop-off stations will be set up across campus. Volunteers needed to sort and organize donations.", clubName: "BCU SGA", eventDate: cal.date(byAdding: .day, value: 5, to: Date())!, time: "11:00 AM", roles: ["Collection", "Sorting", "Transport"], latitude: 29.2140, longitude: -81.0290, createdByName: "Aisha T."),
            VolunteerEvent(title: "Greek Council Snack Packs", eventDescription: "Assemble snack packs with healthy options for students to grab between classes. We're aiming to make 200 packs! All supplies provided — just bring your energy.", clubName: "BCU Greek Council", eventDate: cal.date(byAdding: .day, value: 8, to: Date())!, time: "2:00 PM", roles: ["Assembly", "Distribution", "Outreach"], latitude: 29.2135, longitude: -81.0305, createdByName: "DeShawn W."),
            VolunteerEvent(title: "Wildcats Study & Snacks", eventDescription: "Finals prep meets food — free snacks and tutoring at the library. Peer tutors and snack prep volunteers needed to keep everyone fueled and focused.", clubName: "BCU Library Services", eventDate: cal.date(byAdding: .day, value: 11, to: Date())!, time: "4:00 PM", roles: ["Setup", "Snack Prep", "Tutoring"], latitude: 29.2152, longitude: -81.0298, createdByName: "Keisha M."),

            // === Community events (spread across Daytona Beach ~2-5 mi WEST) ===
            VolunteerEvent(title: "Second Harvest Mobile Pantry", eventDescription: "Monthly mobile pantry bringing fresh produce and staples to underserved neighborhoods. Help unload the truck, set up tables, and distribute food to families in need.", clubName: "Second Harvest of Volusia", eventDate: cal.date(byAdding: .day, value: 4, to: Date())!, time: "9:00 AM", roles: ["Unloading", "Distribution", "Traffic Control"], latitude: 29.1880, longitude: -81.0520, createdByName: "Second Harvest"),
            VolunteerEvent(title: "Halifax Urban Ministries Soup Kitchen", eventDescription: "Serve hot breakfast to community members experiencing homelessness. Kitchen prep starts at 7 AM, serving begins at 8 AM. No experience needed — training provided on-site.", clubName: "Halifax Urban Ministries", eventDate: cal.date(byAdding: .day, value: 6, to: Date())!, time: "7:00 AM", roles: ["Cooking", "Serving", "Dishwashing"], latitude: 29.2040, longitude: -81.0430, createdByName: "Halifax Ministries"),
            VolunteerEvent(title: "Daytona Community Garden Day", eventDescription: "Get your hands dirty at the community garden! We'll be planting seasonal vegetables, composting, and harvesting produce that goes directly to local food pantries.", clubName: "Daytona Beach Parks & Rec", eventDate: cal.date(byAdding: .day, value: 7, to: Date())!, time: "8:30 AM", roles: ["Planting", "Watering", "Composting", "Harvest"], latitude: 29.2310, longitude: -81.0560, createdByName: "Parks & Rec"),
            VolunteerEvent(title: "Youth Mentorship & Lunch Program", eventDescription: "Mentor local youth while helping prepare and serve a nutritious lunch. Great opportunity for education majors! Activities include homework help, sports, and arts & crafts.", clubName: "Boys & Girls Club of Volusia", eventDate: cal.date(byAdding: .day, value: 10, to: Date())!, time: "12:00 PM", roles: ["Mentoring", "Meal Prep", "Activities"], latitude: 29.2420, longitude: -81.0480, createdByName: "Boys & Girls Club"),
            VolunteerEvent(title: "Free Meal Saturday", eventDescription: "Weekly community meal open to everyone. We serve a full hot meal — soup, entree, sides, and dessert. Volunteers help with setup, serving, and creating a welcoming atmosphere.", clubName: "Daytona Rescue Mission", eventDate: cal.date(byAdding: .day, value: 9, to: Date())!, time: "11:00 AM", roles: ["Setup", "Serving", "Cleanup", "Greeting"], latitude: 29.1950, longitude: -81.0400, createdByName: "Rescue Mission"),
            VolunteerEvent(title: "Senior Grocery Delivery", eventDescription: "Deliver pre-packed grocery bags to homebound seniors across Volusia County. Drivers use their own vehicles — gas reimbursement available. Each route takes about 2 hours.", clubName: "Volusia County Seniors", eventDate: cal.date(byAdding: .day, value: 13, to: Date())!, time: "10:00 AM", roles: ["Driving", "Packing", "Delivery"], latitude: 29.2000, longitude: -81.0580, createdByName: "Volusia Seniors"),
            VolunteerEvent(title: "Neighborhood Fridge Restock", eventDescription: "Help restock and clean community fridges around Daytona. We'll sort donated food, check expiration dates, and make sure fridges are organized and inviting for neighbors.", clubName: "Daytona Community Fridge", eventDate: cal.date(byAdding: .day, value: 14, to: Date())!, time: "3:00 PM", roles: ["Stocking", "Cleaning", "Sorting"], latitude: 29.2250, longitude: -81.0500, createdByName: "Community Fridge")
        ]
        // Pre-sign up for a couple events
        events[0].isSignedUp = true  // Wildcats Meal Share Night
        events[4].isSignedUp = true  // Second Harvest Mobile Pantry
        events.forEach { context.insert($0) }

        try? context.save()
    }

    @MainActor
    static func personalizeData(context: ModelContext, userName: String) {
        let descriptor = FetchDescriptor<FoodItem>()
        guard let items = try? context.fetch(descriptor) else { return }
        for item in items {
            if item.postedByName == "__USER__" {
                item.postedByName = userName
            }
            if item.claimedByName == "__USER__" {
                item.claimedByName = userName
            }
        }
        try? context.save()
    }
}
