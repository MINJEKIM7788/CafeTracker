import Foundation
import CoreLocation

class CafeStore: ObservableObject {
    @Published var cafes: [Cafe] = []

    private let saveKey = "saved_cafes_v5"
    private let geocoder = CLGeocoder()

    init() {
        load()
        if cafes.isEmpty { seedDefaults() } else { geocodeMissing() }
        refreshFromSupabase()
    }

    func refreshFromSupabase() {
        SupabaseService.fetchCafes { [weak self] remoteCafes in
            guard let self, let remoteCafes else { return }
            // Merge remote cafes — keep local visited/notes/personalRating
            var merged: [Cafe] = remoteCafes.map { remote in
                if let existing = self.cafes.first(where: { $0.name.lowercased() == remote.name.lowercased() }) {
                    var updated = remote
                    updated.visited = existing.visited
                    updated.personalRating = existing.personalRating
                    updated.notes = existing.notes
                    updated.dateAdded = existing.dateAdded
                    return updated
                }
                return remote
            }
            // Keep any locally-added cafes not in Supabase
            let remoteNames = Set(remoteCafes.map { $0.name.lowercased() })
            let localOnly = self.cafes.filter { !remoteNames.contains($0.name.lowercased()) }
            merged.append(contentsOf: localOnly)
            self.cafes = merged.sorted { $0.name < $1.name }
            self.save()
        }
    }

    func add(_ cafe: Cafe) {
        cafes.append(cafe)
        save()
        if cafe.latitude == nil && !cafe.address.isEmpty {
            geocode(cafe)
        }
    }

    func addAndReverseGeocode(_ cafe: Cafe) {
        cafes.append(cafe)
        save()
        guard let lat = cafe.latitude, let lon = cafe.longitude else { return }
        let location = CLLocation(latitude: lat, longitude: lon)
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard let self,
                  let place = placemarks?.first,
                  let index = self.cafes.firstIndex(where: { $0.id == cafe.id }) else { return }
            let neighborhood = place.subLocality ?? place.locality ?? place.administrativeArea ?? "Nearby"
            DispatchQueue.main.async {
                self.cafes[index].neighborhood = neighborhood
                self.save()
            }
        }
    }

    func update(_ cafe: Cafe) {
        guard let index = cafes.firstIndex(where: { $0.id == cafe.id }) else { return }
        cafes[index] = cafe
        save()
    }

    func delete(ids: [UUID]) {
        cafes.removeAll { ids.contains($0.id) }
        save()
    }

    private func geocodeMissing() {
        for cafe in cafes where cafe.latitude == nil && !cafe.address.isEmpty {
            geocode(cafe)
        }
    }

    private func geocode(_ cafe: Cafe) {
        let query = "\(cafe.address), Toronto, Ontario, Canada"
        geocoder.geocodeAddressString(query) { [weak self] placemarks, _ in
            guard let self,
                  let coord = placemarks?.first?.location?.coordinate,
                  let index = self.cafes.firstIndex(where: { $0.id == cafe.id }) else { return }
            DispatchQueue.main.async {
                self.cafes[index].latitude = coord.latitude
                self.cafes[index].longitude = coord.longitude
                self.save()
            }
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(cafes) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode([Cafe].self, from: data) else { return }
        cafes = decoded
    }

    private func seedDefaults() {
        cafes = [
            Cafe(
                name: "Pilot Coffee Roasters",
                neighborhood: "Ossington",
                address: "117 Ossington Ave, Toronto",
                tags: ["Specialty coffee", "WiFi", "Good for work", "Outdoor seating"],
                latitude: 43.6510, longitude: -79.4222,
                priceLevel: "$$",
                phone: "(416) 645-0273", website: "pilotcoffeeroasters.com",
                cafeDescription: "Premier artisan roaster with a bright open-concept space and beautiful outdoor patio. Known for precision brewing and seasonal single-origin offerings.",
                hours: "Mon–Fri: 7:30am – 6:00pm\nSat: 8:00am – 6:00pm\nSun: 8:00am – 5:00pm"
            ),
            Cafe(
                name: "Sam James Coffee Bar",
                neighborhood: "Ossington",
                address: "297 Harbord St, Toronto",
                tags: ["Specialty coffee", "Cozy", "Quiet"],
                latitude: 43.6614, longitude: -79.4058,
                priceLevel: "$$",
                phone: "(416) 604-2572", website: "samjamescoffeebar.com",
                cafeDescription: "Canadian Barista Championship winner's specialty roastery. Intimate space with beans roasted in-house and expertly pulled espresso.",
                hours: "Mon–Fri: 7:00am – 4:00pm\nSat–Sun: 8:00am – 4:00pm"
            ),
            Cafe(
                name: "Fika Swedish Coffee House",
                neighborhood: "Kensington Market",
                address: "28 Kensington Ave, Toronto",
                tags: ["Cozy", "Food menu", "Quiet", "Instagrammable", "Natural light"],
                latitude: 43.6544, longitude: -79.4017,
                priceLevel: "$$",
                phone: "(416) 500-0698", website: "fika.ca",
                cafeDescription: "Cozy Swedish-inspired café in a century-old Kensington Market home. Famous for cardamom lattes, house-made pastries, and Scandinavian hygge atmosphere.",
                hours: "Mon–Thu: 10:30am – 5:00pm\nFri: 10:00am – 5:00pm\nSat: 10:00am – 6:00pm\nSun: 10:30am – 5:00pm"
            ),
            Cafe(
                name: "Jimmy's Coffee",
                neighborhood: "Kensington Market",
                address: "191 Baldwin St, Toronto",
                tags: ["WiFi", "Laptop friendly", "Good for work", "Outdoor seating"],
                latitude: 43.6541, longitude: -79.4016,
                priceLevel: "$$",
                phone: "(647) 352-5466", website: "jimmyscoffee.ca",
                cafeDescription: "Popular Kensington gem with book-lined walls, perfectly pulled espresso, and a spacious patio. A true neighbourhood staple with eclectic character.",
                hours: "Mon–Sat: 7:00am – 8:00pm\nSun: 8:00am – 8:00pm"
            ),
            Cafe(
                name: "Dineen Coffee Co.",
                neighborhood: "Downtown Core",
                address: "140 Yonge St, Toronto",
                tags: ["Specialty coffee", "Instagrammable", "Natural light", "Good for work"],
                latitude: 43.6496, longitude: -79.3798,
                priceLevel: "$$",
                phone: "(416) 900-0949", website: "dineencoffee.com",
                cafeDescription: "Boutique café in the gorgeous landmark 1897 Dineen Building. Ornate European tiles, chandeliers, and premium espresso make this an unmissable downtown stop.",
                hours: "Mon–Fri: 7:30am – 4:00pm\nSat–Sun: 8:30am – 4:30pm"
            ),
            Cafe(
                name: "Neo Coffee Bar",
                neighborhood: "St. Lawrence",
                address: "161 Frederick St, Toronto",
                tags: ["Specialty coffee", "Natural light", "Instagrammable", "Quiet"],
                latitude: 43.6494, longitude: -79.3697,
                priceLevel: "$$",
                phone: "(647) 348-8811", website: "neocoffeebar.com",
                cafeDescription: "Japanese-inspired specialty bar sourcing beans from De Mello Palheta. Clean minimalist space, matcha lattes, and exceptional attention to every pour.",
                hours: "Mon–Fri: 7:00am – 7:00pm\nSat–Sun: 8:00am – 5:00pm"
            ),
            Cafe(
                name: "Boxcar Social",
                neighborhood: "Midtown",
                address: "1208 Yonge St, Toronto",
                tags: ["Specialty coffee", "Outdoor seating", "Food menu", "Late hours"],
                latitude: 43.6823, longitude: -79.3944,
                priceLevel: "$$$",
                phone: "(416) 792-5873", website: "boxcarsocial.ca",
                cafeDescription: "Unique multi-roaster café and wine bar with rotating premium coffees by day and curated new-world wines by night. A true all-day destination.",
                hours: "Mon: 8:00am – 5:00pm\nTue–Thu: 8:00am – 12:00am\nFri: 8:00am – 2:00am\nSat: 8:00am – 12:00am\nSun: 8:00am – 8:00pm"
            ),
            Cafe(
                name: "Te Aro",
                neighborhood: "Leslieville",
                address: "983 Queen St E, Toronto",
                tags: ["Specialty coffee", "Outdoor seating", "Cozy", "Dog friendly"],
                latitude: 43.6562, longitude: -79.3381,
                priceLevel: "$$",
                phone: "(416) 465-2006", website: "",
                cafeDescription: "Warm neighbourhood café in the heart of Leslieville. Beloved for their carefully sourced beans, welcoming atmosphere, and strong community ties.",
                hours: "Mon–Sun: 8:00am – 4:00pm"
            ),
            Cafe(
                name: "Balzac's Coffee Roasters",
                neighborhood: "Distillery District",
                address: "55 Mill St (Building 60), Toronto",
                tags: ["Instagrammable", "Specialty coffee", "Food menu", "Natural light", "Outdoor seating"],
                latitude: 43.6502, longitude: -79.3594,
                priceLevel: "$$",
                phone: "(416) 207-1709", website: "balzacs.com",
                cafeDescription: "Iconic heritage café in a stunning restored Victorian industrial building. One of Toronto's most photographed spots — full roasting operation on-site.",
                hours: "Mon–Thu: 8:00am – 8:00pm\nFri: 8:00am – 9:00pm\nSat: 9:00am – 9:00pm\nSun: 9:00am – 7:00pm"
            ),
            Cafe(
                name: "Dark Horse Espresso Bar",
                neighborhood: "Queen West",
                address: "682 Queen St W, Toronto",
                tags: ["WiFi", "Good for work", "Laptop friendly", "Specialty coffee"],
                latitude: 43.6473, longitude: -79.4203,
                priceLevel: "$$",
                phone: "(416) 536-1704", website: "darkhorseespresso.ca",
                cafeDescription: "Toronto's beloved indie espresso bar with direct-trade sourcing and skilled baristas. A Queen West staple that helped define the city's third-wave coffee scene.",
                hours: "Mon–Fri: 7:00am – 7:00pm\nSat–Sun: 8:00am – 7:00pm"
            ),

            // — Markham & North York —

            Cafe(
                name: "Aroma Espresso Bar",
                neighborhood: "North York",
                address: "4789 Yonge St, North York",
                tags: ["Food menu", "WiFi", "Good for work", "Outdoor seating"],
                latitude: 43.7654, longitude: -79.4102,
                priceLevel: "$$",
                phone: "(416) 223-3300", website: "aroma.ca",
                cafeDescription: "Israeli-inspired café beloved for shakshuka, freshly baked pastries, and strong espresso. A lively Yonge & Sheppard gathering spot with a great patio.",
                hours: "Mon–Fri: 7:00am – 8:00pm\nSat–Sun: 8:00am – 8:00pm"
            ),
            Cafe(
                name: "Bake Code",
                neighborhood: "Markham City Centre",
                address: "8390 Kennedy Rd, Markham",
                tags: ["Food menu", "Specialty coffee", "Instagrammable", "Cozy", "Natural light"],
                latitude: 43.8213, longitude: -79.3056,
                priceLevel: "$$",
                phone: "(905) 477-8883", website: "bakecode.ca",
                cafeDescription: "Beloved Japanese-style bakery and café famous for incredibly soft Hokkaido milk bread, seasonal matcha lattes, and beautifully crafted specialty drinks.",
                hours: "Mon–Thu: 10:00am – 8:00pm\nFri–Sat: 10:00am – 9:00pm\nSun: 10:00am – 8:00pm"
            ),
            Cafe(
                name: "Cuppa T",
                neighborhood: "Markham City Centre",
                address: "168 Enterprise Blvd, Markham",
                tags: ["Cozy", "Food menu", "Quiet", "Natural light", "Good for work"],
                latitude: 43.8558, longitude: -79.3293,
                priceLevel: "$$",
                phone: "(905) 305-9933", website: "",
                cafeDescription: "Charming tea-forward café in downtown Markham. Cozy spot for loose-leaf teas, light bites, and a quiet afternoon away from the bustle.",
                hours: "Mon–Fri: 9:00am – 6:00pm\nSat–Sun: 10:00am – 5:00pm"
            ),
            Cafe(
                name: "Williams Fresh Cafe",
                neighborhood: "North York",
                address: "250 Consumers Rd, North York",
                tags: ["WiFi", "Good for work", "Laptop friendly", "Food menu"],
                latitude: 43.7741, longitude: -79.3298,
                priceLevel: "$$",
                phone: "(416) 491-1200", website: "williamsfreshcafe.com",
                cafeDescription: "Bright and welcoming all-day café known for fresh-baked goods, hearty sandwiches, and reliable espresso. A North York work-from-cafe favourite.",
                hours: "Mon–Fri: 7:00am – 7:00pm\nSat: 8:00am – 6:00pm\nSun: 9:00am – 5:00pm"
            ),
            Cafe(
                name: "Unionville Café",
                neighborhood: "Historic Unionville",
                address: "179 Main St, Unionville, Markham",
                tags: ["Cozy", "Outdoor seating", "Instagrammable", "Natural light", "Dog friendly"],
                latitude: 43.8674, longitude: -79.3168,
                priceLevel: "$$",
                phone: "(905) 477-1200", website: "",
                cafeDescription: "Hidden gem on Markham's historic Main Street. Charming heritage building, cobblestone surroundings, seasonal patio, and the most peaceful coffee break in the GTA.",
                hours: "Mon–Sun: 9:00am – 5:00pm"
            )
        ]
        save()
    }
}
