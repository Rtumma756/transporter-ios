import CoreLocation
import Foundation

/// Errors talking to Transporter Desktop, in plain words for the user.
enum DesktopError: Error, LocalizedError {
    case invalidHost
    case notConnected
    case badResponse
    case serverMessage(String)

    var errorDescription: String? {
        switch self {
        case .invalidHost:
            return "Enter the desktop's address (for example 192.168.1.10)."
        case .notConnected:
            return "Not connected to Transporter Desktop."
        case .badResponse:
            return "The desktop gave an answer the app could not read."
        case .serverMessage(let m):
            return m
        }
    }
}

/// HTTP client for Transporter Desktop on the local network.
/// Protocol: see PROTOCOL.md. All calls are plain JSON over HTTP on the LAN.
struct DesktopClient {
    let baseURL: URL

    init?(host: String, port: Int = 8471) {
        let trimmed = host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: "http://\(trimmed):\(port)") else { return nil }
        baseURL = url
    }

    /// GET /status — is the desktop there, and is it simulating?
    func status() async throws -> DesktopStatus {
        try await get("status")
    }

    /// POST /teleport — move the virtual position to one point, now.
    func teleport(to coordinate: CLLocationCoordinate2D) async throws -> DesktopStatus {
        try await post("teleport", body: ["latitude": coordinate.latitude, "longitude": coordinate.longitude])
    }

    /// POST /route — walk the desktop through a list of points at a speed.
    func startRoute(points: [CLLocationCoordinate2D], speedMps: Double, loop: Bool) async throws -> DesktopStatus {
        let body: [String: Any] = [
            "points": points.map { ["latitude": $0.latitude, "longitude": $0.longitude] },
            "speed_mps": speedMps,
            "loop": loop
        ]
        return try await postJSON("route", body: body)
    }

    /// POST /stop — stop simulating and go back to the real location.
    func stop() async throws -> DesktopStatus {
        try await post("stop", body: [String: String]())
    }

    // MARK: - plumbing

    private func get(_ path: String) async throws -> DesktopStatus {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.timeoutInterval = 5
        let (data, response) = try await URLSession.shared.data(for: request)
        return try decode(data: data, response: response)
    }

    private func post<T: Encodable>(_ path: String, body: T) async throws -> DesktopStatus {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 5
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await URLSession.shared.data(for: request)
        return try decode(data: data, response: response)
    }

    private func postJSON(_ path: String, body: [String: Any]) async throws -> DesktopStatus {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 5
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        return try decode(data: data, response: response)
    }

    private func decode(data: Data, response: URLResponse) throws -> DesktopStatus {
        guard let http = response as? HTTPURLResponse else { throw DesktopError.badResponse }
        if http.statusCode == 200 {
            return try JSONDecoder().decode(DesktopStatus.self, from: data)
        }
        if let err = try? JSONDecoder().decode(ServerError.self, from: data) {
            throw DesktopError.serverMessage(err.error)
        }
        throw DesktopError.badResponse
    }

    private struct ServerError: Decodable {
        let error: String
    }
}
