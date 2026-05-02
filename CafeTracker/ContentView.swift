import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                CafeListView()
            }
            .tabItem { Label("Cafes", systemImage: "cup.and.saucer.fill") }

            NavigationStack {
                CafeMapView()
            }
            .tabItem { Label("Map", systemImage: "map.fill") }

            NavigationStack {
                AICafeView()
            }
            .tabItem { Label("AI Pick", systemImage: "sparkles") }
        }
        .tint(.orange)
    }
}

// MARK: - Cafe List Tab

struct CafeListView: View {
    @EnvironmentObject var store: CafeStore
    @State private var showingAddCafe = false
    @State private var showingDiscovery = false
    @State private var searchText = ""
    @State private var selectedNeighborhood = "All"
    @State private var visitFilter: VisitFilter = .all

    enum VisitFilter: String, CaseIterable {
        case all = "All"
        case visited = "Visited"
        case wantToVisit = "Want to Visit"
    }

    var neighborhoods: [String] {
        let used = Set(store.cafes.map { $0.neighborhood }).sorted()
        return ["All"] + used
    }

    var filteredCafes: [Cafe] {
        store.cafes
            .filter { cafe in
                let matchesSearch = searchText.isEmpty
                    || cafe.name.localizedCaseInsensitiveContains(searchText)
                    || cafe.neighborhood.localizedCaseInsensitiveContains(searchText)
                let matchesHood = selectedNeighborhood == "All" || cafe.neighborhood == selectedNeighborhood
                let matchesVisit: Bool
                switch visitFilter {
                case .all: matchesVisit = true
                case .visited: matchesVisit = cafe.visited
                case .wantToVisit: matchesVisit = !cafe.visited
                }
                return matchesSearch && matchesHood && matchesVisit
            }
            .sorted { $0.name < $1.name }
    }

    var body: some View {
        VStack(spacing: 0) {
            filterBar
            statsBar
            if filteredCafes.isEmpty {
                emptyState
            } else {
                cafeList
            }
        }
        .background(Color.black)
        .navigationTitle("Toronto Cafes")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $searchText, prompt: "Search cafes...")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    showingDiscovery = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkle.magnifyingglass")
                        Text("Discover")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundColor(.orange)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingAddCafe = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(.orange)
                }
            }
        }
        .sheet(isPresented: $showingAddCafe) {
            AddCafeView()
        }
        .sheet(isPresented: $showingDiscovery) {
            CafeDiscoveryView()
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(VisitFilter.allCases, id: \.self) { option in
                    FilterChip(title: option.rawValue, isSelected: visitFilter == option) {
                        visitFilter = option
                    }
                }
                Rectangle()
                    .fill(Color.white.opacity(0.15))
                    .frame(width: 1, height: 20)
                ForEach(neighborhoods, id: \.self) { hood in
                    FilterChip(title: hood, isSelected: selectedNeighborhood == hood) {
                        selectedNeighborhood = hood
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color(white: 0.08))
    }

    private var statsBar: some View {
        let visited = store.cafes.filter { $0.visited }.count
        let total = store.cafes.count
        return HStack(spacing: 0) {
            StatPill(label: "Total", value: "\(total)")
            Spacer()
            StatPill(label: "Visited", value: "\(visited)")
            Spacer()
            StatPill(label: "To Try", value: "\(total - visited)")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color(white: 0.05))
    }

    private var cafeList: some View {
        List {
            ForEach(filteredCafes) { cafe in
                NavigationLink(destination: CafeDetailView(cafe: cafe)) {
                    CafeRowView(cafe: cafe)
                }
                .listRowBackground(Color(white: 0.1))
                .listRowSeparatorTint(Color(white: 0.18))
            }
            .onDelete { offsets in
                let ids = offsets.map { filteredCafes[$0].id }
                store.delete(ids: ids)
            }
        }
        .listStyle(.plain)
        .background(Color.black)
        .scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 64))
                .foregroundColor(.orange.opacity(0.4))
            Text("No cafes found")
                .font(.title3.weight(.semibold))
                .foregroundColor(.white)
            Text("Tap + to add a cafe")
                .font(.subheadline)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

// MARK: - Shared Components

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(isSelected ? .semibold : .regular))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.orange : Color(white: 0.18))
                .foregroundColor(isSelected ? .black : .gray)
                .clipShape(Capsule())
        }
    }
}

struct StatPill: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.weight(.bold))
                .foregroundColor(.orange)
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
        }
    }
}

struct CafeRowView: View {
    let cafe: Cafe

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(cafe.visited ? Color.orange : Color(white: 0.2))
                    .frame(width: 46, height: 46)
                Image(systemName: cafe.visited ? "checkmark" : "cup.and.saucer.fill")
                    .foregroundColor(cafe.visited ? .black : .gray)
                    .font(.system(size: 18, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(cafe.name)
                    .font(.headline)
                    .foregroundColor(.white)
                Text(cafe.neighborhood)
                    .font(.caption)
                    .foregroundColor(.orange)
                if !cafe.address.isEmpty {
                    Text(cafe.address)
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
            }

            Spacer()

            if cafe.googleRating > 0 {
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundColor(.orange)
                        Text(String(format: "%.1f", cafe.googleRating))
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                    }
                    Text(cafe.reviewCountFormatted)
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 5)
    }
}
