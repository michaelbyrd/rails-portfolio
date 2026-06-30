# Distance Calculator Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a "distance as the crow flies" mini-app that takes two locations (place names or coordinates) and returns the great-circle distance in miles and kilometers.

**Architecture:** A `DistanceController` handles GET (blank form) and POST (geocode + compute) on `/distance`. A stateless `DistanceCalculator` service runs Haversine math. The `geocoder` gem resolves place names to coordinates via Nominatim (free, no API key). The result area is a Turbo Frame so only the result section swaps on submit.

**Tech Stack:** Rails 8.1, Turbo Frames, geocoder gem (Nominatim), RSpec request + model specs.

## Global Constraints

- Ruby/Rails 8.1 — no monkey-patching, no new initializers unless required
- No Node/bundler — all JS via importmap; no new JS files needed for this feature
- No API keys — geocoder uses Nominatim by default (free, requires only valid User-Agent in production)
- Light professional visual style — `#ededf6` background, Plus Jakarta Sans font, matching the homepage aesthetic
- Follow existing mini-app pattern: own controller, own layout, own view directory

---

## File Map

| Action | File | Responsibility |
|--------|------|----------------|
| Create | `app/models/distance_calculator.rb` | Pure Ruby Haversine formula |
| Create | `app/controllers/distance_controller.rb` | GET/POST index, geocoding, error handling |
| Create | `app/views/layouts/distance.html.erb` | Minimal HTML shell with importmap tags |
| Create | `app/views/distance/index.html.erb` | Form + Turbo Frame result area |
| Create | `spec/models/distance_calculator_spec.rb` | Unit tests for Haversine |
| Create | `spec/requests/distance_spec.rb` | Request tests for controller paths |
| Modify | `Gemfile` | Add geocoder gem |
| Modify | `config/routes.rb` | Add GET/POST /distance routes |
| Modify | `app/views/pages/home.html.erb` | Add 4th homepage card |

---

### Task 1: Add geocoder gem

**Files:**
- Modify: `Gemfile`

- [ ] **Step 1: Add the gem**

Open `Gemfile`. After the `gem "jbuilder"` line, add:

```ruby
gem "geocoder"
```

- [ ] **Step 2: Install**

```bash
bundle install
```

Expected: output includes `Fetching geocoder` and ends with `Bundle complete!`

- [ ] **Step 3: Commit**

```bash
git add Gemfile Gemfile.lock
git commit -m "chore: add geocoder gem"
```

---

### Task 2: DistanceCalculator service

**Files:**
- Create: `app/models/distance_calculator.rb`
- Create: `spec/models/distance_calculator_spec.rb`

**Produces:** `DistanceCalculator.call(lat1, lon1, lat2, lon2)` → `{ miles: Float, km: Float }`

- [ ] **Step 1: Write the failing spec**

Create `spec/models/distance_calculator_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe DistanceCalculator do
  describe ".call" do
    it "returns approximate miles and km for NYC to LA" do
      result = DistanceCalculator.call(40.7128, -74.0060, 34.0522, -118.2437)
      expect(result[:miles]).to be_within(15).of(2451)
      expect(result[:km]).to be_within(25).of(3944)
    end

    it "returns 0.0 for identical coordinates" do
      result = DistanceCalculator.call(40.7128, -74.0060, 40.7128, -74.0060)
      expect(result[:miles]).to eq(0.0)
      expect(result[:km]).to eq(0.0)
    end
  end
end
```

- [ ] **Step 2: Run the spec to confirm it fails**

```bash
bundle exec rspec spec/models/distance_calculator_spec.rb
```

Expected: 2 examples, 2 failures — `uninitialized constant DistanceCalculator`

- [ ] **Step 3: Implement the service**

Create `app/models/distance_calculator.rb`:

```ruby
class DistanceCalculator
  EARTH_RADIUS_MILES = 3958.8
  EARTH_RADIUS_KM    = 6371.0

  def self.call(lat1, lon1, lat2, lon2)
    lat1_r = lat1 * Math::PI / 180
    lat2_r = lat2 * Math::PI / 180
    dlat   = (lat2 - lat1) * Math::PI / 180
    dlon   = (lon2 - lon1) * Math::PI / 180

    a = Math.sin(dlat / 2)**2 +
        Math.cos(lat1_r) * Math.cos(lat2_r) * Math.sin(dlon / 2)**2
    c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))

    { miles: (EARTH_RADIUS_MILES * c).round(1),
      km:    (EARTH_RADIUS_KM    * c).round(1) }
  end
end
```

- [ ] **Step 4: Run the spec to confirm it passes**

```bash
bundle exec rspec spec/models/distance_calculator_spec.rb
```

Expected: 2 examples, 0 failures

- [ ] **Step 5: Commit**

```bash
git add app/models/distance_calculator.rb spec/models/distance_calculator_spec.rb
git commit -m "feat: add DistanceCalculator with Haversine formula"
```

---

### Task 3: Distance page — routes, controller, layout, view

**Files:**
- Create: `spec/requests/distance_spec.rb`
- Modify: `config/routes.rb`
- Create: `app/controllers/distance_controller.rb`
- Create: `app/views/layouts/distance.html.erb`
- Create: `app/views/distance/index.html.erb`

**Consumes:** `DistanceCalculator.call` from Task 2.

- [ ] **Step 1: Write the failing request spec**

Create `spec/requests/distance_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe "Distance", type: :request do
  describe "GET /distance" do
    it "renders the form" do
      get distance_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Distance Calculator")
      expect(response.body).to include("How far is it")
    end
  end

  describe "POST /distance" do
    context "with valid location names" do
      before do
        nyc = double("GeocoderResult", coordinates: [40.7128, -74.0060])
        la  = double("GeocoderResult", coordinates: [34.0522, -118.2437])
        allow(Geocoder).to receive(:search).with("New York, NY").and_return([nyc])
        allow(Geocoder).to receive(:search).with("Los Angeles, CA").and_return([la])
      end

      it "shows miles and km in the response" do
        post distance_path, params: { from: "New York, NY", to: "Los Angeles, CA" }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("miles")
        expect(response.body).to include("km")
        expect(response.body).to include("New York, NY")
        expect(response.body).to include("Los Angeles, CA")
      end
    end

    context "with coordinate strings" do
      it "calculates without calling Geocoder" do
        expect(Geocoder).not_to receive(:search)
        post distance_path, params: { from: "40.7128, -74.0060", to: "34.0522, -118.2437" }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("miles")
        expect(response.body).to include("km")
      end
    end

    context "with an unresolvable location" do
      before do
        allow(Geocoder).to receive(:search).and_return([])
      end

      it "shows an inline error message" do
        post distance_path, params: { from: "xyzqwerty123abc", to: "Los Angeles, CA" }
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Could not find")
      end
    end
  end
end
```

- [ ] **Step 2: Run to confirm it fails**

```bash
bundle exec rspec spec/requests/distance_spec.rb
```

Expected: failures — `undefined method 'distance_path'` (route doesn't exist yet)

- [ ] **Step 3: Add routes**

Open `config/routes.rb`. After the ctci route, add:

```ruby
get  '/distance', to: 'distance#index', as: :distance
post '/distance', to: 'distance#index'
```

Final routes file:

```ruby
Rails.application.routes.draw do
  root "pages#home"

  get "up" => "rails/health#show", as: :rails_health_check

  get  '/ctci',              to: 'ctci#index',          as: :ctci

  get  '/distance',          to: 'distance#index',      as: :distance
  post '/distance',          to: 'distance#index'

  get '/card_room',       to: 'card_room#index', as: :card_room
  get '/card_room/:slug', to: 'card_room#show',  as: :card_room_table

  get  '/audio',             to: 'audio#index',        as: :audio
  get  '/audio/new',         to: 'audio#new_song',     as: :audio_new
  post '/audio/songs',       to: 'audio/songs#create', as: :audio_songs
  get  '/audio/songs/:slug', to: 'audio/songs#show',   as: :audio_song
end
```

- [ ] **Step 4: Create the controller**

Create `app/controllers/distance_controller.rb`:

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
      @result     = DistanceCalculator.call(*from_coords, *to_coords)
      @from_label = from_input
      @to_label   = to_input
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

- [ ] **Step 5: Create the layout**

Create `app/views/layouts/distance.html.erb`:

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
  <%= javascript_importmap_tags %>
</head>
<body>
  <%= yield %>
</body>
</html>
```

- [ ] **Step 6: Create the view**

Create `app/views/distance/index.html.erb`:

```erb
<style>
  @import url('https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap');

  .distance-page {
    min-height: 100vh;
    background: #ededf6;
    font-family: 'Plus Jakarta Sans', sans-serif;
    color: #0d0f1a;
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 3rem 1.5rem;
  }

  .distance-inner {
    width: 100%;
    max-width: 480px;
    display: flex;
    flex-direction: column;
    gap: 1.5rem;
  }

  .back-link {
    font-size: 0.8rem;
    font-weight: 600;
    color: #6b6e84;
    text-decoration: none;
    letter-spacing: 0.02em;
  }

  .back-link:hover { color: #0d0f1a; }

  .distance-card {
    background: #fff;
    border-radius: 20px;
    padding: 2rem;
    box-shadow: 0 4px 24px rgba(80, 80, 140, 0.08);
  }

  .distance-title {
    font-size: 1.5rem;
    font-weight: 800;
    color: #0d0f1a;
    letter-spacing: -0.02em;
    margin-bottom: 0.25rem;
  }

  .distance-subtitle {
    font-size: 0.9rem;
    color: #6b6e84;
    margin-bottom: 1.75rem;
  }

  .field-group { margin-bottom: 1.25rem; }

  .field-label {
    display: block;
    font-size: 0.8rem;
    font-weight: 700;
    color: #0d0f1a;
    letter-spacing: 0.04em;
    text-transform: uppercase;
    margin-bottom: 0.5rem;
  }

  .field-input {
    width: 100%;
    border: 1.5px solid #dddde8;
    border-radius: 10px;
    padding: 0.65rem 0.9rem;
    font-size: 0.9rem;
    font-family: inherit;
    color: #0d0f1a;
    background: #fafafc;
    box-sizing: border-box;
    transition: border-color 0.15s ease;
    outline: none;
  }

  .field-input:focus { border-color: #5858c8; background: #fff; }

  .submit-btn {
    width: 100%;
    background: #0d0f1a;
    color: #fff;
    border: none;
    border-radius: 10px;
    padding: 0.75rem;
    font-size: 0.9rem;
    font-weight: 700;
    font-family: inherit;
    cursor: pointer;
    margin-top: 0.5rem;
    transition: opacity 0.15s ease;
  }

  .submit-btn:hover { opacity: 0.85; }

  .result-divider {
    border: none;
    border-top: 1.5px solid #ededf6;
    margin: 1.5rem 0;
  }

  .result-numbers {
    font-size: 1.6rem;
    font-weight: 800;
    color: #0d0f1a;
    letter-spacing: -0.02em;
    margin-bottom: 0.35rem;
  }

  .result-route {
    font-size: 0.85rem;
    color: #6b6e84;
  }

  .error-message {
    font-size: 0.875rem;
    color: #c0392b;
  }
</style>

<div class="distance-page">
  <div class="distance-inner">

    <%= link_to "← Home", root_path, class: "back-link" %>

    <div class="distance-card">
      <h1 class="distance-title">Distance Calculator</h1>
      <p class="distance-subtitle">How far is it, as the crow flies?</p>

      <%= turbo_frame_tag "distance_calculator" do %>

        <%= form_with url: distance_path, method: :post do |f| %>
          <div class="field-group">
            <%= f.label :from, "From", class: "field-label" %>
            <%= f.text_field :from,
                value: params[:from],
                placeholder: "New York, NY  or  40.7128, -74.0060",
                class: "field-input",
                autocomplete: "off" %>
          </div>

          <div class="field-group">
            <%= f.label :to, "To", class: "field-label" %>
            <%= f.text_field :to,
                value: params[:to],
                placeholder: "Los Angeles, CA  or  34.0522, -118.2437",
                class: "field-input",
                autocomplete: "off" %>
          </div>

          <%= f.submit "Calculate Distance", class: "submit-btn" %>
        <% end %>

        <% if @result %>
          <hr class="result-divider">
          <p class="result-numbers">
            <%= number_with_delimiter(@result[:miles]) %> miles
            &middot;
            <%= number_with_delimiter(@result[:km]) %> km
          </p>
          <p class="result-route"><%= @from_label %> &rarr; <%= @to_label %></p>
        <% elsif @error %>
          <hr class="result-divider">
          <p class="error-message"><%= @error %></p>
        <% end %>

      <% end %>
    </div>

  </div>
</div>
```

- [ ] **Step 7: Run the full spec to confirm all tests pass**

```bash
bundle exec rspec spec/requests/distance_spec.rb spec/models/distance_calculator_spec.rb
```

Expected: 5 examples, 0 failures

- [ ] **Step 8: Run the full suite to check for regressions**

```bash
bundle exec rspec
```

Expected: all passing

- [ ] **Step 9: Commit**

```bash
git add config/routes.rb app/controllers/distance_controller.rb \
        app/views/layouts/distance.html.erb app/views/distance/index.html.erb \
        spec/requests/distance_spec.rb
git commit -m "feat: add distance calculator page"
```

---

### Task 4: Homepage card

**Files:**
- Modify: `app/views/pages/home.html.erb`

- [ ] **Step 1: Add the card CSS**

Open `app/views/pages/home.html.erb`. Inside the `<style>` block, after the `.card-ctci` rule (line ~94), add:

```css
.card-distance { background: #d4c8e8; border-color: #c4b8d8; }
```

- [ ] **Step 2: Add the card HTML**

Inside the `.project-grid` div, after the ctci card `<% end %>` (after line ~163), add:

```erb
<%= link_to distance_path, class: "project-card card-distance" do %>
  <div class="card-icon">🗺️</div>
  <div class="card-title">Distance Calculator</div>
  <p class="card-desc">Enter two places and get the straight-line distance. As the crow flies.</p>
  <span class="card-link">Open →</span>
<% end %>
```

- [ ] **Step 3: Verify routes**

```bash
bundle exec rails routes | grep distance
```

Expected:

```
distance  GET   /distance(.:format)  distance#index
          POST  /distance(.:format)  distance#index
```

- [ ] **Step 4: Run the full test suite**

```bash
bundle exec rspec
```

Expected: all passing

- [ ] **Step 5: Commit**

```bash
git add app/views/pages/home.html.erb
git commit -m "feat: add distance calculator to homepage"
```
