import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    fromLat: Number,
    fromLng: Number,
    toLat:   Number,
    toLng:   Number
  }

  connect() {
    if (typeof L === 'undefined') {
      console.warn('[map_controller] Leaflet not loaded — map skipped')
      return
    }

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
