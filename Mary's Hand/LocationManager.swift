import SwiftUI
import MapKit
import CoreLocation
import Combine

// MARK: - Constants
enum AppLocation {
    static let bcuCenter = CLLocationCoordinate2D(latitude: 29.21460608911096, longitude: -81.03034103537544)
    static let defaultSpan = MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)

    static var bcuRegion: MKCoordinateRegion {
        MKCoordinateRegion(center: bcuCenter, span: defaultSpan)
    }
}

// MARK: - LocationManager

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {

    static let shared = LocationManager()

    @Published var userLocation: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        authorizationStatus = manager.authorizationStatus

        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        default:
            break
        }
    }

    /// Best available location or BCU fallback
    var effectiveLocation: CLLocationCoordinate2D {
        userLocation ?? AppLocation.bcuCenter
    }

    // MARK: CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        DispatchQueue.main.async {
            self.userLocation = location.coordinate
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async {
            self.authorizationStatus = manager.authorizationStatus
        }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("LocationManager error: \(error.localizedDescription)")
    }
}

// MARK: - LocationPickerMapView

struct LocationPickerMapView: View {

    @Binding var coordinate: CLLocationCoordinate2D?

    @StateObject private var locationManager = LocationManager.shared
    @State private var position: MapCameraPosition
    @State private var hasConfirmed = false

    private static let pickerSpan = MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)

    init(coordinate: Binding<CLLocationCoordinate2D?>) {
        self._coordinate = coordinate
        let center = coordinate.wrappedValue ?? AppLocation.bcuCenter
        self._position = State(initialValue: .region(
            MKCoordinateRegion(center: center, span: Self.pickerSpan)
        ))
    }

    var body: some View {
        VStack(spacing: 10) {
            // Map with centered pin
            ZStack {
                Map(position: $position) {
                    UserAnnotation()
                }
                .mapStyle(.standard)
                .frame(height: 200)
                .onAppear {
                    // Auto-zoom to user's location so they don't have to tap "My Location"
                    if let loc = locationManager.userLocation {
                        coordinate = loc
                        position = .region(MKCoordinateRegion(center: loc, span: Self.pickerSpan))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 15))
                .overlay(
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(Color.borderSubtle, lineWidth: 1)
                )
                .onMapCameraChange(frequency: .continuous) { context in
                    coordinate = context.camera.centerCoordinate
                    hasConfirmed = false
                }

                // Pin always at center
                Image(systemName: "mappin")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.blue)
                    .shadow(color: .black.opacity(0.3), radius: 3)
                    .offset(y: -15) // Offset so pin tip is at center
            }

            // Status + Buttons
            if hasConfirmed {
                // Confirmed state
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Location set")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    Button("Change") {
                        hasConfirmed = false
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.sunGold)
                }
                .padding(.horizontal, 4)
            } else {
                // Action buttons
                HStack(spacing: 10) {
                    // Use My Location
                    Button {
                        let loc = locationManager.effectiveLocation
                        coordinate = loc
                        withAnimation {
                            position = .camera(MapCamera(centerCoordinate: loc, distance: 800))
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "location.fill")
                                .font(.caption)
                            Text("My Location")
                                .font(.caption.weight(.medium))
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
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.textPrimary)

                    // Confirm Pin
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            hasConfirmed = true
                        }
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark")
                                .font(.caption.weight(.bold))
                            Text("Set Pin")
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.bcuMaroon.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.bcuMaroon, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                }
            }

            Text("Drag the map to move the pin")
                .font(.caption2)
                .foregroundStyle(Color.textTertiary)
        }
        .padding(12)
        .glassContainer(cornerRadius: 16)
    }
}

// MARK: - Preview

#Preview {
    LocationPickerMapView(coordinate: .constant(nil))
        .padding()
}
