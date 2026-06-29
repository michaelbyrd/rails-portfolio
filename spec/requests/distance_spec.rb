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
