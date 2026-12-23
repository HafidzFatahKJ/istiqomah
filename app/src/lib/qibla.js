// Arah kiblat: sudut dari utara sejati menuju Ka'bah lewat jarak terpendek.
const KAABA = [21.422487, 39.826206]
const rad = (degrees) => (degrees * Math.PI) / 180

export function qiblaAngle(lat, lon) {
  const difference = rad(KAABA[1] - lon)
  const y = Math.sin(difference) * Math.cos(rad(KAABA[0]))
  const x = Math.cos(rad(lat)) * Math.sin(rad(KAABA[0])) - Math.sin(rad(lat)) * Math.cos(rad(KAABA[0])) * Math.cos(difference)
  return ((Math.atan2(y, x) * 180) / Math.PI + 360) % 360
}
export function distanceTo(lat, lon) {
  const a = Math.sin(rad(KAABA[0] - lat) / 2) ** 2 + Math.cos(rad(lat)) * Math.cos(rad(KAABA[0])) * Math.sin(rad(KAABA[1] - lon) / 2) ** 2
  return 2 * 6371 * Math.asin(Math.sqrt(a))
}
/** Selisih terpendek dari arah HP ke kiblat, -180 sampai 180. Positif berarti putar ke kanan. */
export const turnTo = (heading, angle) => ((angle - heading + 540) % 360) - 180
export const compassName = (angle) => ['utara', 'timur laut', 'timur', 'tenggara', 'selatan', 'barat daya', 'barat', 'barat laut'][Math.round(angle / 45) % 8]
