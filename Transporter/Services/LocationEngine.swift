import CoreLocation
import Foundation

/// Pure geography: moving a point by a bearing and distance, and formatting.
/// No network, no UI — easy to unit-test.
enum LocationEngine {
    static let earthRadiusMeters = 6_371_000.0

    /// Point reached by moving `distanceMeters` from `start` along `bearingDegrees`
    /// (0 = north, clockwise: 90 = east, 180 = south, 270 = west).
    static func destination(from start: CLLocationCoordinate2D, bearingDegrees: Double, distanceMeters: Double) -> CLLocationCoordinate2D {
        let lat1 = start.latitude * .pi / 180
        let lon1 = start.longitude * .pi / 180
        let bearing = bearingDegrees * .pi / 180
        let d = distanceMeters / earthRadiusMeters
        let lat2 = asin(sin(lat1) * cos(d) + cos(lat1) * sin(d) * cos(bearing))
        let lon2 = lon1 + atan2(sin(bearing) * sin(d) * cos(lat1), cos(d) - sin(lat1) * sin(lat2))
        return CLLocationCoordinate2D(latitude: lat2 * 180 / .pi, longitude: lon2 * 180 / .pi)
    }

    static func distanceMeters(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D) -> Double {
        let locA = CLLocation(latitude: a.latitude, longitude: a.longitude)
        let locB = CLLocation(latitude: b.latitude, longitude: b.longitude)
        return locA.distance(from: locB)
    }

    /// Points along the straight line from `a` to `b`, spaced at most `stepMeters` apart.
    /// Includes `b`. Used to preview a route leg on the map.
    static func interpolatedPoints(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D, stepMeters: Double = 10) -> [CLLocationCoordinate2D] {
        let total = distanceMeters(from: a, to: b)
        guard total > 0 else { return [b] }
        let steps = max(1, Int(ceil(total / stepMeters)))
        return (1...steps).map { i in
            let f = Double(i) / Double(steps)
            return CLLocationCoordinate2D(
                latitude: a.latitude + (b.latitude - a.latitude) * f,
                longitude: a.longitude + (b.longitude - a.longitude) * f
            )
        }
    }

    static func formatted(_ c: CLLocationCoordinate2D) -> String {
        String(format: "%.6f, %.6f", c.latitude, c.longitude)
    }
}

/// Drives joystick movement: while the stick is held, advances the virtual
/// position every half second and posts each step to the desktop.
@MainActor
final class JoystickDriver: ObservableObject {
    @Published private(set) var isActive = false

    private var timer: Timer?
    private var bearingDegrees = 0.0
    private var magnitude = 0.0 // 0...1
    private var speedMps = 1.4
    private weak var state: AppState?

    func start(state: AppState, speedMps: Double) {
        self.state = state
        self.speedMps = speedMps
        isActive = true
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    func update(bearingDegrees: Double, magnitude: Double) {
        self.bearingDegrees = bearingDegrees
        self.magnitude = min(max(magnitude, 0), 1)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isActive = false
    }

    private func tick() {
        guard isActive, magnitude > 0.05,
              let state = state,
              let from = state.virtualPosition ?? state.target else { return }
        let step = speedMps * magnitude * 0.5
        let next = LocationEngine.destination(from: from, bearingDegrees: bearingDegrees, distanceMeters: step)
        state.virtualPosition = next
        guard let client = state.client else { return }
        Task {
            do {
                let s = try await client.teleport(to: next)
                state.applyStatus(s)
            } catch {
                // Keep moving locally; the next tick retries the post.
            }
        }
    }
}
