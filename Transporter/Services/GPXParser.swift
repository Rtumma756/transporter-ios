import CoreLocation
import Foundation

/// Minimal GPX reader: pulls lat/lon out of <trkpt>, <rtept> and <wpt> elements.
/// Namespace-agnostic — element names are matched, prefixes ignored.
final class GPXParser: NSObject, XMLParserDelegate {
    private var points: [CLLocationCoordinate2D] = []

    static func parse(data: Data) -> [CLLocationCoordinate2D] {
        let parser = GPXParser()
        let xml = XMLParser(data: data)
        xml.delegate = parser
        xml.parse()
        return parser.points
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        guard elementName == "trkpt" || elementName == "rtept" || elementName == "wpt" else { return }
        if let lat = attributeDict["lat"], let lon = attributeDict["lon"],
           let latitude = Double(lat), let longitude = Double(lon),
           (-90...90).contains(latitude), (-180...180).contains(longitude) {
            points.append(CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
        }
    }
}
