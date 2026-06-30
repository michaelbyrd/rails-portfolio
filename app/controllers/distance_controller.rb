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
