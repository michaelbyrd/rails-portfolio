# Distance Calculator Map Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add an interactive Leaflet map below the distance result card showing two identical pins connected by a dashed line, using classic OpenStreetMap tiles.

**Architecture:** The Rails controller exposes resolved coordinates as `@from_coords` / `@to_coords`; the view embeds them as Stimulus value attributes on the map container div; a Stimulus controller reads them and initializes Leaflet. Leaflet is loaded via CDN script tags in the distance layout (already isolated from the main app layout).

**Tech Stack:** Leaflet 1.9.4 (unpkg CDN), Stimulus (importmap, already in app), OpenStreetMap tiles.

## Global Constraints

- Leaflet version: `1.9.4` via `https://unpkg.com/leaflet@1.9.4/dist/`
- Tile provider: `https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png`
- Accent color: `#5858c8` — used for pins and line, matches existing UI
- Map container: `height: 280px`, `border-radius: 16px`, `overflow: hidden`, `margin-top: 1rem`, `max-width: 480px`
- Pins: identical `L.circleMarker()`, `radius: 7`, no popups on click
- Line: `L.polyline()`, `dashArray: '8, 6'`
- Zoom cap: `Math.min(map.getZoom(), 12)` applied after `fitBounds`
- Map renders only when `@result` is present (inside the existing Turbo Frame `distance_calculator`)
- System spec assertion: `expect(page).to have_css("[data-controller='map']", wait: 15)`

---

## File Map

| Action | File |
|--------|------|
| Modify | `app/controllers/distance_controller.rb` |
| Modify | `app/views/distance/index.html.erb` |
| Modify | `spec/system/distance_spec.rb` |
| Modify | `app/views/layouts/distance.html.erb` |
| Create | `app/javascript/controllers/map_controller.js` |

---

### Task 1: Expose coordinates from controller, add map div to view, update system spec

**Files:**
- Modify: `app/controllers/distance_controller.rb`
- Modify: `app/views/distance/index.html.erb`
- Modify: `spec/system/distance_spec.rb`

**Interfaces:**
- Produces: `@from_coords` and `@to_coords` (each a `[Float, Float]` array) — set only when `@result` is present
- Produces: `<div data-controller="map" data-map-from-lat-value="…" …>` in the DOM after a successful calculation

- [ ] **Step 1: Add the map container assertion to the system spec**

Replace `spec/system/distance_spec.rb` with:

```ruby
require "rails_helper"

RSpec.describe "Distance Calculator", type: :system do
  it "calculates the distance between two cities" do
    visit "/distance"
    fill_in "From", with: "New York, NY"
    fill_in "To", with: "Los Angeles, CA"
    click_button "Calculate Distance"

    expect(page).to have_text("miles", wait: 15)

    miles_text = page.text.scan(/[\d,]+\.?\d*\s*miles/).first
    expect(miles_text).to be_present, "expected miles value in page text, got: #{page.text}"
    miles = miles_text.gsub(",", "").to_f
    expect(miles).to be_between(2200, 2700)

    expect(page).to have_css("[data-controller='map']", wait: 15)
  end

  it "shows an error for an unresolvable location" do
    visit "/distance"
    fill_in "From", with: "xyzzy foobar qwerty 99999"
    fill_in "To", with: "Los Angeles, CA"
    click_button "Calculate Distance"

    expect(page).to have_text("Could not find", wait: 15)
  end
end
```

- [ ] **Step 2: Run the spec to confirm it fails**

```bash
bundle exec rspec spec/system/distance_spec.rb --format documentation
```

Expected: first example fails with something like `expected to find css "[data-controller='map']"`. Second example still passes.

- [ ] **Step 3: Expose coordinates in the controller**

Replace `app/controllers/distance_controller.rb` with:

```ruby
class DistanceController < ApplicationController
  layout 'distance'

  COORD_PATTERN = /\A\s*-?\d+\.?\d*\s*,\s*-?\d+\.?\d*\s*\z/

  def index
    return unless request.post?

    from_input = params[:from].to_s.strip
    to_input   = params[:to].to_s.strip

    from_coords = resolve_location(from_input)
    to_coords   = resolve_location(to_input)

    if from_coords.nil? || to_coords.nil?
      @error = "Could not find one or both locations. Try being more specific, or enter coordinates (lat, lng)."
    else
      @result      = DistanceCalculator.call(*from_coords, *to_coords)
      @from_label  = from_input
      @to_label    = to_input
      @from_coords = from_coords
      @to_coords   = to_coords
    end
  end

  private

  def resolve_location(input)
    if input.match?(COORD_PATTERN)
      input.split(',').map(&:strip).map(&:to_f)
    else
      Geocoder.search(input).first&.coordinates
    end
  end
end
```

- [ ] **Step 4: Add the map container div to the view**

In `app/views/distance/index.html.erb`, replace the `<% if @result %>` block with:

```erb
<% if @result %>
  <hr class="result-divider">
  <p class="result-numbers">
    <%= number_with_delimiter(@result[:miles]) %> miles
    &middot;
    <%= number_with_delimiter(@result[:km]) %> km
  </p>
  <p class="result-route"><%= @from_label %> &rarr; <%= @to_label %></p>
  <div data-controller="map"
       data-map-from-lat-value="<%= @from_coords[0] %>"
       data-map-from-lng-value="<%= @from_coords[1] %>"
       data-map-to-lat-value="<%= @to_coords[0] %>"
       data-map-to-lng-value="<%= @to_coords[1] %>"
       style="height: 280px; border-radius: 16px; overflow: hidden; margin-top: 1rem; max-width: 480px;">
  </div>
<% elsif @error %>
  <hr class="result-divider">
  <p class="error-message"><%= @error %></p>
<% end %>
```

- [ ] **Step 5: Run the spec — expect it to pass**

```bash
bundle exec rspec spec/system/distance_spec.rb --format documentation
```

Expected: both examples pass. The map div is in the DOM. Leaflet is not yet wired up — that's Task 2.

- [ ] **Step 6: Commit**

```bash
git add app/controllers/distance_controller.rb \
        app/views/distance/index.html.erb \
        spec/system/distance_spec.rb
git commit -m "feat: expose coords from controller and add map container div"
```

---

### Task 2: Load Leaflet via CDN and implement the Stimulus map controller

**Files:**
- Modify: `app/views/layouts/distance.html.erb`
- Create: `app/javascript/controllers/map_controller.js`

**Interfaces:**
- Consumes: `data-map-from-lat-value`, `data-map-from-lng-value`, `data-map-to-lat-value`, `data-map-to-lng-value` attributes on `this.element` (provided by Task 1)
- Consumes: global `L` object from Leaflet CDN — available on `window` because the `<script>` tag loads synchronously before the importmap modules execute

- [ ] **Step 1: Add Leaflet CDN tags to the distance layout**

Replace `app/views/layouts/distance.html.erb` with:

```erb
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Distance Calculator — Michael Byrd</title>
  <%= csrf_meta_tags %>
  <%= csp_meta_tag %>
  <%= stylesheet_link_tag :app, "data-turbo-track": "reload" %>
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" crossorigin=""/>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js" crossorigin=""></script>
  <%= javascript_importmap_tags %>
</head>
<body>
  <%= yield %>
</body>
</html>
```

The Leaflet `<script>` is placed before `javascript_importmap_tags` so `L` is on `window` when Stimulus controllers run.

- [ ] **Step 2: Create the Stimulus map controller**

Create `app/javascript/controllers/map_controller.js`:

```javascript
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    fromLat: Number,
    fromLng: Number,
    toLat:   Number,
    toLng:   Number
  }

  connect() {
    const fromCoords = [this.fromLatValue, this.fromLngValue]
    const toCoords   = [this.toLatValue,   this.toLngValue]

    this.map = L.map(this.element, { zoomControl: true, attributionControl: true })

    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '© <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
      maxZoom: 18
    }).addTo(this.map)

    const pinStyle = {
      radius:      7,
      color:       '#5858c8',
      fillColor:   '#5858c8',
      fillOpacity: 1,
      weight:      2
    }
    L.circleMarker(fromCoords, pinStyle).addTo(this.map)
    L.circleMarker(toCoords,   pinStyle).addTo(this.map)

    L.polyline([fromCoords, toCoords], {
      color:     '#5858c8',
      weight:    2,
      dashArray: '8, 6'
    }).addTo(this.map)

    this.map.fitBounds([fromCoords, toCoords], { padding: [30, 30] })
    this.map.setZoom(Math.min(this.map.getZoom(), 12))
  }

  disconnect() {
    if (this.map) {
      this.map.remove()
      this.map = null
    }
  }
}
```

- [ ] **Step 3: Verify the system spec still passes**

```bash
bundle exec rspec spec/system/distance_spec.rb --format documentation
```

Expected: both examples pass.

- [ ] **Step 4: Start the server and verify the map renders visually**

```bash
bundle exec rails server
```

Navigate to `http://localhost:3000/distance`, enter "New York, NY" and "Los Angeles, CA", click Calculate Distance. Verify:
- The map appears below the result text
- Two identical indigo pins are visible
- A dashed indigo line connects them
- The map auto-zooms to show both pins
- Submitting the form a second time removes the old map and renders a fresh one without errors in the browser console

- [ ] **Step 5: Commit**

```bash
git add app/views/layouts/distance.html.erb \
        app/javascript/controllers/map_controller.js
git commit -m "feat: add Leaflet map to distance calculator result"
```
