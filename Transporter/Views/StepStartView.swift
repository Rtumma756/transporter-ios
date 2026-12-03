import SwiftUI

/// Step 3 — what is happening now, and Stop.
struct StepStartView: View {
    @EnvironmentObject var state: AppState
    @State private var errorText = ""
    @State private var busy = false
    @State private var polling = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Step 3 — Start")
                    .font(.title2).bold()

                if state.isSimulating {
                    Label("Simulating", systemImage: "location.fill")
                        .foregroundStyle(.green)
                } else {
                    Label("Not simulating — showing your real location", systemImage: "location")
                        .foregroundStyle(.secondary)
                }

                if let v = state.virtualPosition {
                    Text("Virtual position: \(LocationEngine.formatted(v))")
                        .font(.subheadline)
                }
                if state.routeActive {
                    Text("Route running — \(state.waypoints.count) stops.")
                        .font(.subheadline)
                }
                if !state.statusMessage.isEmpty {
                    Text(state.statusMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Button("Stop — back to real location") { stopSimulation() }
                        .buttonStyle(.borderedProminent)
                        .disabled(busy || !state.isSimulating)
                    Button("Back to map") { state.step = .pick }
                        .buttonStyle(.bordered)
                }

                if busy { ProgressView() }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                        .font(.subheadline)
                }

                Text("The fake location is held by Transporter Desktop on your Wi-Fi. If the phone leaves that Wi-Fi, the desktop can no longer reach it. Restarting the phone returns to your real location.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .task { await pollStatus() }
    }

    /// Asks the desktop for its status every 2 seconds while this screen is open,
    /// so the position and the simulating flag stay fresh.
    private func pollStatus() async {
        guard !polling else { return }
        polling = true
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard let client = state.client else { break }
            do {
                let status = try await client.status()
                await MainActor.run { state.applyStatus(status) }
            } catch {
                // Keep showing the last known state; the next poll retries.
            }
        }
        polling = false
    }

    private func stopSimulation() {
        guard let client = state.client else {
            errorText = "Not connected to the desktop."
            return
        }
        busy = true
        errorText = ""
        Task {
            do {
                let status = try await client.stop()
                await MainActor.run {
                    state.applyStatus(status)
                    state.routeActive = false
                    state.statusMessage = "Stopped — back to your real location."
                    busy = false
                }
            } catch {
                await MainActor.run {
                    busy = false
                    errorText = friendlyError(error)
                }
            }
        }
    }
}
