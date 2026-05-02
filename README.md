# CafeTracker

An iOS app for discovering, tracking, and rating cafes across Toronto and the GTA. Built entirely with native Apple frameworks — no paid APIs, no per-user costs.

## Features

- **Curated cafe list** — 15 hand-picked cafes across Toronto and Markham, seeded with real addresses, hours, ratings, and descriptions
- **Filter & search** — filter by neighbourhood, visit status (Visited / Want to Visit), or search by name
- **Detailed cafe view** — rating, price level, star rows, open/closed status derived from real hours, busyness chart, mini map, contact links, personal notes and tags
- **Interactive map** — MKMapView with pins colour-coded by busyness (green → red) and greyed out when closed; vibe filters (Study / Date / Outdoor / Aesthetic)
- **Discover nearby** — one-tap Apple Maps search for cafes within 1 km, 2.5 km, or 5 km of your location; add any result to your list instantly
- **AI recommendations** — natural-language cafe finder powered by a local Ollama model (`llama3.2:3b`); zero cloud cost, runs entirely on your Mac/device
- **Add your own cafes** — manual entry form with neighbourhood picker, star rating, tags, and notes
- **Cloud sync (optional)** — Supabase backend lets the curated list update without an App Store release; merges remote data while preserving your personal visited/notes/rating data locally

## Screenshots

> Add simulator screenshots here once you run the app in Xcode.

## Architecture

```
CafeTracker/
├── CafeTrackerApp.swift        # @main entry, injects CafeStore as EnvironmentObject
├── Config.swift                # API key placeholders (fill in, never commit real keys)
│
├── Cafe.swift                  # Core model — Identifiable, Codable, Hashable
│                               #   isOpenNow: parses hours string to Bool?
│                               #   currentBusyness: heuristic crowd estimate by hour/day
│
├── CafeStore.swift             # ObservableObject — single source of truth
│                               #   UserDefaults persistence (JSON-encoded)
│                               #   CLGeocoder for address → coordinate lookup
│                               #   Supabase merge on launch (preserves local edits)
│
├── ContentView.swift           # TabView root: Cafes tab + Map tab + AI Pick tab
│                               #   CafeListView, FilterChip, StatPill, CafeRowView
│
├── CafeDetailView.swift        # Full detail screen — edit in-place, mini map,
│                               #   busyness bar chart, hours, contact chips, tags, notes
│
├── AddCafeView.swift           # Sheet form for manual cafe entry
│
├── CafeMapView.swift           # MKMapView (UIViewRepresentable) with custom pins,
│                               #   vibe filter bar, bottom card, locate-me button
│
├── CafeDiscoveryView.swift     # MKLocalSearch (Apple Maps) — find cafes near you,
│                               #   add one or all to your list
│
├── AICafeView.swift            # Natural-language query → Ollama → recommendation card
│                               #   OllamaService: POST http://localhost:11434/api/chat
│
├── OverpassService.swift       # CafeSearchService (MKLocalSearch) + LocationFetcher
│                               #   (CLLocationManager wrapper)
│
└── SupabaseService.swift       # REST calls to Supabase /rest/v1/cafes
                                #   SupabaseCafe Codable ↔ Cafe model mapping
```

## Tech Stack

| Layer | Technology | Why |
|---|---|---|
| UI | SwiftUI | Declarative, modern, first-party |
| Map | MapKit (MKMapView + MKLocalSearch) | Free, no API key, unlimited calls |
| Location | CoreLocation (CLGeocoder, CLLocationManager) | Built-in, no quota |
| AI | Ollama (`llama3.2:3b`) | Runs locally — zero cost per query |
| Cloud sync | Supabase (optional) | Free tier, Postgres-backed, REST API |
| Data refresh | Yelp Fusion API (admin script only) | One-time seed, not shipped to users |
| Persistence | UserDefaults + Codable | Simple, no dependencies |

## Setup

### 1. Open in Xcode

```bash
open CafeTracker.xcodeproj
```

Requires **Xcode 16+** and **iOS 16** deployment target.

### 2. Run without any config

The app ships with 15 pre-seeded Toronto/GTA cafes in `CafeStore.seedDefaults()`. You can run it immediately in the simulator with no API keys.

### 3. Enable AI recommendations (optional)

The AI tab calls a local [Ollama](https://ollama.com) server. To use it:

```bash
# Install Ollama
brew install ollama

# Pull the model (one-time, ~2 GB)
ollama pull llama3.2:3b

# Start the server
ollama serve
```

The app connects to `http://localhost:11434`. If Ollama is offline, the AI tab shows a friendly error — nothing crashes.

### 4. Enable Supabase cloud sync (optional)

1. Create a free project at [supabase.com](https://supabase.com)
2. Run this SQL to create the cafes table:

```sql
create table cafes (
  id           uuid primary key default gen_random_uuid(),
  yelp_id      text unique,
  name         text not null,
  neighborhood text,
  address      text,
  latitude     float8,
  longitude    float8,
  yelp_rating  float8,
  review_count int,
  price_level  text,
  phone        text,
  website      text,
  hours        text,
  description  text,
  tags         text[]
);
```

3. Fill in `Config.swift`:

```swift
enum Config {
    static let yelpAPIKey    = "your_yelp_key"
    static let supabaseURL   = "https://YOUR_PROJECT_ID.supabase.co"
    static let supabaseAnonKey = "your_anon_key"
}
```

> **Important:** `Config.swift` is tracked by git with placeholder strings. Never replace the placeholders with real keys and commit — use local changes only, or a `.xcconfig` / environment variable approach for production.

### 5. Seed Supabase with real cafe data (optional)

```bash
# Fill in your keys in refresh_cafes.py, then:
python3 refresh_cafes.py
```

This fetches up to 250 cafes per search area from the Yelp Fusion API (free tier: 500 calls/day) and upserts them into Supabase. Run it once to seed, then monthly to refresh ratings. The app merges remote data on launch while keeping your personal visited/notes/rating intact.

## Design Decisions

**Why Apple Maps (MKLocalSearch) instead of Google Places or Yelp?**
Both require API keys and have per-request billing that scales with users. MKLocalSearch is completely free with no quota — it's the same data that powers the Maps app. The discovery screen uses it to find nearby cafes with zero cost at any scale.

**Why Ollama instead of OpenAI/Claude API?**
Cloud LLM APIs charge per token, meaning every user query costs money. Ollama runs a small model locally on the device or Mac, making the AI tab genuinely free at any number of users. The tradeoff is that the model needs to be installed separately — handled gracefully with an offline error message.

**Why Supabase instead of Firebase?**
Supabase has a generous free tier (500 MB, unlimited API calls on the free plan), uses standard Postgres, and exposes a simple REST API that needs no SDK — just `URLSession`. This keeps the app dependency-free while still enabling a shared curated list.

**Why UserDefaults instead of Core Data?**
The dataset is small (tens of cafes) and the model is a flat `[Cafe]` array. JSON-encoding to UserDefaults is simpler, more readable, and fully sufficient. Core Data would add complexity with no benefit here.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT — see [LICENSE](LICENSE).
