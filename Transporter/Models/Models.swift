import CoreLocation
import Foundation

/// The three steps of the app. The user moves through them in order.
enum Step: Int, CaseIterable {
    case connect = 1, pick, start

    var title: String {
        switch self {
        case .connect: return "Connect"
        case .pick: return "Pick a place"
        case .start: return "Start"
        }
    }
}

/// A latitude/longitude pair, codable so it can go over the wire to the desktop.
struct LatLon: Codable, Equatable {
    var latitude: Double
    var longitude: Double

    var cl: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    init(_ c: CLLocationCoordinate2D) {
        latitude = c.latitude
        longitude = c.longitude
    }
}

/// Movement speeds for the joystick and routes.
enum TravelSpeed: String, CaseIterable, Identifiable {
    case walk, bike, drive

    var id: String { rawValue }

    var label: String {
        switch self {
        case .walk: return "Walk"
        case .bike: return "Bike"
        case .drive: return "Drive"
        }
    }

    var metresPerSecond: Double {
        switch self {
        case .walk: return 1.4
        case .bike: return 5.5
        case .drive: return 13.9
        }
    }

    var kmh: String {
        switch self {
        case .walk: return "5 km/h"
        case .bike: return "20 km/h"
        case .drive: return "50 km/h"
        }
    }
}

/// A named place saved on this phone (stored in UserDefaults, never uploaded).
struct SavedSpot: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double

    init(id: UUID = UUID(), name: String, coordinate: CLLocationCoordinate2D) {
        self.id = id
        self.name = name
        latitude = coordinate.latitude
        longitude = coordinate.longitude
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// What the desktop reports about itself. See PROTOCOL.md.
struct DesktopStatus: Decodable {
    let status: String
    let app: String?
    let version: String?
    let simulating: Bool
    let current: LatLon?
}

/// Shared state for the whole app.
final class AppState: ObservableObject {
    @Published var step: Step = .connect
    @Published var desktopHost: String = ""
    @Published var desktopPort: Int = 8471
    @Published var isConnected: Bool = false
    @Published var desktopVersion: String = ""
    @Published var isSimulating: Bool = false
    @Published var virtualPosition: CLLocationCoordinate2D?
    @Published var target: CLLocationCoordinate2D?
    @Published var waypoints: [CLLocationCoordinate2D] = []
    @Published var routeActive: Bool = false
    @Published var statusMessage: String = ""
    @Published var savedSpots: [SavedSpot] = []
    @Published var selectedSpeed: TravelSpeed = .walk

    var client: DesktopClient? {
        guard !desktopHost.isEmpty else { return nil }
        return DesktopClient(host: desktopHost, port: desktopPort)
    }

    func applyStatus(_ s: DesktopStatus) {
        isSimulating = s.simulating
        desktopVersion = s.version ?? ""
        if let c = s.current {
            virtualPosition = c.cl
        }
    }
}
