import SwiftUI

/// Step 1 — find and connect to Transporter Desktop on this Wi-Fi.
/// Bonjour discovery first, manual address as the fallback.
struct StepConnectView: View {
    @EnvironmentObject var state: AppState
    @StateObject private var discovery = DesktopDiscovery()
    @State private var manualHost = ""
    @State private var busy = false
    @State private var errorText = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Step 1 — Connect to Transporter Desktop")
                    .font(.title2).bold()
                Text("Your phone drives the desktop tool over your Wi-Fi. The desktop is the part that moves the phone's GPS.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if state.isConnected {
                    Label("Connected to \(state.desktopHost)", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    if !state.desktopVersion.isEmpty {
                        Text("Desktop version \(state.desktopVersion)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Found on this Wi-Fi")
                    .font(.headline)
                if discovery.found.isEmpty {
                    Text(discovery.isSearching
                        ? "Searching…"
                        : "Nothing found yet. Make sure Transporter Desktop is running on a computer on this Wi-Fi.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(discovery.found) { item in
                    Button {
                        manualHost = item.host
                        connect(to: item.host, port: item.port)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(item.name).bold()
                                Text("\(item.host):\(item.port)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                    }
                    .buttonStyle(.bordered)
                }

                Text("Or type the desktop address")
                    .font(.headline)
                HStack {
                    TextField("192.168.1.10", text: $manualHost)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numbersAndPunctuation)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    Button("Connect") { connect(to: manualHost, port: 8471) }
                        .buttonStyle(.borderedProminent)
                        .disabled(manualHost.trimmingCharacters(in: .whitespaces).isEmpty || busy)
                }

                if busy { ProgressView() }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                        .font(.subheadline)
                }

                Text("Honest limits — this app cannot change the phone's GPS by itself. It only works while Transporter Desktop is running on the same Wi-Fi. On mobile data alone it cannot hold a fake location; that needs MocPOGO's own signed iOS app (Native Mode).")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button("Next: pick a place") {
                    state.step = .pick
                }
                .buttonStyle(.borderedProminent)
                .disabled(!state.isConnected)
            }
            .padding()
        }
        .onAppear {
            discovery.start()
            manualHost = state.desktopHost
        }
        .onDisappear { discovery.stop() }
    }

    private func connect(to host: String, port: Int) {
        let clean = host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        busy = true
        errorText = ""
        Task {
            do {
                guard let client = DesktopClient(host: clean, port: port) else {
                    throw DesktopError.invalidHost
                }
                let status = try await client.status()
                await MainActor.run {
                    state.desktopHost = clean
                    state.desktopPort = port
                    state.isConnected = true
                    state.statusMessage = ""
                    state.applyStatus(status)
                    busy = false
                    state.step = .pick
                }
            } catch {
                await MainActor.run {
                    busy = false
                    state.isConnected = false
                    errorText = friendlyError(error)
                }
            }
        }
    }
}

/// Network errors in plain words.
func friendlyError(_ error: Error) -> String {
    if let e = error as? DesktopError {
        return e.errorDescription ?? "Could not reach the desktop."
    }
    if let urlError = error as? URLError {
        switch urlError.code {
        case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost, .cannotFindHost:
            return "Could not reach the desktop. Check both are on the same Wi-Fi and Transporter Desktop is running."
        default:
            return urlError.localizedDescription
        }
    }
    return error.localizedDescription
}
