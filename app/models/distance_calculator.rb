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
