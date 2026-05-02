import SwiftUI
import MapKit
import CoreLocation

// MARK: - Main Map Tab

struct CafeMapView: View {
    @EnvironmentObject var store: CafeStore
    @State private var selectedCafe: Cafe?
    @State private var selectedVibe: String? = nil
    @State private var locateMeID: Int = 0

    private let vibes: [(name: String, icon: String, tags: [String])] = [
        ("Study",    "book.fill",    ["WiFi", "Good for work", "Laptop friendly", "Quiet"]),
        ("Date",     "heart.fill",   ["Cozy", "Instagrammable", "Natural light", "Outdoor seating"]),
        ("Outdoor",  "leaf.fill",    ["Outdoor seating", "Dog friendly"]),
        ("Aesthetic","sparkles",     ["Instagrammable", "Natural light", "Cozy"]),
    ]

    var cafesOnMap: [Cafe] {
        let withCoords = store.cafes.filter { $0.latitude != nil && $0.longitude != nil }
        guard let vibe = selectedVibe,
              let vibeTags = vibes.first(where: { $0.name == vibe })?.tags else { return withCoords }
        return withCoords.filter { cafe in cafe.tags.contains { vibeTags.contains($0) } }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TrafficMapView(cafes: cafesOnMap, selectedCafe: $selectedCafe, locateMeID: $locateMeID)
                .ignoresSafeArea(edges: .bottom)

            // Vibe filter chips — top
            VStack(spacing: 0) {
                vibeFilterBar
                    .padding(.top, 10)
                Spacer()
            }

            // Locate me button — bottom right above card
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        locateMeID += 1
                    } label: {
                        Image(systemName: "location.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial)
                            .environment(\.colorScheme, .dark)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.4), radius: 6)
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, selectedCafe != nil ? 180 : 110)
                }
            }

            // Selected cafe card — bottom
            if let cafe = selectedCafe {
                NavigationLink(destination: CafeDetailView(cafe: cafe)) {
                    CafeMapCard(cafe: cafe)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 100)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationTitle("Map")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if selectedCafe != nil {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear") { withAnimation { selectedCafe = nil } }
                        .foregroundColor(.orange)
                }
            }
        }
    }

    // MARK: - Vibe filter bar

    private var vibeFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                vibeChip(name: "All", icon: "map.fill", selected: selectedVibe == nil) {
                    withAnimation { selectedVibe = nil }
                }
                ForEach(vibes, id: \.name) { vibe in
                    vibeChip(name: vibe.name, icon: vibe.icon, selected: selectedVibe == vibe.name) {
                        withAnimation { selectedVibe = selectedVibe == vibe.name ? nil : vibe.name }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
        }
    }

    private func vibeChip(name: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(name, systemImage: icon)
                .font(.caption.weight(selected ? .semibold : .regular))
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(selected ? Color.orange : Color(white: 0.15).opacity(0.95))
                .foregroundColor(selected ? .black : .white)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.35), radius: 4)
        }
    }
}

// MARK: - UIViewRepresentable

struct TrafficMapView: UIViewRepresentable {
    let cafes: [Cafe]
    @Binding var selectedCafe: Cafe?
    @Binding var locateMeID: Int

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.showsTraffic = false
        map.showsUserLocation = true
        map.overrideUserInterfaceStyle = .dark
        map.delegate = context.coordinator
        map.setRegion(MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 43.720, longitude: -79.390),
            span: MKCoordinateSpan(latitudeDelta: 0.44, longitudeDelta: 0.38)
        ), animated: false)
        map.register(MKMarkerAnnotationView.self,
                     forAnnotationViewWithReuseIdentifier: MKMapViewDefaultAnnotationViewReuseIdentifier)
        context.coordinator.mapView = map
        context.coordinator.locationManager.requestWhenInUseAuthorization()
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.parent = self
        syncAnnotations(on: map)
        syncSelection(on: map)
        if context.coordinator.lastLocateMeID != locateMeID {
            context.coordinator.lastLocateMeID = locateMeID
            if let loc = map.userLocation.location {
                map.setRegion(MKCoordinateRegion(
                    center: loc.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
                ), animated: true)
            }
        }
    }

    private func syncAnnotations(on map: MKMapView) {
        let existingIds = Set(map.annotations.compactMap { ($0 as? CafeAnnotation)?.cafe.id })
        let neededIds   = Set(cafes.map { $0.id })
        guard existingIds != neededIds else { return }
        map.removeAnnotations(map.annotations.filter { $0 is CafeAnnotation })
        let pins = cafes.compactMap { cafe -> CafeAnnotation? in
            guard let lat = cafe.latitude, let lon = cafe.longitude else { return nil }
            return CafeAnnotation(cafe: cafe, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon))
        }
        map.addAnnotations(pins)
    }

    private func syncSelection(on map: MKMapView) {
        for ann in map.annotations {
            guard let pin = ann as? CafeAnnotation,
                  let view = map.view(for: ann) as? MKMarkerAnnotationView else { continue }
            UIView.animate(withDuration: 0.2) {
                view.transform = selectedCafe?.id == pin.cafe.id
                    ? CGAffineTransform(scaleX: 1.3, y: 1.3) : .identity
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    // MARK: Coordinator

    class Coordinator: NSObject, MKMapViewDelegate, CLLocationManagerDelegate {
        var parent: TrafficMapView
        var mapView: MKMapView?
        var lastLocateMeID: Int = 0
        let locationManager = CLLocationManager()

        init(_ parent: TrafficMapView) {
            self.parent = parent
            super.init()
            locationManager.delegate = self
        }

        func mapView(_ map: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let pin = annotation as? CafeAnnotation else { return nil }
            let cafe = pin.cafe
            let marker = map.dequeueReusableAnnotationView(
                withIdentifier: MKMapViewDefaultAnnotationViewReuseIdentifier,
                for: annotation) as! MKMarkerAnnotationView

            marker.canShowCallout  = false
            marker.displayPriority = .required
            marker.animatesWhenAdded = true

            let isOpen = cafe.isOpenNow
            if isOpen == false {
                // Closed — dim gray
                marker.markerTintColor = UIColor(white: 0.3, alpha: 1)
                marker.glyphImage = UIImage(systemName: "xmark")
            } else {
                // Open or unknown — color by busyness
                let busy = cafe.currentBusyness
                marker.markerTintColor = busy < 0.25 ? .systemGreen
                    : busy < 0.55 ? .systemYellow
                    : busy < 0.80 ? .systemOrange
                    : .systemRed
                marker.glyphImage = UIImage(systemName: "cup.and.saucer.fill")
            }
            return marker
        }

        func mapView(_ map: MKMapView, didSelect view: MKAnnotationView) {
            guard let pin = view.annotation as? CafeAnnotation else { return }
            DispatchQueue.main.async { self.parent.selectedCafe = pin.cafe }
            UIView.animate(withDuration: 0.2) {
                view.transform = CGAffineTransform(scaleX: 1.3, y: 1.3)
            }
        }

        func mapView(_ map: MKMapView, didDeselect view: MKAnnotationView) {
            UIView.animate(withDuration: 0.2) { view.transform = .identity }
        }
    }
}

// MARK: - Annotation model

class CafeAnnotation: NSObject, MKAnnotation {
    let cafe: Cafe
    let coordinate: CLLocationCoordinate2D
    var title: String? { cafe.name }

    init(cafe: Cafe, coordinate: CLLocationCoordinate2D) {
        self.cafe = cafe
        self.coordinate = coordinate
    }
}

// MARK: - Bottom card

struct CafeMapCard: View {
    let cafe: Cafe

    private var busyInfo: (label: String, color: Color) {
        let b = cafe.currentBusyness
        switch b {
        case 0..<0.25:  return ("Quiet", .green)
        case 0.25..<0.55: return ("Moderate", .yellow)
        case 0.55..<0.80: return ("Busy", .orange)
        default:        return ("Very Busy", .red)
        }
    }

    private var openStatus: (text: String, color: Color)? {
        guard let open = cafe.isOpenNow else { return nil }
        return open ? ("Open", .green) : ("Closed", .red)
    }

    var body: some View {
        HStack(spacing: 14) {
            // Pin icon colored by busyness / open status
            ZStack {
                Circle()
                    .fill((cafe.isOpenNow == false ? Color.gray : busyInfo.color).opacity(0.2))
                    .frame(width: 52, height: 52)
                Circle()
                    .strokeBorder(cafe.isOpenNow == false ? Color.gray : busyInfo.color, lineWidth: 2)
                    .frame(width: 52, height: 52)
                Image(systemName: cafe.isOpenNow == false ? "xmark" : "cup.and.saucer.fill")
                    .foregroundColor(cafe.isOpenNow == false ? .gray : busyInfo.color)
                    .font(.system(size: 18, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(cafe.name)
                    .font(.headline)
                    .foregroundColor(.white)

                HStack(spacing: 6) {
                    // Open/Closed badge
                    if let status = openStatus {
                        Text(status.text)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(status.color)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(status.color.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    Text(cafe.neighborhood)
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                // Busyness + rating row
                HStack(spacing: 6) {
                    if cafe.isOpenNow != false {
                        Circle().fill(busyInfo.color).frame(width: 7, height: 7)
                        Text(busyInfo.label)
                            .font(.caption.weight(.medium))
                            .foregroundColor(busyInfo.color)
                    }
                    if cafe.googleRating > 0 {
                        if cafe.isOpenNow != false {
                            Text("·").foregroundColor(.gray).font(.caption2)
                        }
                        Image(systemName: "star.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.orange)
                        Text(String(format: "%.1f", cafe.googleRating))
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.orange)
                .font(.subheadline.weight(.semibold))
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .environment(\.colorScheme, .dark)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.6), radius: 12)
    }
}
