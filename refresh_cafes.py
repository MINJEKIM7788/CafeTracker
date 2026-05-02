#!/usr/bin/env python3
"""
Admin script — run this on your Mac to fetch cafes from Yelp and push to Supabase.
Run once to seed, then monthly to refresh ratings.

Usage:
    python3 refresh_cafes.py
"""

import urllib.request
import urllib.parse
import json
import sys

# ── Fill these in ──────────────────────────────────────────────────────────────
YELP_API_KEY    = "YOUR_YELP_API_KEY"
SUPABASE_URL    = "https://YOUR_PROJECT_ID.supabase.co"
SUPABASE_KEY    = "YOUR_SUPABASE_ANON_KEY"
# ───────────────────────────────────────────────────────────────────────────────

SEARCH_AREAS = [
    ("Toronto, ON, Canada",   43.6532, -79.3832),
    ("North York, ON, Canada",43.7615, -79.4111),
    ("Markham, ON, Canada",   43.8561, -79.3370),
    ("Scarborough, ON, Canada",43.7764,-79.2318),
    ("Etobicoke, ON, Canada", 43.6205, -79.5132),
]

def yelp_search(location, lat, lon, offset=0):
    params = urllib.parse.urlencode({
        "latitude": lat, "longitude": lon,
        "categories": "cafes,coffee",
        "limit": 50, "offset": offset,
        "sort_by": "rating",
        "radius": 10000
    })
    req = urllib.request.Request(
        f"https://api.yelp.com/v3/businesses/search?{params}",
        headers={"Authorization": f"Bearer {YELP_API_KEY}"}
    )
    with urllib.request.urlopen(req, timeout=15) as r:
        return json.loads(r.read())

def push_to_supabase(cafes):
    body = json.dumps(cafes).encode()
    req = urllib.request.Request(
        f"{SUPABASE_URL}/rest/v1/cafes",
        data=body,
        headers={
            "apikey": SUPABASE_KEY,
            "Authorization": f"Bearer {SUPABASE_KEY}",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates"
        },
        method="POST"
    )
    with urllib.request.urlopen(req, timeout=15) as r:
        return r.status

def neighbourhood_from(b):
    loc = b.get("location", {})
    return loc.get("neighborhood") or loc.get("city") or "Nearby"

def address_from(b):
    return ", ".join(b.get("location", {}).get("display_address", []))

def main():
    if "YOUR_YELP" in YELP_API_KEY or "YOUR_PROJECT" in SUPABASE_URL:
        print("❌  Fill in your API keys in refresh_cafes.py first.")
        sys.exit(1)

    seen_ids = set()
    all_rows = []

    for name, lat, lon in SEARCH_AREAS:
        print(f"🔍  Searching {name}...")
        try:
            data = yelp_search(name, lat, lon)
        except Exception as e:
            print(f"   ⚠️  Failed: {e}")
            continue

        for b in data.get("businesses", []):
            if b["id"] in seen_ids:
                continue
            seen_ids.add(b["id"])
            coords = b.get("coordinates", {})
            row = {
                "yelp_id":      b["id"],
                "name":         b["name"],
                "neighborhood": neighbourhood_from(b),
                "address":      address_from(b),
                "latitude":     coords.get("latitude"),
                "longitude":    coords.get("longitude"),
                "yelp_rating":  b.get("rating", 0),
                "review_count": b.get("review_count", 0),
                "price_level":  b.get("price", "$$"),
                "phone":        b.get("display_phone", ""),
                "website":      "",
                "hours":        "",
                "description":  "",
                "tags":         []
            }
            all_rows.append(row)
            print(f"   ✅  {b['name']} ({b.get('rating', '?')}⭐  {b.get('review_count', 0)} reviews)")

    if not all_rows:
        print("No cafes found.")
        return

    print(f"\n📤  Pushing {len(all_rows)} cafes to Supabase...")
    # Push in batches of 50
    for i in range(0, len(all_rows), 50):
        batch = all_rows[i:i+50]
        try:
            status = push_to_supabase(batch)
            print(f"   Batch {i//50 + 1}: HTTP {status}")
        except Exception as e:
            print(f"   ❌  Batch failed: {e}")

    print(f"\n🎉  Done! {len(all_rows)} cafes synced to Supabase.")
    print("    Open the app and your café list will update automatically.")

if __name__ == "__main__":
    main()
