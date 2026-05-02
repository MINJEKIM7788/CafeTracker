import SwiftUI
import MapKit

struct CafeDetailView: View {
    @EnvironmentObject var store: CafeStore
    let cafe: Cafe

    @State private var edited: Cafe
    @State private var isEditing = false

    init(cafe: Cafe) {
        self.cafe = cafe
        _edited = State(initialValue: cafe)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection
                if !edited.cafeDescription.isEmpty {
                    descriptionSection
                }
                googleRatingSection
                statusSection
                busynessSection
                if let coord = edited.coordinate {
                    miniMapSection(coord: coord)
                }
                if !edited.hours.isEmpty {
                    hoursSection
                }
                if !edited.phone.isEmpty || !edited.website.isEmpty {
                    contactSection
                }
                if !edited.tags.isEmpty || isEditing {
                    tagsSection
                }
                if !edited.notes.isEmpty || isEditing {
                    notesSection
                }
            }
            .padding()
        }
        .background(Color.black)
        .navigationTitle(edited.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(isEditing ? "Done" : "Edit") {
                    if isEditing { store.update(edited) }
                    isEditing.toggle()
                }
                .foregroundColor(.orange)
                .fontWeight(.semibold)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if isEditing {
                TextField("Cafe name", text: $edited.name)
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
            } else {
                Text(edited.name)
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
            }

            HStack(spacing: 6) {
                Image(systemName: "mappin.circle.fill")
                    .foregroundColor(.orange)
                if isEditing {
                    Picker("", selection: $edited.neighborhood) {
                        ForEach(Cafe.torontoNeighborhoods, id: \.self) {
                            Text($0).tag($0)
                        }
                    }
                    .pickerStyle(.menu)
                    .foregroundColor(.orange)
                } else {
                    Text(edited.neighborhood)
                        .foregroundColor(.orange)
                        .fontWeight(.medium)
                }
            }

            if isEditing {
                TextField("Address", text: $edited.address)
                    .foregroundColor(.gray)
            } else if !edited.address.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "location.fill")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text(edited.address)
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
            }
        }
    }

    // MARK: - Description

    private var descriptionSection: some View {
        Text(edited.cafeDescription)
            .font(.subheadline)
            .foregroundColor(.white.opacity(0.75))
            .lineSpacing(4)
    }

    // MARK: - Google Rating

    private var googleRatingSection: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "star.circle.fill")
                        .foregroundColor(.orange.opacity(0.7))
                        .font(.caption)
                    Text("Rating")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(String(format: "%.1f", edited.googleRating))
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.white)
                    VStack(alignment: .leading, spacing: 2) {
                        starRow(rating: edited.googleRating)
                        Text(edited.reviewCountFormatted)
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text("Price")
                    .font(.caption)
                    .foregroundColor(.gray)
                Text(edited.priceLevel)
                    .font(.title2.bold())
                    .foregroundColor(.orange)
            }
        }
        .padding()
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func starRow(rating: Double) -> some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                let filled = Double(i) <= rating
                let half = !filled && Double(i) - 0.5 <= rating
                Image(systemName: filled ? "star.fill" : (half ? "star.leadinghalf.filled" : "star"))
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
        }
    }

    // MARK: - Status

    private var statusSection: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your Status")
                    .font(.caption)
                    .foregroundColor(.gray)
                if isEditing {
                    Toggle(edited.visited ? "Visited" : "Want to Visit", isOn: $edited.visited)
                        .toggleStyle(.button)
                        .tint(.orange)
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: edited.visited ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(edited.visited ? .orange : .gray)
                        Text(edited.visited ? "Visited" : "Want to Visit")
                            .foregroundColor(edited.visited ? .orange : .gray)
                            .font(.subheadline.weight(.medium))
                    }
                }
            }

            Spacer()

            if edited.visited {
                VStack(alignment: .trailing, spacing: 8) {
                    Text("Your Rating")
                        .font(.caption)
                        .foregroundColor(.gray)
                    HStack(spacing: 4) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= edited.personalRating ? "star.fill" : "star")
                                .foregroundColor(.orange)
                                .font(.title3)
                                .onTapGesture {
                                    if isEditing { edited.personalRating = star }
                                }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Busyness

    private var busynessSection: some View {
        let calendar = Calendar.current
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        let weekday = calendar.component(.weekday, from: now)
        let isWeekend = weekday == 1 || weekday == 7

        let currentLevel = Cafe.busyLevel(hour: hour, isWeekend: isWeekend)
        let displayHours = Array(7...21)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "person.3.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
                Text("How Busy")
                    .font(.caption)
                    .foregroundColor(.gray)
                Spacer()
                busynessLabel(level: currentLevel)
            }

            HStack(alignment: .bottom, spacing: 4) {
                ForEach(displayHours, id: \.self) { h in
                    let level = Cafe.busyLevel(hour: h, isWeekend: isWeekend)
                    let isNow = h == hour
                    VStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(isNow ? Color.orange : barColor(level: level))
                            .frame(width: 14, height: max(6, level * 56))
                            .opacity(isNow ? 1.0 : 0.55)
                        Text(hourLabel(h))
                            .font(.system(size: 7))
                            .foregroundColor(isNow ? .orange : .gray)
                    }
                }
            }
            .frame(maxWidth: .infinity)

            Text("Estimates based on typical cafe patterns · Not real-time")
                .font(.system(size: 9))
                .foregroundColor(.gray.opacity(0.6))
        }
        .padding()
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func barColor(level: Double) -> Color {
        switch level {
        case 0..<0.35: return .green
        case 0.35..<0.65: return .yellow
        case 0.65..<0.85: return .orange
        default: return .red
        }
    }

    private func busynessLabel(level: Double) -> some View {
        let (text, color): (String, Color) = {
            switch level {
            case 0..<0.25: return ("Quiet", .green)
            case 0.25..<0.55: return ("Moderate", .yellow)
            case 0.55..<0.80: return ("Busy", .orange)
            default: return ("Very Busy", .red)
            }
        }()
        return Text(text)
            .font(.caption.weight(.semibold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
    }

    private func hourLabel(_ hour: Int) -> String {
        if hour == 12 { return "12p" }
        if hour > 12 { return "\(hour - 12)p" }
        return "\(hour)a"
    }

    // MARK: - Mini Map

    private func miniMapSection(coord: CLLocationCoordinate2D) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Location")
                .font(.caption)
                .foregroundColor(.gray)
            Map(coordinateRegion: .constant(MKCoordinateRegion(
                center: coord,
                span: MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)
            )), interactionModes: [])
            .frame(height: 170)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Hours

    private var hoursSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
                Text("Hours")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            Text(edited.hours)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.85))
                .lineSpacing(5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(white: 0.1))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Contact

    private var contactSection: some View {
        HStack(spacing: 12) {
            if !edited.phone.isEmpty {
                Link(destination: URL(string: "tel:\(edited.phone.filter { $0.isNumber })")!) {
                    ContactChip(icon: "phone.fill", label: edited.phone)
                }
            }
            if !edited.website.isEmpty {
                let url = edited.website.hasPrefix("http") ? edited.website : "https://\(edited.website)"
                Link(destination: URL(string: url)!) {
                    ContactChip(icon: "safari.fill", label: edited.website)
                }
            }
        }
    }

    // MARK: - Tags

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tags")
                .font(.caption)
                .foregroundColor(.gray)

            if isEditing {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(Cafe.availableTags, id: \.self) { tag in
                        TagToggleButton(tag: tag, isSelected: edited.tags.contains(tag)) {
                            if edited.tags.contains(tag) {
                                edited.tags.removeAll { $0 == tag }
                            } else {
                                edited.tags.append(tag)
                            }
                        }
                    }
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(edited.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.orange.opacity(0.15))
                                .foregroundColor(.orange)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
    }

    // MARK: - Notes

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("My Notes")
                .font(.caption)
                .foregroundColor(.gray)
            if isEditing {
                TextEditor(text: $edited.notes)
                    .frame(minHeight: 80)
                    .foregroundColor(.white)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .background(Color(white: 0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                Text(edited.notes)
                    .foregroundColor(.white.opacity(0.85))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(white: 0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }
}

struct ContactChip: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
            Text(label)
                .font(.caption)
                .lineLimit(1)
        }
        .foregroundColor(.orange)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
        )
    }
}
