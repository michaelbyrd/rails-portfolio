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
