import Foundation
import CoreLocation

struct Cafe: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var neighborhood: String
    var address: String
    var visited: Bool = false
    var personalRating: Int = 0
    var notes: String = ""
    var tags: [String] = []
    var dateAdded: Date = Date()
    var latitude: Double? = nil
    var longitude: Double? = nil

    // Google Maps data
    var googleRating: Double = 0
    var reviewCount: Int = 0
    var priceLevel: String = "$$"
    var phone: String = ""
    var website: String = ""
    var cafeDescription: String = ""
    var hours: String = ""

    var isOpenNow: Bool? {
        guard !hours.isEmpty else { return nil }
        let cal = Calendar.current
        let now = Date()
        let weekday = cal.component(.weekday, from: now)
        let hour = cal.component(.hour, from: now)
        let minute = cal.component(.minute, from: now)
        let currentMins = hour * 60 + minute
        let dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let todayName = dayNames[weekday - 1]
        let dayOrder: [String: Int] = ["Mon":0,"Tue":1,"Wed":2,"Thu":3,"Fri":4,"Sat":5,"Sun":6]
        guard let todayIdx = dayOrder[todayName] else { return nil }

        for line in hours.components(separatedBy: "\n") {
            guard let colonRange = line.range(of: ": ") else { continue }
            let dayPart = String(line[line.startIndex..<colonRange.lowerBound])
            let timePart = String(line[colonRange.upperBound...]).trimmingCharacters(in: .whitespaces)
            let daySegs = dayPart.components(separatedBy: "\u{2013}") // en-dash
            let covered: Bool
            if daySegs.count == 2,
               let s = dayOrder[daySegs[0].trimmingCharacters(in: .whitespaces)],
               let e = dayOrder[daySegs[1].trimmingCharacters(in: .whitespaces)] {
                covered = s <= e ? (todayIdx >= s && todayIdx <= e) : (todayIdx >= s || todayIdx <= e)
            } else {
                covered = dayPart.trimmingCharacters(in: .whitespaces) == todayName
            }
            guard covered else { continue }
            let timeSegs = timePart.components(separatedBy: " \u{2013} ")
            guard timeSegs.count == 2,
                  let openMins = Self.parseTime(timeSegs[0]),
                  var closeMins = Self.parseTime(timeSegs[1]) else { continue }
            if closeMins <= openMins { closeMins += 24 * 60 }
            return currentMins >= openMins && currentMins < closeMins
        }
        return nil
    }

    private static func parseTime(_ s: String) -> Int? {
        let lower = s.lowercased().trimmingCharacters(in: .whitespaces)
        let isPM = lower.hasSuffix("pm")
        guard isPM || lower.hasSuffix("am") else { return nil }
        let parts = lower.dropLast(2).components(separatedBy: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return nil }
        var hour = h
        if isPM && hour != 12 { hour += 12 }
        if !isPM && hour == 12 { hour = 0 }
        return hour * 60 + m
    }

    var currentBusyness: Double {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: Date())
        let weekday = cal.component(.weekday, from: Date())
        let isWeekend = weekday == 1 || weekday == 7
        return Self.busyLevel(hour: hour, isWeekend: isWeekend)
    }

    static func busyLevel(hour: Int, isWeekend: Bool) -> Double {
        if isWeekend {
            switch hour {
            case 0...7:  return 0.0
            case 8:      return 0.2
            case 9:      return 0.35
            case 10:     return 0.6
            case 11:     return 0.85
            case 12:     return 0.95
            case 13:     return 0.85
            case 14:     return 0.65
            case 15:     return 0.55
            case 16:     return 0.45
            case 17:     return 0.35
            case 18:     return 0.2
            case 19:     return 0.15
            case 20:     return 0.1
            default:     return 0.05
            }
        } else {
            switch hour {
            case 0...6:  return 0.0
            case 7:      return 0.45
            case 8:      return 0.8
            case 9:      return 0.65
            case 10:     return 0.4
            case 11:     return 0.65
            case 12:     return 0.9
            case 13:     return 0.75
            case 14:     return 0.5
            case 15:     return 0.45
            case 16:     return 0.5
            case 17:     return 0.55
            case 18:     return 0.35
            case 19:     return 0.2
            case 20:     return 0.1
            default:     return 0.05
            }
        }
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var reviewCountFormatted: String {
        if reviewCount >= 1000 {
            let k = Double(reviewCount) / 1000.0
            return String(format: "%.1fK reviews", k)
        }
        return "\(reviewCount) reviews"
    }

    static let torontoNeighborhoods = [
        "Annex", "Chinatown", "Danforth", "Distillery District",
        "Downtown Core", "Greektown", "Historic Unionville", "Junction",
        "Kensington Market", "Leslieville", "Liberty Village", "Little Italy",
        "Little Portugal", "Markham City Centre", "Midtown", "North York",
        "Ossington", "Queen West", "Roncesvalles", "Riverside",
        "St. Lawrence", "Trinity Bellwoods", "West End", "Yorkville"
    ]

    static let availableTags = [
        "WiFi", "Good for work", "Outdoor seating", "Specialty coffee",
        "Food menu", "Late hours", "Dog friendly", "Quiet",
        "Cozy", "Laptop friendly", "Natural light", "Instagrammable"
    ]
}
