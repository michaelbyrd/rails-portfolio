# Distance Calculator E2E Test Design

**Date:** 2026-06-30
**Scope:** System (e2e) tests for the `/distance` page

## Context

The distance calculator already has model specs (Haversine math) and request specs (controller logic with stubbed geocoder). What's missing is an end-to-end system test that exercises the full browser flow: form submission → real Nominatim geocoder call → Turbo Frame result rendered in-page. The goal is to verify that city name input actually resolves through the geocoder configuration and produces a plausible distance.

## Feature Summary

- Route: `GET /POST /distance` → `DistanceController#index`
- Accepts city names (geocoded via Nominatim) or raw `lat,lng` coordinates
- Returns distance in miles and km via `DistanceCalculator.call` (Haversine)
- Result rendered inside a `turbo_frame_tag "distance_calculator"` (in-place update, no full page reload)
- Error message shown if geocoding returns nil

## Test File

`spec/system/distance_spec.rb`

Must declare `type: :system` explicitly (`infer_spec_type_from_file_location!` is disabled). The existing `before(:each, type: :system)` hook in `spec/support/capybara.rb` automatically assigns the Cuprite (headless Chrome) driver.

## Test Cases

### 1. Happy path — city names with real geocoder

```ruby
it "calculates the distance between two cities" do
  visit "/distance"
  fill_in "From", with: "New York, NY"
  fill_in "To", with: "Los Angeles, CA"
  click_button "Calculate Distance"

  expect(page).to have_text("miles")

  miles_text = page.text.match(/[\d,]+\.?\d*\s*miles/)&.first
  miles = miles_text&.gsub(",", "")&.to_f
  expect(miles).to be_between(2200, 2700)
end
```

- Makes a real Nominatim network call — proves geocoder config is working
- `have_text("miles")` is the Capybara wait point for the Turbo Frame update (10s timeout configured)
- Range 2,200–2,700 miles accommodates geocoding variance around the real NYC→LA distance (~2,451 miles)

### 2. Error case — unresolvable location

```ruby
it "shows an error for an unresolvable location" do
  visit "/distance"
  fill_in "From", with: "xyzzy foobar qwerty 99999"
  fill_in "To", with: "Los Angeles, CA"
  click_button "Calculate Distance"

  expect(page).to have_text("Could not find")
end
```

- Nominatim returns empty results for the nonsense string, triggering the controller's `@error` path
- No stubbing needed

## Approach Decisions

| Decision | Choice | Reason |
|---|---|---|
| Geocoder | Real network calls | Goal is to verify geocoder config works, not just UI |
| Happy path assertion | Range-based miles check | Meaningful verification without brittleness from minor coord variance |
| Error case | Nonsense input string | Naturally triggers nil geocoder result without stubs |
| Driver | Cuprite (existing) | Already configured for all `type: :system` specs |

## Verification

Run with: `bundle exec rspec spec/system/distance_spec.rb`

Expected: 2 examples, 0 failures. Happy path will make a live Nominatim request (~1–2s latency).
