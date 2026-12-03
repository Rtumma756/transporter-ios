import MapKit
import SwiftUI
import UniformTypeIdentifiers

/// Step 2 — the map. Search, type coordinates, long-press to drop a pin,
/// teleport, drive with the joystick, build a multi-stop route, import GPX.
struct StepPickView: View {
    @EnvironmentObject var state: AppState
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 43.6532, longitude: -79.3832),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
    @State private var searchText = ""
    @State private var latText = ""
    @State private var lonText = ""
    @State private var loopRoute = false
    @State private var showImporter = false
    @State private var errorText = ""
    @State private var busy = false
    @StateObject private var joystick = JoystickDriver()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Step 2 — Pick a place")
                    .font(.title2).bold()

                MapView(
                    region: $region,
                    virtualPosition: state.virtualPosition,
                    target: state.target,
                    waypoints: state.waypoints,
                    showsUserLocation: true
                ) { coordinate in
                    state.target = coordinate
                    latText = String(format: "%.6f", coordinate.latitude)
                    lonText = String(format: "%.6f", coordinate.longitude)
                }
                .frame(height: 320)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                Text("Long-press the map to drop a pin, or search below.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack {
                    TextField("Search a place or address", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                    Button("Search") { searchPlace() }
                        .buttonStyle(.bordered)
                }

                HStack {
                    TextField("Latitude", text: $latText)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numbersAndPunctuation)
                    TextField("Longitude", text: $lonText)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numbersAndPunctuation)
                    Button("Go") { goToTypedCoordinate() }
                        .buttonStyle(.bordered)
                }

                if let t = state.target {
                    Text("Target: \(LocationEngine.formatted(t))")
                        .font(.subheadline)
                    HStack {
                        Button("Teleport here") { teleport(to: t) }
                            .buttonStyle(.borderedProminent)
                            .disabled(busy)
                        Button("Add as stop") {
                            state.waypoints.append(t)
                        }
                        .buttonStyle(.bordered)
                        Button("Save spot") { saveSpot(at: t) }
                            .buttonStyle(.bordered)
                    }
                }

                Text("Move with the joystick")
                    .font(.headline)
                HStack(alignment: .top) {
                    JoystickView(
                        onMove: { bearing, magnitude in
                            if !joystick.isActive {
                                joystick.start(state: state, speedMps: state.selectedSpeed.metresPerSecond)
                            }
                            joystick.update(bearingDegrees: bearing, magnitude: magnitude)
                        },
                        onEnd: { joystick.stop() }
                    )
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Speed", selection: $state.selectedSpeed) {
                            ForEach(TravelSpeed.allCases) { speed in
                                Text("\(speed.label) (\(speed.kmh))").tag(speed)
                            }
                        }
                        .pickerStyle(.segmented)
                        Text(joystick.isActive
                            ? "Moving at \(state.selectedSpeed.label) speed — release the stick to stop."
                            : "Hold the stick to walk the virtual position at \(state.selectedSpeed.label) speed.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Route — stops")
                    .font(.headline)
                if state.waypoints.isEmpty {
                    Text("No stops yet. Add the target as a stop, or import a GPX file.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(state.waypoints.enumerated()), id: \.offset) { i, w in
                        HStack {
                            Text("Stop \(i + 1): \(LocationEngine.formatted(w))")
                            Spacer()
                            Button("Remove") { state.waypoints.remove(at: i) }
                        }
                        .font(.subheadline)
                    }
                    Toggle("Loop the route", isOn: $loopRoute)
                    HStack {
                        Button("Start route") { startRoute() }
                            .buttonStyle(.borderedProminent)
                            .disabled(busy || state.waypoints.count < 2)
                        Button("Clear stops") { state.waypoints.removeAll() }
                            .buttonStyle(.bordered)
                    }
                    Text("A route needs at least 2 stops.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Button("Import GPX") { showImporter = true }
                        .buttonStyle(.bordered)
                    Button("Copy coordinates") {
                        if let t = state.target {
                            UIPasteboard.general.string = LocationEngine.formatted(t)
                        }
                    }
                    .buttonStyle(.bordered)
                    .disabled(state.target == nil)
                }

                if !state.savedSpots.isEmpty {
                    Text("Saved spots")
                        .font(.headline)
                    ForEach(state.savedSpots) { spot in
                        Button {
                            state.target = spot.coordinate
                            centreMap(on: spot.coordinate)
                        } label: {
                            HStack {
                                Text(spot.name)
                                Spacer()
                                Text(LocationEngine.formatted(spot.coordinate))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                if busy { ProgressView() }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                        .font(.subheadline)
                }

                Button("Next: start") { state.step = .start }
                    .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [UTType(filenameExtension: "gpx") ?? .xml]) { result in
            importGPX(result)
        }
        .onAppear {
            state.savedSpots = SpotStore.load()
            if let v = state.virtualPosition {
                centreMap(on: v)
            }
        }
    }

    // MARK: - helpers

    private func centreMap(on c: CLLocationCoordinate2D) {
        region = MKCoordinateRegion(center: c, span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02))
    }

    private func searchPlace() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = region
        MKLocalSearch(request: request).start { response, _ in
            if let item = response?.mapItems.first {
                let c = item.placemark.coordinate
                state.target = c
                latText = String(format: "%.6f", c.latitude)
                lonText = String(format: "%.6f", c.longitude)
                centreMap(on: c)
                errorText = ""
            } else {
                errorText = "No place found for “\(query)”."
            }
        }
    }

    private func goToTypedCoordinate() {
        guard let lat = Double(latText), let lon = Double(lonText),
              (-90...90).contains(lat), (-180...180).contains(lon) else {
            errorText = "Enter a valid latitude (-90…90) and longitude (-180…180)."
            return
        }
        let c = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        state.target = c
        centreMap(on: c)
        errorText = ""
    }

    private func teleport(to coordinate: CLLocationCoordinate2D) {
        guard let client = state.client else {
            errorText = "Not connected to the desktop."
            return
        }
        busy = true
        errorText = ""
        Task {
            do {
                let status = try await client.teleport(to: coordinate)
                await MainActor.run {
                    state.applyStatus(status)
                    state.virtualPosition = coordinate
                    state.statusMessage = "Teleported to \(LocationEngine.formatted(coordinate))."
                    state.step = .start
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

    private func startRoute() {
        guard let client = state.client else {
            errorText = "Not connected to the desktop."
            return
        }
        let points = state.waypoints
        guard points.count >= 2 else { return }
        busy = true
        errorText = ""
        Task {
            do {
                let status = try await client.startRoute(
                    points: points,
                    speedMps: state.selectedSpeed.metresPerSecond,
                    loop: loopRoute
                )
                await MainActor.run {
                    state.applyStatus(status)
                    state.routeActive = true
                    state.statusMessage = "Route started — \(points.count) stops at \(state.selectedSpeed.label) speed."
                    state.step = .start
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

    private func saveSpot(at coordinate: CLLocationCoordinate2D) {
        let name = "Spot \(state.savedSpots.count + 1)"
        var spots = state.savedSpots
        spots.append(SavedSpot(name: name, coordinate: coordinate))
        state.savedSpots = spots
        SpotStore.save(spots)
    }

    private func importGPX(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            guard url.startAccessingSecurityScopedResource() else { return }
            defer { url.stopAccessingSecurityScopedResource() }
            let data = try Data(contentsOf: url)
            let points = GPXParser.parse(data: data)
            if points.isEmpty {
                errorText = "That GPX file has no track, route or waypoint points."
            } else {
                state.waypoints = points
                if let first = points.first {
                    centreMap(on: first)
                }
                errorText = ""
            }
        } catch {
            errorText = "Could not read that file: \(error.localizedDescription)"
        }
    }
}
