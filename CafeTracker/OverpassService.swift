import Foundation
import CoreLocation
import MapKit

// DiscoveredCafe — result from Apple Maps local search (MKLocalSearch)
// Free forever, no API key, works for unlimited users
struct DiscoveredCafeResult {
    let uid: Int64
    let name: String
    let latitude: Double
    let longitude: Double
    let address: String
    let phone: String
    let website: String
}

enum CafeSearchService {
    static func nearby(
        lat: Double, lon: Double,
        radiusMeters: Int,
        completion: @escaping ([DiscoveredCafeResult]?, String?) -> Void
    ) {
        let center = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        let diameter = Double(radiusMeters) * 2

        // Run two searches and merge: "cafe" + "coffee" for full coverage
        var allItems: [MKMapItem] = []
        let group = DispatchGroup()

        for query in ["cafe", "coffee"] {
            group.enter()
            let req = MKLocalSearch.Request()
            req.naturalLanguageQuery = query
            req.resultTypes = .pointOfInterest
            req.region = MKCoordinateRegion(
                center: center,
                latitudinalMeters: diameter,
                longitudinalMeters: diameter
            )
            MKLocalSearch(request: req).start { resp, _ in
                if let items = resp?.mapItems { allItems.append(contentsOf: items) }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            // Deduplicate by name+coordinate
            var seen = Set<String>()
            let cafes: [DiscoveredCafeResult] = allItems.compactMap { item in
                guard let name = item.name, !name.isEmpty else { return nil }
                let key = "\(name)_\(String(format:"%.4f", item.placemark.coordinate.latitude))"
                guard seen.insert(key).inserted else { return nil }
                let p = item.placemark
                let parts = [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.filter { !$0.isEmpty }
                var addr = parts.joined(separator: " ")
                if let city = p.locality, !city.isEmpty {
                    addr = addr.isEmpty ? city : "\(addr), \(city)"
                }
                let uid = Int64(abs(key.hashValue))
                return DiscoveredCafeResult(
                    uid: uid,
                    name: name,
                    latitude: p.coordinate.latitude,
                    longitude: p.coordinate.longitude,
                    address: addr,
                    phone: item.phoneNumber ?? "",
                    website: item.url?.absoluteString ?? ""
                )
            }
            .sorted { $0.name < $1.name }

            if cafes.isEmpty {
                completion(nil, "No cafes found. Try a larger radius.")
            } else {
                completion(cafes, nil)
            }
        }
    }
}

// MARK: - Location helper

class LocationFetcher: NSObject, CLLocationManagerDelegate, ObservableObject {
    @Published var location: CLLocationCoordinate2D? = nil
    @Published var status: String = "Finding your location..."
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            status = "Location denied — using Toronto downtown."
            location = CLLocationCoordinate2D(latitude: 43.6532, longitude: -79.3832)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        location = locs.last?.coordinate
        status = "Got your location"
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        status = "Location unavailable — using Toronto downtown."
        location = CLLocationCoordinate2D(latitude: 43.6532, longitude: -79.3832)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            status = "Location denied — using Toronto downtown."
            location = CLLocationCoordinate2D(latitude: 43.6532, longitude: -79.3832)
        default: break
        }
    }
}
