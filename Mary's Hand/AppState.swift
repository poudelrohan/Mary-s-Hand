import SwiftUI
import MapKit
import Combine
import CoreLocation

// MARK: - Gamification Level
struct UserLevel {
    let name: String
    let icon: String
    let minXP: Int
    let color: Color
}

// MARK: - Static Model (not persisted, just reference data)
struct FoodBank: Identifiable {
    let id = UUID()
    let name: String
    let coordinate: CLLocationCoordinate2D
    let status: String
    let phone: String
}

class AppState: ObservableObject {
    // MARK: - User Profile (persisted via @AppStorage)
    @AppStorage("userName") var userName: String = ""
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false

    // MARK: - Gamification
    @AppStorage("userXP") var userXP: Int = 85

    static let levels: [UserLevel] = [
        UserLevel(name: "Seedling", icon: "leaf.fill", minXP: 0, color: .green),
        UserLevel(name: "Helper", icon: "hand.raised.fill", minXP: 50, color: .blue),
        UserLevel(name: "Guardian", icon: "shield.fill", minXP: 150, color: .purple),
        UserLevel(name: "Champion", icon: "star.fill", minXP: 300, color: .orange),
        UserLevel(name: "Beacon", icon: "light.beacon.max.fill", minXP: 500, color: .sunGold),
    ]

    var currentLevel: UserLevel {
        Self.levels.last(where: { userXP >= $0.minXP }) ?? Self.levels[0]
    }

    var nextLevel: UserLevel? {
        if let idx = Self.levels.firstIndex(where: { $0.minXP > userXP }) {
            return Self.levels[idx]
        }
        return nil
    }

    var levelProgress: Double {
        let current = currentLevel.minXP
        guard let next = nextLevel else { return 1.0 }
        return Double(userXP - current) / Double(next.minXP - current)
    }

    func addXP(_ amount: Int) {
        userXP += amount
    }

    // MARK: - Theme Preferences
    @AppStorage("themeMode") var themeMode: String = "dark"       // "system", "light", "dark"
    @AppStorage("fontChoice") var fontChoice: String = "system"   // "system", "rounded", "dyslexic"

    var resolvedColorScheme: ColorScheme? {
        switch themeMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil // system
        }
    }

    var fontDesign: Font.Design {
        switch fontChoice {
        case "rounded": return .rounded
        default: return .default
        }
    }

    var isDyslexicFont: Bool {
        fontChoice == "dyslexic"
    }

    var userInitials: String {
        let parts = userName.split(separator: " ")
        if parts.count >= 2 {
            return String(parts[0].prefix(1) + parts[1].prefix(1)).uppercased()
        } else if let first = parts.first {
            return String(first.prefix(2)).uppercased()
        }
        return "ME"
    }

    // MARK: - UI State
    @Published var selectedTab: Int = 0

    // MARK: - Static Food Banks (reference data, not user-generated)
    let foodBanks: [FoodBank] = [
        FoodBank(name: "BCU Campus Food Pantry", coordinate: CLLocationCoordinate2D(latitude: 29.2148, longitude: -81.0301), status: "Open Now", phone: "3864812000"),
        FoodBank(name: "Halifax Urban Ministries", coordinate: CLLocationCoordinate2D(latitude: 29.2085, longitude: -81.0230), status: "Open Now", phone: "3862521776"),
        FoodBank(name: "Second Harvest Food Bank of Volusia", coordinate: CLLocationCoordinate2D(latitude: 29.1955, longitude: -81.0410), status: "Open Now", phone: "3862580207"),
        FoodBank(name: "Daytona Rescue Mission", coordinate: CLLocationCoordinate2D(latitude: 29.2110, longitude: -81.0195), status: "Open Now", phone: "3862556006"),
        FoodBank(name: "Salvation Army Daytona Beach", coordinate: CLLocationCoordinate2D(latitude: 29.2030, longitude: -81.0260), status: "Appt Only", phone: "3862525411"),
        FoodBank(name: "Volusia County Family Assistance", coordinate: CLLocationCoordinate2D(latitude: 29.2210, longitude: -81.0380), status: "Appt Only", phone: "3867363610")
    ]

    // MARK: - Distance Helper
    static func distanceString(from userLocation: CLLocationCoordinate2D?, to coordinate: CLLocationCoordinate2D?) -> String {
        guard let user = userLocation, let dest = coordinate else { return "Nearby" }
        let from = CLLocation(latitude: user.latitude, longitude: user.longitude)
        let to = CLLocation(latitude: dest.latitude, longitude: dest.longitude)
        let meters = from.distance(from: to)
        let miles = meters / 1609.34
        if miles < 0.1 { return "< 0.1 mi" }
        return String(format: "%.1f mi", miles)
    }
}
