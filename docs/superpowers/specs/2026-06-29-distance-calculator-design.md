# Distance Calculator — Design Spec

**Date:** 2026-06-29
**Status:** Approved

## Context

Adding a "distance as the crow flies" calculator as a new mini-app to the portfolio. Users enter two locations and get the great-circle distance between them in both miles and kilometers. It will appear as a 4th card on the homepage alongside the audio sequencer, card room, and CTCI viewer.

---

## Architecture

A `DistanceController` handles a single `index` action for both `GET` (blank form) and `POST` (geocode + compute). A `DistanceCalculator` service owns the Haversine math. Geocoding is handled server-side by the `geocoder` gem (uses Nominatim/OpenStreetMap by default — free, no API key). The result area is a Turbo Frame for partial-page updates without a full reload.

---

## Layout

Centered card on a light `#ededf6` background matching the homepage. Structure:

- Title: "Distance Calculator"
- Subtitle: "How far is it, as the crow flies?"
- Two stacked labeled inputs: **From** / **To**
- Centered "Calculate Distance" button
- Divider
- Result area (Turbo Frame): `2,451 miles · 3,944 km` + route label (e.g. "New York, NY → Los Angeles, CA")
- Error state (Turbo Frame): inline message if a location can't be geocoded

No map. No sidebar.

---

## Files to Create

| File | Purpose |
|------|---------|
| `app/controllers/distance_controller.rb` | GET/POST `index` action |
| `app/views/distance/index.html.erb` | Form + Turbo Frame result area |
| `app/views/layouts/distance.html.erb` | Light Tailwind layout |
| `app/models/distance_calculator.rb` | Pure Ruby Haversine: `DistanceCalculator.call(lat1, lon1, lat2, lon2)` → `{ miles: Float, km: Float }` |

## Files to Modify

| File | Change |
|------|--------|
| `Gemfile` | Add `gem 'geocoder'` |
| `config/routes.rb` | Add GET and POST `/distance` routes |
| `app/views/pages/home.html.erb` | Add 4th card linking to `/distance` |

---

## Key Design Details

**Input detection:** Each location field accepts either a place name (`"Paris, France"`) or raw `lat,lng` coordinates (`"48.8566,2.3522"`). The controller detects format via regex: `/\A-?\d+\.?\d*,\s*-?\d+\.?\d*\z/` — if it matches, parse directly; otherwise geocode.

**Geocoding:** `Geocoder.search(query).first&.coordinates` — returns `nil` on failure. On failure, render an inline error inside the Turbo Frame. No exceptions bubble up to the user.

**Distance formula:** Haversine on the two coordinate pairs. `DistanceCalculator` is a pure Ruby class with no ActiveRecord dependency, following the `Games::*` pattern already in the codebase.

---

## Existing Patterns to Reuse

- External fetch pattern: `app/controllers/ctci_controller.rb`
- Layout structure: `app/views/layouts/ctci.html.erb`
- Homepage cards: `app/views/pages/home.html.erb`
- Stateless service pattern: `app/models/games/` (class methods, no ActiveRecord)

---

## Tests

- `spec/models/distance_calculator_spec.rb` — verify Haversine against known distances (NYC → LA ≈ 2,451 miles / 3,944 km); coordinate-only path
- `spec/controllers/distance_controller_spec.rb` — GET renders form; POST with valid inputs returns result; POST with unresolvable location returns inline error

---

## Verification Checklist

1. `bundle install` — geocoder installs cleanly
2. `GET /distance` — blank form renders with two labeled inputs
3. `POST /distance` with "New York, NY" + "Los Angeles, CA" → ~2,451 miles / ~3,944 km
4. `POST /distance` with raw `lat,lng` coordinates → correct result, no geocoding call
5. `POST /distance` with gibberish → inline error, no crash
6. Homepage shows 4th card linking to `/distance`
7. `bundle exec rspec spec/` — all tests pass
