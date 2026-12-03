import Foundation

/// A Transporter Desktop found on this Wi-Fi via Bonjour.
struct DiscoveredDesktop: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let host: String
    let port: Int
}

/// Finds Transporter Desktop on the local network with Bonjour
/// (service type `_transporter._tcp`, see PROTOCOL.md).
/// The desktop must be running and advertising; manual entry is the fallback.
final class DesktopDiscovery: NSObject, ObservableObject {
    @Published var found: [DiscoveredDesktop] = []
    @Published var isSearching = false

    private let browser = NetServiceBrowser()
    private var resolving = [NetService]()

    override init() {
        super.init()
        browser.delegate = self
    }

    func start() {
        found = []
        isSearching = true
        browser.searchForServices(ofType: "_transporter._tcp.", inDomain: "local.")
    }

    func stop() {
        browser.stop()
        isSearching = false
        resolving.removeAll()
    }
}

extension DesktopDiscovery: NetServiceBrowserDelegate {
    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        service.delegate = self
        resolving.append(service)
        service.resolve(withTimeout: 5.0)
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        found.removeAll { $0.name == service.name }
        resolving.removeAll { $0 == service }
    }
}

extension DesktopDiscovery: NetServiceDelegate {
    func netServiceDidResolveAddress(_ sender: NetService) {
        guard let host = sender.hostName, sender.port > 0 else { return }
        let item = DiscoveredDesktop(name: sender.name, host: host, port: sender.port)
        if !found.contains(item) {
            found.append(item)
        }
        resolving.removeAll { $0 == sender }
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {
        resolving.removeAll { $0 == sender }
    }
}
