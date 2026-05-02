import Foundation

// MARK: - Supabase cafe row (matches the DB table columns)

struct SupabaseCafe: Codable {
    let id: String?
    let name: String
    let neighborhood: String?
    let address: String?
    let latitude: Double?
    let longitude: Double?
    let yelpRating: Double?
    let reviewCount: Int?
    let priceLevel: String?
    let phone: String?
    let website: String?
    let hours: String?
    let description: String?
    let tags: [String]?
    let yelpId: String?

    enum CodingKeys: String, CodingKey {
        case id, name, neighborhood, address, latitude, longitude
        case yelpRating  = "yelp_rating"
        case reviewCount = "review_count"
        case priceLevel  = "price_level"
        case phone, website, hours, description, tags
        case yelpId      = "yelp_id"
    }

    func toCafe() -> Cafe {
        Cafe(
            name:             name,
            neighborhood:     neighborhood ?? "Nearby",
            address:          address ?? "",
            tags:             tags ?? [],
            latitude:         latitude,
            longitude:        longitude,
            googleRating:     yelpRating ?? 0,
            reviewCount:      reviewCount ?? 0,
            priceLevel:       priceLevel ?? "$$",
            phone:            phone ?? "",
            website:          website ?? "",
            cafeDescription:  description ?? "",
            hours:            hours ?? ""
        )
    }
}

// MARK: - Supabase read service

enum SupabaseService {
    static func fetchCafes(completion: @escaping ([Cafe]?) -> Void) {
        guard Config.supabaseURL != "https://YOUR_PROJECT_ID.supabase.co",
              Config.supabaseAnonKey != "YOUR_SUPABASE_ANON_KEY" else {
            completion(nil); return
        }
        guard let url = URL(string: "\(Config.supabaseURL)/rest/v1/cafes?select=*&order=name.asc") else {
            completion(nil); return
        }
        var req = URLRequest(url: url)
        req.setValue(Config.supabaseAnonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(Config.supabaseAnonKey)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 10

        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data,
                  let rows = try? JSONDecoder().decode([SupabaseCafe].self, from: data) else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            let cafes = rows.map { $0.toCafe() }
            DispatchQueue.main.async { completion(cafes.isEmpty ? nil : cafes) }
        }.resume()
    }

    static func upsertCafe(_ row: SupabaseCafe, completion: ((Bool) -> Void)? = nil) {
        guard let url = URL(string: "\(Config.supabaseURL)/rest/v1/cafes") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(Config.supabaseAnonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(Config.supabaseAnonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        req.httpBody = try? JSONEncoder().encode(row)

        URLSession.shared.dataTask(with: req) { _, resp, _ in
            let ok = (resp as? HTTPURLResponse)?.statusCode == 201
            DispatchQueue.main.async { completion?(ok) }
        }.resume()
    }
}
