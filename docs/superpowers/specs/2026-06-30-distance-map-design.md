# Distance Calculator Map Feature

**Date:** 2026-06-30
**Status:** Approved

## Overview

Add an interactive map to the distance calculator page that renders below the result card after a successful calculation. The map shows two pins (one per location) connected by a dashed arc line, using classic OpenStreetMap tiles via Leaflet.js.

## Layout

The map appears only after a result is returned — never on the initial page load. It is positioned below the existing result card, as a separate full-width panel with rounded corners matching the card style. Fixed height of ~280px. The form card itself is unchanged.

The map div lives inside the existing Turbo Frame (`distance_calculator`) so it appears and disappears correctly with each calculation without a full page reload. The map width is capped at 480px to match the card above it. No auto-scroll after render.

## Data Flow

1. User submits the form with two locations.
2. `DistanceController#index` resolves both inputs to coordinates (already does this via `resolve_location`).
3. **New:** the controller retains the resolved coordinates as `@from_coords` and `@to_coords` (each a `[lat, lng]` array) alongside the existing `@result`, `@from_label`, and `@to_label`.
4. The view embeds `@from_coords` and `@to_coords` as `data-` attributes on the map container div.
5. The Stimulus `map_controller` reads those attributes, initializes Leaflet, and renders the map.

## Leaflet Setup

Leaflet `1.9.4` CSS and JS are loaded via CDN links added to `app/views/layouts/distance.html.erb`. This layout is already separate from the main app layout, so the CDN tags are fully scoped to the distance page and have no impact elsewhere.

## Stimulus Controller (`map_controller.js`)

**Values:** `fromLat`, `fromLng`, `toLat`, `toLng` (all float, sourced from data attributes).

**`connect()`:**
- Initializes `L.map()` on the controller's element with `zoomControl: true`, `attributionControl: true`.
- Adds two identical `L.circleMarker()` pins at each coordinate. Uses `#5858c8` (indigo) fill to match the existing UI accent. No default Leaflet image markers — circle markers are pure SVG with no asset dependencies. No click popups.
- Draws an `L.polyline()` between the two coordinates in `#5858c8` with `dashArray: '8, 6'`. Dashed style signals "as the crow flies" rather than a road route.
- Calls `map.fitBounds([fromCoords, toCoords], { padding: [30, 30] })` to auto-zoom to show both pins.
- Caps zoom at 12 after `fitBounds` (`map.setZoom(Math.min(map.getZoom(), 12))`) to prevent absurd street-level zoom when two locations are the same or very close.

**`disconnect()`:**
- Calls `this.map.remove()` to tear down the Leaflet instance. Prevents the "Map container is already initialized" error when Turbo re-renders the frame on a subsequent calculation.

## Styling

The map container uses inline styles in the ERB view (consistent with how the page is styled today):
- `height: 280px`
- `border-radius: 16px`
- `overflow: hidden`
- `margin-top: 1rem` (spacing below the result card)

No new CSS file or class is introduced.

## Testing

The existing system spec (`spec/system/distance_spec.rb`) covers the full geocode → calculate → result flow with a live Nominatim call. One assertion is added to that spec: after a successful distance calculation, verify the map container element is present in the DOM (`page.has_css?('[data-controller="map"]')`). No assertion on Leaflet's internal DOM — that's brittle across versions.

No unit tests are needed — all new server-side behavior is assigning two instance variables that are already computed in the existing `resolve_location` flow.
