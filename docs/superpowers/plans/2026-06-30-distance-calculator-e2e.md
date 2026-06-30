# Distance Calculator E2E Tests Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a system (e2e) spec that exercises the full browser flow for the distance calculator page using real Nominatim geocoder calls.

**Architecture:** One new RSpec system spec file with two examples — a happy path that submits city names, waits for the Turbo Frame result, and asserts the returned miles falls within a known range; and an error case that submits a nonsense location and asserts the error message appears.

**Tech Stack:** RSpec 8, Capybara 3.40, Cuprite 0.17 (headless Chrome via Chrome DevTools Protocol)

## Global Constraints

- `type: :system` must be declared explicitly — `infer_spec_type_from_file_location!` is disabled in `spec/rails_helper.rb`
- Cuprite is auto-assigned to all `type: :system` specs via `before(:each, type: :system)` in `spec/support/capybara.rb` — do not configure a driver inside the spec
- Chrome binary must be present at `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`
- Tests make real Nominatim network calls — do not stub `Geocoder`
- Run all specs with `bundle exec rspec`

---

### Task 1: Write and verify the distance calculator system spec

**Files:**
- Create: `spec/system/distance_spec.rb`

**Interfaces:**
- Consumes: `GET/POST /distance` route, `DistanceController#index`, Turbo Frame id `"distance_calculator"`, label text `"From"` / `"To"`, button text `"Calculate Distance"`, error string prefix `"Could not find"`
- Produces: nothing consumed by later tasks

- [ ] **Step 1: Write the failing spec**

Create `spec/system/distance_spec.rb` with this exact content:

```ruby
require "rails_helper"

RSpec.describe "Distance Calculator", type: :system do
  it "calculates the distance between two cities" do
    visit "/distance"
    fill_in "From", with: "New York, NY"
    fill_in "To", with: "Los Angeles, CA"
    click_button "Calculate Distance"

    expect(page).to have_text("miles")

    miles_text = page.text.match(/[\d,]+\.?\d*\s*miles/)&.first
    expect(miles_text).to be_present, "expected miles value in page text, got: #{page.text}"
    miles = miles_text.gsub(",", "").to_f
    expect(miles).to be_between(2200, 2700)
  end

  it "shows an error for an unresolvable location" do
    visit "/distance"
    fill_in "From", with: "xyzzy foobar qwerty 99999"
    fill_in "To", with: "Los Angeles, CA"
    click_button "Calculate Distance"

    expect(page).to have_text("Could not find")
  end
end
```

- [ ] **Step 2: Run the spec to verify both tests are recognized (may fail for runtime reasons, not missing code)**

```bash
bundle exec rspec spec/system/distance_spec.rb --format documentation
```

Expected: 2 examples listed. If Chrome is not found, the error will say `Errno::ENOENT` or `No such file` referencing the Chrome path. If Nominatim is unreachable, the happy path will time out after 10s. Both are environment issues, not code issues.

- [ ] **Step 3: Run the full spec and confirm both pass**

```bash
bundle exec rspec spec/system/distance_spec.rb --format documentation
```

Expected output:
```
Distance Calculator
  calculates the distance between two cities
  shows an error for an unresolvable location

2 examples, 0 failures
```

The happy path makes a live Nominatim request — allow 5–15 seconds for the full run.

- [ ] **Step 4: Commit**

```bash
git add spec/system/distance_spec.rb
git commit -m "feat: add e2e system spec for distance calculator"
```
