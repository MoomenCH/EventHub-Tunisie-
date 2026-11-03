import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import 'common.dart';
import 'tunisia_map.dart';

/// Location picker used by the event creation form.
///
/// The organiser taps the hand-drawn map to place the venue; the sheet shows
/// the coordinates, the nearest town and the zone the point falls in, so the
/// geo rules (distance, zone filter) stay visible while picking.
class MapPicker extends StatefulWidget {
  const MapPicker({
    super.key,
    this.initial,
    this.title = 'Emplacement de l\'événement',
  });

  final GeoPoint? initial;
  final String title;

  static Future<GeoPoint?> show(
    BuildContext context, {
    GeoPoint? initial,
    String title = 'Emplacement de l\'événement',
  }) {
    return showModalBottomSheet<GeoPoint>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: MapPicker(initial: initial, title: title),
      ),
    );
  }

  @override
  State<MapPicker> createState() => _MapPickerState();
}

class _MapPickerState extends State<MapPicker> {
  final MapService _map = const MapService();
  late GeoPoint _point = widget.initial ?? const GeoPoint(35.83, 10.0);

  @override
  Widget build(BuildContext context) {
    final city = _map.nearestCity(_point);
    final zone = _zoneOf(_point);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: 10),
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Touchez la carte pour placer le lieu de votre événement.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: TunisiaMap(
                maxScale: 8,
                showLabels: false,
                pins: [
                  TunisiaPin(
                    id: 'picked',
                    label: '',
                    point: _point,
                    color: AppColors.primary,
                    radius: 9,
                    selected: true,
                    halo: true,
                  ),
                ],
                onTap: (_, point) => setState(() => _point = point),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _point.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.place_rounded,
                          size: 14,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${city?.name ?? 'Hors zone'} · ${zone.label} · '
                          '${_map.distanceKm(_point, city?.point ?? _point).toStringAsFixed(1)} km du centre',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GhostButton(
                    label:
                        'Aligner sur ${city?.name ?? 'la ville la plus proche'}',
                    icon: Icons.my_location_rounded,
                    compact: true,
                    onPressed: city?.point == null
                        ? () {}
                        : () => setState(() => _point = city!.point!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: 'Annuler',
                    compact: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(
                    label: 'Valider le lieu',
                    icon: Icons.check_rounded,
                    compact: true,
                    onPressed: () => Navigator.of(context).pop(_point),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Zone _zoneOf(GeoPoint point) {
    for (final zone in kZones) {
      if (zone.key != 'toutes' && zone.contains(point)) return zone;
    }
    return zoneByKey('toutes');
  }
}
