import 'dart:math';

// Arah kiblat: sudut dari utara sejati menuju Ka'bah lewat jarak terpendek.
const _lat = 21.422487, _lon = 39.826206;
double _rad(double degrees) => degrees * pi / 180;

double qiblaAngle(double lat, double lon) {
  final difference = _rad(_lon - lon);
  final y = sin(difference) * cos(_rad(_lat));
  final x = cos(_rad(lat)) * sin(_rad(_lat)) - sin(_rad(lat)) * cos(_rad(_lat)) * cos(difference);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

double distanceTo(double lat, double lon) {
  final a = pow(sin(_rad(_lat - lat) / 2), 2) + cos(_rad(lat)) * cos(_rad(_lat)) * pow(sin(_rad(_lon - lon) / 2), 2);
  return 2 * 6371 * asin(sqrt(a));
}

/// Selisih terpendek dari arah HP ke kiblat, -180 sampai 180. Positif berarti putar ke kanan.
double turnTo(double heading, double angle) => (angle - heading + 540) % 360 - 180;
String compassName(double angle) => const ['utara', 'timur laut', 'timur', 'tenggara', 'selatan', 'barat daya', 'barat', 'barat laut'][(angle / 45).round() % 8];
