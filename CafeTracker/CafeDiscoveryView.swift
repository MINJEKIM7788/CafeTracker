import SwiftUI
import CoreLocation

struct CafeDiscoveryView: View {
    @EnvironmentObject var store: CafeStore
    @Environment(\.dismiss) var dismiss
    @StateObject private var locator = LocationFetcher()

    @State private var results: [DiscoveredCafeResult] = []
    @State private var isLoading = false
    @State private var errorMsg: String? = nil
    @State private var addedUIDs: Set<Int64> = []
    @State private var searchRadius: Int = 2500

    private var newResults: [DiscoveredCafeResult] {
        let existing = Set(store.cafes.map { $0.name.lowercased() })
        return results.filter { !existing.contains($0.name.lowercased()) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerBanner
                if isLoading {
                    loadingView
                } else if let err = errorMsg {
                    errorView(err)
                } else if results.isEmpty {
                    emptyPrompt
                } else {
                    resultsList
                }
            }
            .background(Color.black)
            .navigationTitle("Discover Cafes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }.foregroundColor(.orange)
                }
            }
            .onAppear { locator.start() }
            .onReceive(locator.$location) { loc in
                if loc != nil && results.isEmpty && !isLoading { fetchCafes() }
            }
        }
    }

    // MARK: - Header

    private var headerBanner: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Color.orange.opacity(0.15)).frame(width: 44, height: 44)
                    Image(systemName: "location.magnifyingglass")
                        .font(.title3).foregroundColor(.orange)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cafes Near You")
                        .font(.headline).foregroundColor(.white)
                    Text("Apple Maps data · Free · No API key")
                        .font(.caption2).foregroundColor(.gray)
                }
                Spacer()
            }

            // Radius selector
            HStack(spacing: 8) {
                Text("Radius:")
                    .font(.caption).foregroundColor(.gray)
                ForEach([1000, 2500, 5000], id: \.self) { r in
                    Button {
                        searchRadius = r
                        if locator.location != nil { fetchCafes() }
                    } label: {
                        Text(r == 1000 ? "1 km" : r == 2500 ? "2.5 km" : "5 km")
                            .font(.caption.weight(searchRadius == r ? .bold : .regular))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(searchRadius == r ? Color.orange : Color(white: 0.18))
                            .foregroundColor(searchRadius == r ? .black : .gray)
                            .clipShape(Capsule())
                    }
                }
                Spacer()
                if !isLoading {
                    Button {
                        fetchCafes()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .padding()
        .background(Color(white: 0.07))
    }

    // MARK: - States

    private var loadingView: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView().tint(.orange).scaleEffect(1.5)
            Text(locator.location == nil ? locator.status : "Searching Apple Maps nearby...")
                .font(.subheadline).foregroundColor(.gray).multilineTextAlignment(.center)
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private func errorView(_ msg: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 44)).foregroundColor(.gray)
            Text(msg).font(.subheadline).foregroundColor(.gray)
                .multilineTextAlignment(.center)
            Button("Try Again") { fetchCafes() }
                .foregroundColor(.orange).fontWeight(.semibold)
            Spacer()
        }.padding()
    }

    private var emptyPrompt: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "cup.and.saucer").font(.system(size: 52))
                .foregroundColor(.orange.opacity(0.35))
            Text("No new cafes found nearby").font(.title3.weight(.semibold)).foregroundColor(.white)
            Text("All cafes in this area are already in your list,\nor try a larger radius.")
                .font(.subheadline).foregroundColor(.gray).multilineTextAlignment(.center)
            Spacer()
        }.padding()
    }

    // MARK: - Results

    private var resultsList: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(newResults.count) new cafes found")
                            .font(.subheadline.weight(.semibold)).foregroundColor(.white)
                        Text("\(results.count) total in area · \(store.cafes.count) already saved")
                            .font(.caption2).foregroundColor(.gray)
                    }
                    Spacer()
                    if !newResults.isEmpty {
                        Button("Add All (\(newResults.count))") {
                            newResults.forEach { addCafe($0) }
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.orange)
                        .clipShape(Capsule())
                    }
                }
                .listRowBackground(Color(white: 0.08))
                .padding(.vertical, 4)
            }

            ForEach(newResults, id: \.uid) { cafe in
                DiscoveredCafeRow(
                    cafe: cafe,
                    isAdded: addedUIDs.contains(cafe.uid)
                ) { addCafe(cafe) }
                .listRowBackground(Color(white: 0.1))
                .listRowSeparatorTint(Color(white: 0.15))
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.black)
    }

    // MARK: - Logic

    private func fetchCafes() {
        guard let loc = locator.location else {
            isLoading = true
            return
        }
        isLoading = true
        errorMsg = nil
        CafeSearchService.nearby(lat: loc.latitude, lon: loc.longitude, radiusMeters: searchRadius) { found, err in
            isLoading = false
            if let found { results = found }
            else { errorMsg = err ?? "Something went wrong." }
        }
    }

    private func addCafe(_ found: DiscoveredCafeResult) {
        guard !addedUIDs.contains(found.uid) else { return }
        addedUIDs.insert(found.uid)
        let cafe = Cafe(
            name: found.name,
            neighborhood: "Nearby",
            address: found.address,
            latitude: found.latitude,
            longitude: found.longitude,
            phone: found.phone,
            website: found.website.hasPrefix("http") ? found.website : ""
        )
        store.addAndReverseGeocode(cafe)
    }
}

// MARK: - Row

struct DiscoveredCafeRow: View {
    let cafe: DiscoveredCafeResult
    let isAdded: Bool
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isAdded ? Color.orange.opacity(0.2) : Color(white: 0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: isAdded ? "checkmark" : "cup.and.saucer.fill")
                    .foregroundColor(isAdded ? .orange : .gray)
                    .font(.system(size: 16, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(cafe.name)
                    .font(.headline).foregroundColor(.white)
                if !cafe.address.isEmpty {
                    Text(cafe.address)
                        .font(.caption).foregroundColor(.gray).lineLimit(1)
                }
                if !cafe.phone.isEmpty {
                    Text(cafe.phone)
                        .font(.caption2).foregroundColor(.orange.opacity(0.7))
                }
            }

            Spacer()

            Button(action: onAdd) {
                Text(isAdded ? "Added ✓" : "+ Add")
                    .font(.caption.weight(.bold))
                    .foregroundColor(isAdded ? .gray : .black)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(isAdded ? Color(white: 0.2) : Color.orange)
                    .clipShape(Capsule())
            }
            .disabled(isAdded)
        }
        .padding(.vertical, 5)
    }
}
