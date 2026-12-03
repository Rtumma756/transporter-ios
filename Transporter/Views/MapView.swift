import MapKit
import SwiftUI

/// MapKit map: shows the real location (blue dot), the virtual position
/// (green pin), the target pin (red), waypoint pins and the route line.
/// Long-press the map to drop the target pin.
struct MapView: UIViewRepresentable {
    @Binding var region: MKCoordinateRegion
    var virtualPosition: CLLocationCoordinate2D?
    var target: CLLocationCoordinate2D?
    var waypoints: [CLLocationCoordinate2D]
    var showsUserLocation: Bool
    var onLongPress: (CLLocationCoordinate2D) -> Void

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsUserLocation = showsUserLocation
        map.showsCompass = true
        let press = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.longPressed(_:)))
        press.minimumPressDuration = 0.5
        map.addGestureRecognizer(press)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        // Only move the camera when the target centre actually changed,
        // so the user's own panning is never fought.
        if map.region.center.latitude != region.center.latitude
            || map.region.center.longitude != region.center.longitude {
            map.setRegion(region, animated: true)
        }
        map.removeAnnotations(map.annotations)
        map.removeOverlays(map.overlays)

        if let v = virtualPosition {
            let pin = MKPointAnnotation()
            pin.coordinate = v
            pin.title = "Virtual position"
            map.addAnnotation(pin)
        }
        if let t = target {
            let pin = MKPointAnnotation()
            pin.coordinate = t
            pin.title = "Target"
            map.addAnnotation(pin)
        }
        for (i, w) in waypoints.enumerated() {
            let pin = MKPointAnnotation()
            pin.coordinate = w
            pin.title = "Stop \(i + 1)"
            map.addAnnotation(pin)
        }

        let linePoints = ([virtualPosition, target].compactMap { $0 } + waypoints)
        if linePoints.count > 1 {
            map.addOverlay(MKPolyline(coordinates: linePoints, count: linePoints.count))
        }
        context.coordinator.onLongPress = onLongPress
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var onLongPress: ((CLLocationCoordinate2D) -> Void)?

        @objc func longPressed(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began,
                  let map = gesture.view as? MKMapView else { return }
            let point = gesture.location(in: map)
            let coordinate = map.convert(point, toCoordinateFrom: map)
            onLongPress?(coordinate)
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let line = overlay as? MKPolyline {
                let r = MKPolylineRenderer(polyline: line)
                r.strokeColor = .systemBlue
                r.lineWidth = 3
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard !(annotation is MKUserLocation) else { return nil }
            let id = "transporter-pin"
            var view = mapView.dequeueReusableAnnotationView(withIdentifier: id) as? MKMarkerAnnotationView
            if view == nil {
                view = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: id)
                view?.canShowCallout = true
            } else {
                view?.annotation = annotation
            }
            if annotation.title == "Virtual position" {
                view?.markerTintColor = .systemGreen
                view?.glyphText = "●"
            } else if annotation.title == "Target" {
                view?.markerTintColor = .systemRed
                view?.glyphText = "◎"
            } else {
                view?.markerTintColor = .systemBlue
            }
            return view
        }
    }
}
