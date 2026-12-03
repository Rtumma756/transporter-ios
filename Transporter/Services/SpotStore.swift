import Foundation

/// Saved spots live in UserDefaults on this phone only. Nothing is uploaded.
final class SpotStore {
    private static let key = "transporter.savedSpots"

    static func load() -> [SavedSpot] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let spots = try? JSONDecoder().decode([SavedSpot].self, from: data) else {
            return []
        }
        return spots
    }

    static func save(_ spots: [SavedSpot]) {
        if let data = try? JSONEncoder().encode(spots) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
