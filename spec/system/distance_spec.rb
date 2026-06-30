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
