import 'dart:math' as math;

import '../models/models.dart';

/// Geometry for the interactive map: the demo draws Tunisia itself, so this
/// service owns the bounding box, the projection and the zone rules.
class MapService {
  const MapService();

  static const double west = 7.33;
  static const double east = 11.61;
  static const double north = 37.55;
  static const double south = 30.23;

  /// Width/height of the drawn frame, so the painter keeps real proportions.
  double get aspectRatio {
    final midLat = (north + south) / 2 * math.pi / 180;
    final kmWide = (east - west) * 111.32 * math.cos(midLat);
    final kmTall = (north - south) * 110.57;
    return kmWide / kmTall;
  }

  /// Normalised position inside the frame: x to the right, y downwards.
  ({double x, double y}) normalize(GeoPoint point) => (
    x: (point.lng - west) / (east - west),
    y: (north - point.lat) / (north - south),
  );

  GeoPoint denormalize(double x, double y) => GeoPoint(
    north - y * (north - south),
    west + x * (east - west),
  );

  List<AppEvent> inZone(List<AppEvent> events, String zoneKey) {
    final zone = zoneByKey(zoneKey);
    if (zone.key == 'toutes') return events;
    return events.where((e) => zone.contains(e.location)).toList();
  }

  double distanceKm(GeoPoint from, GeoPoint to) => from.distanceKmTo(to);

  /// "À 12 km de Tunis" — the proximity line shown on the detail screen.
  String proximityLabel(AppEvent event, {required String fromCity}) {
    final from = pointForCity(fromCity);
    if (from == null) return event.city;
    final km = event.location.distanceKmTo(from);
    if (km < 1) return 'Avec ${event.city}';
    final rounded = km < 100 ? km.round() : (km / 10).round() * 10;
    return 'À $rounded km de $fromCity';
  }

  /// Snaps a free tap on the map to the closest known venue city.
  TunisianCity? nearestCity(GeoPoint point) {
    TunisianCity? best;
    double bestKm = double.infinity;
    for (final city in kCities) {
      final anchor = city.point;
      if (anchor == null) continue;
      final km = point.distanceKmTo(anchor);
      if (km < bestKm) {
        bestKm = km;
        best = city;
      }
    }
    return best;
  }
}
