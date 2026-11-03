import 'dart:math' as math;

/// A latitude/longitude pair, used for venue geolocation and the map view.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  bool get isSet => lat != 0 || lng != 0;

  String get label =>
      'Lat ${lat.toStringAsFixed(4)} · Lng ${lng.toStringAsFixed(4)}';

  /// Great-circle distance in kilometres (haversine).
  double distanceKmTo(GeoPoint other) {
    const earthRadiusKm = 6371.0;
    final dLat = _rad(other.lat - lat);
    final dLng = _rad(other.lng - lng);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat)) *
            math.cos(_rad(other.lat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _rad(double degrees) => degrees * math.pi / 180.0;
}

/// A visiting zone used by the "filtrer par zone" requirement: a zone is a
/// centre plus a radius, so the same rule feeds the list filter and the map.
class Zone {
  const Zone({
    required this.key,
    required this.label,
    required this.center,
    required this.radiusKm,
  });

  final String key;
  final String label;
  final GeoPoint center;
  final double radiusKm;

  bool contains(GeoPoint point) => point.distanceKmTo(center) <= radiusKm;
}

const kZones = <Zone>[
  Zone(
    key: 'toutes',
    label: 'Toute la Tunisie',
    center: GeoPoint(35.0, 9.5),
    radiusKm: 400,
  ),
  Zone(
    key: 'grand-tunis',
    label: 'Grand Tunis',
    center: GeoPoint(36.82, 10.22),
    radiusKm: 30,
  ),
  Zone(
    key: 'cap-bon',
    label: 'Cap Bon',
    center: GeoPoint(36.55, 10.75),
    radiusKm: 45,
  ),
  Zone(
    key: 'sahel',
    label: 'Sahel',
    center: GeoPoint(35.85, 10.68),
    radiusKm: 60,
  ),
  Zone(key: 'nord', label: 'Nord', center: GeoPoint(37.05, 9.85), radiusKm: 60),
  Zone(
    key: 'centre',
    label: 'Centre',
    center: GeoPoint(35.55, 9.55),
    radiusKm: 70,
  ),
  Zone(key: 'sud', label: 'Sud', center: GeoPoint(34.10, 9.40), radiusKm: 160),
];

Zone zoneByKey(String key) =>
    kZones.firstWhere((z) => z.key == key, orElse: () => kZones.first);

/// Stylised outline of Tunisia, traced clockwise from the north-west corner.
/// Deliberately coarse — the demo draws the map itself instead of pulling a
/// tile service — but close enough to read as the country.
const kTunisiaOutline = <GeoPoint>[
  GeoPoint(36.95, 8.23),
  GeoPoint(37.24, 8.62),
  GeoPoint(37.45, 8.73),
  GeoPoint(37.25, 9.20),
  GeoPoint(37.10, 9.60),
  GeoPoint(37.27, 9.86),
  GeoPoint(37.40, 9.92),
  GeoPoint(37.30, 10.05),
  GeoPoint(37.10, 10.20),
  GeoPoint(36.95, 10.22),
  GeoPoint(36.85, 10.33),
  GeoPoint(37.00, 10.53),
  GeoPoint(37.05, 10.95),
  GeoPoint(36.83, 11.10),
  GeoPoint(36.60, 10.98),
  GeoPoint(36.42, 10.53),
  GeoPoint(36.25, 10.50),
  GeoPoint(35.98, 10.57),
  GeoPoint(35.83, 10.64),
  GeoPoint(35.78, 10.83),
  GeoPoint(35.60, 10.90),
  GeoPoint(35.47, 11.07),
  GeoPoint(35.20, 10.90),
  GeoPoint(34.95, 10.78),
  GeoPoint(34.74, 10.76),
  GeoPoint(34.40, 10.65),
  GeoPoint(34.05, 10.30),
  GeoPoint(33.88, 10.09),
  GeoPoint(33.95, 10.30),
  GeoPoint(33.85, 10.60),
  GeoPoint(33.79, 10.88),
  GeoPoint(33.30, 11.40),
  GeoPoint(33.13, 11.56),
  GeoPoint(32.10, 11.05),
  GeoPoint(30.95, 10.25),
  GeoPoint(30.78, 9.85),
  GeoPoint(30.42, 9.40),
  GeoPoint(30.25, 9.05),
  GeoPoint(31.20, 8.60),
  GeoPoint(32.10, 8.30),
  GeoPoint(33.30, 8.20),
  GeoPoint(34.60, 8.25),
  GeoPoint(35.50, 8.30),
  GeoPoint(36.30, 8.20),
];

/// Known venue cities with their coordinates and the zone they belong to.
class TunisianCity {
  const TunisianCity(this.name, this.region, {this.point});

  final String name;
  final String region;
  final GeoPoint? point;
}

const kCities = <TunisianCity>[
  TunisianCity('Tunis', 'Grand Tunis', point: GeoPoint(36.8065, 10.1815)),
  TunisianCity('Carthage', 'Tunis Nord', point: GeoPoint(36.8528, 10.3233)),
  TunisianCity(
    'Sidi Bou Saïd',
    'Tunis Nord',
    point: GeoPoint(36.8743, 10.3336),
  ),
  TunisianCity('La Marsa', 'Tunis Nord', point: GeoPoint(36.8740, 10.3470)),
  TunisianCity('Radès', 'Banlieue sud', point: GeoPoint(36.7960, 10.2625)),
  TunisianCity('Nabeul', 'Cap Bon', point: GeoPoint(36.4553, 10.7305)),
  TunisianCity('Bizerte', 'Nord', point: GeoPoint(37.2660, 9.8782)),
  TunisianCity('Sousse', 'Sahel', point: GeoPoint(35.8256, 10.6368)),
  TunisianCity('Kairouan', 'Centre', point: GeoPoint(35.3461, 10.0954)),
  TunisianCity('Sfax', 'Sud', point: GeoPoint(34.7405, 10.7603)),
  TunisianCity('Djerba', 'Archipel', point: GeoPoint(33.8059, 10.8538)),
  TunisianCity('Tozeur', 'Sud-Ouest', point: GeoPoint(33.9405, 8.1309)),
];

GeoPoint? pointForCity(String city) {
  for (final c in kCities) {
    if (c.name == city) return c.point;
  }
  return null;
}

String zoneKeyForCity(String city) {
  final point = pointForCity(city);
  if (point == null) return 'toutes';
  for (final zone in kZones) {
    if (zone.key == 'toutes') continue;
    if (zone.contains(point)) return zone.key;
  }
  return 'toutes';
}
