# Contributing to CafeTracker

Thanks for your interest in contributing. Here's how to get started.

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/YOUR_USERNAME/CafeTracker.git`
3. Open `CafeTracker.xcodeproj` in Xcode 16+
4. Build with `Cmd + B` — no config needed for a basic build

## Branch Naming

| Type | Format | Example |
|---|---|---|
| Feature | `feature/description` | `feature/search-by-tag` |
| Bug fix | `fix/description` | `fix/map-pin-not-updating` |
| UI | `ui/description` | `ui/discovery-empty-state` |

## Code Style

- One type per file, filename matches the type name
- Views contain no business logic — that lives in `CafeStore` or a dedicated service
- No comments explaining *what* — name things so the code explains itself
- Access control: mark internal helpers `private` wherever possible

## Adding a New Cafe to the Seed List

Edit `CafeStore.seedDefaults()` in `CafeStore.swift`. Each `Cafe` should include at minimum: `name`, `neighborhood`, `address`, `latitude`, `longitude`, `tags`, `priceLevel`, `cafeDescription`, and `hours`.

Hours format (use en-dashes `–` between day ranges and time ranges):
```
Mon–Fri: 7:00am – 6:00pm
Sat–Sun: 8:00am – 5:00pm
```

## Submitting a PR

1. Build with `Cmd + B` and confirm there are no errors
2. Test your change in the simulator
3. Commit with a clear message: `git commit -m "add Leslieville neighbourhood filter"`
4. Push and open a pull request against `main`

## Reporting Bugs

Use the **Bug Report** issue template. Include iOS version, device/simulator, and steps to reproduce.
