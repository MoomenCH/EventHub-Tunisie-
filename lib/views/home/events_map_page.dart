import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../main.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/event_filter.dart';
import '../../widgets/page_header.dart';

/// Interactive map of the geolocated events.
///
/// The country is drawn by hand (CustomPainter over the `MapService`
/// projection) and wrapped in an `InteractiveViewer`, so zoom, pan and tap
/// work offline with zero dependencies.
class EventsMapPage extends StatefulWidget {
  const EventsMapPage({super.key, this.initialZone = 'toutes'});

  final String initialZone;

  @override
  State<EventsMapPage> createState() => _EventsMapPageState();
}

class _EventsMapPageState extends State<EventsMapPage> {
  final TransformationController _transform = TransformationController();
  late String _zone = widget.initialZone;
  AppEvent? _selected;

  /// Where each marker sits, filled in by the layout builder so a tap can be
  /// matched back to its event without re-projecting.
  Map<String, Offset> _anchors = const {};

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _resetView() {
    _transform.value = Matrix4.identity();
    setState(() => _selected = null);
  }

  void _handleTap(Offset local, Size size, List<AppEvent> events) {
    final map = AppScope.of(context).map;
    AppEvent? hit;
    double best = 26;
    for (final event in events) {
      final anchor = _anchors[event.id];
      if (anchor == null) continue;
      final dx = (anchor.dx - local.dx).abs();
      final dy = (anchor.dy - local.dy).abs();
      final distance = math.sqrt(dx * dx + dy * dy);
      if (distance < best) {
        best = distance;
        hit = event;
      }
    }

    if (hit != null) {
      setState(() => _selected = hit);
      return;
    }

    // A tap on open country snaps to the nearest venue city.
    final city = map.nearestCity(
      map.denormalize(local.dx / size.width, local.dy / size.height),
    );
    if (city == null) return;
    final nearby = events.where((e) => e.city == city.name).toList();
    if (nearby.isEmpty) return;
    setState(() => _selected = nearby.first);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final geolocated = state.events.visibleEvents.where((e) => e.isGeolocated).toList();
    final shown = state.map.inZone(geolocated, _zone);
    final selectedLive = _selected == null
        ? null
        : state.events.eventById(_selected!.id);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          PageHeader(
            title: 'Carte des événements',
            subtitle: '${shown.length} événements géolocalisés',
            actions: [
              IconButton(
                onPressed: _resetView,
                icon: const Icon(Icons.center_focus_weak_rounded, size: 21),
                tooltip: 'Recentrer la carte',
              ),
            ],
          ),
          ZoneChips(
            active: _zone,
            onTap: (key) => setState(() {
              _zone = key;
              _selected = null;
            }),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: Container(
                  color: AppColors.infoSoft,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final height = width / state.map.aspectRatio;
                      return InteractiveViewer(
                        transformationController: _transform,
                        minScale: 1,
                        maxScale: 6,
                        boundaryMargin: const EdgeInsets.all(80),
                        child: GestureDetector(
                          onTapUp: (details) => _handleTap(
                            details.localPosition,
                            Size(width, height),
                            shown,
                          ),
                          child: CustomPaint(
                            size: Size(width, height),
                            painter: _TunisiaPainter(
                              map: state.map,
                              events: shown,
                              selected: selectedLive,
                              onAnchors: (anchors) => _anchors = anchors,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          if (selectedLive != null)
            _SelectedEventCard(event: selectedLive, rating: state.events.ratingOf(selectedLive))
          else
            const _MapHint(),
        ],
      ),
    );
  }
}

class _SelectedEventCard extends StatelessWidget {
  const _SelectedEventCard({required this.event, required this.rating});

  final AppEvent event;
  final double rating;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        shadows: AppShadows.floating,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 8),
                StatusTag(status: event.effectiveStatus, dense: true),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  event.effectiveStatus == EventStatus.soldOut
                      ? Icons.lock_rounded
                      : Icons.place_rounded,
                  size: 14,
                  color: AppColors.inkFaint,
                ),
                const SizedBox(width: 5),
                Text(
                  '${event.venue}, ${event.city}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
                ),
                const Spacer(),
                Text(
                  event.isFree ? 'Gratuit' : dt(event.bestPrice),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${eventDateLabel(event.startsAt)} • ${event.timeLabel}   '
              '${rating > 0 ? '★ ${rating.toStringAsFixed(1)}' : 'Nouveau'}',
              style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'Voir l\'événement',
              trailingIcon: Icons.chevron_right_rounded,
              compact: true,
              onPressed: () => Nav.toEvent(context, event),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapHint extends StatelessWidget {
  const _MapHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Row(
        children: [
          const Icon(Icons.touch_app_rounded, size: 15, color: AppColors.inkFaint),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Pincez pour zoomer, glissez pour parcourir le pays et touchez '
              'un repère pour ouvrir l\'événement.',
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hand-drawn map: sea background, country silhouette, then one pin per event.
class _TunisiaPainter extends CustomPainter {
  _TunisiaPainter({
    required this.map,
    required this.events,
    required this.selected,
    required this.onAnchors,
  });

  final MapService map;
  final List<AppEvent> events;
  final AppEvent? selected;
  final ValueChanged<Map<String, Offset>> onAnchors;

  Offset _project(GeoPoint point, Size size) {
    final normalized = map.normalize(point);
    return Offset(normalized.x * size.width, normalized.y * size.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _paintSea(canvas, size);
    final land = _landPath(size);
    _paintLand(canvas, land);
    _paintInland(canvas, size);

    final anchors = <String, Offset>{};
    for (final event in events) {
      anchors[event.id] = _project(event.location, size);
    }
    // Quiet pins first so the selected one paints on top.
    final ordered = [...events.where((e) => e.id != selected?.id)];
    if (selected != null) ordered.add(selected!);
    for (final event in ordered) {
      final anchor = anchors[event.id];
      if (anchor == null) continue;
      _paintPin(canvas, event, anchor, size);
    }
    onAnchors(anchors);
  }

  void _paintSea(Canvas canvas, Size size) {
    final sea = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFCFE3F7), Color(0xFFE4EEFB)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sea);

    final ripple = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var i = 0; i < 5; i++) {
      final y = size.height * (0.10 + i * 0.045);
      final path = Path()
        ..moveTo(size.width * 0.55, y)
        ..quadraticBezierTo(size.width * 0.68, y - 6, size.width * 0.82, y)
        ..quadraticBezierTo(size.width * 0.92, y + 5, size.width, y - 2);
      canvas.drawPath(path, ripple);
    }
  }

  Path _landPath(Size size) {
    final path = Path();
    for (var i = 0; i < kTunisiaOutline.length; i++) {
      final offset = _project(kTunisiaOutline[i], size);
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    path.close();
    return path;
  }

  void _paintLand(Canvas canvas, Path land) {
    canvas.drawShadow(land, AppColors.primaryDark.withValues(alpha: 0.25), 5, true);
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFBF2), Color(0xFFF6EEDD)],
      ).createShader(land.getBounds());
    canvas.drawPath(land, fill);
    canvas.drawPath(
      land,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _paintInland(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipPath(_landPath(size));

    // Latitude bands hint at the Tell / Sahel / Sahara transition.
    final bands = <Color>[
      AppColors.success.withValues(alpha: 0.10),
      AppColors.gold.withValues(alpha: 0.10),
      AppColors.warning.withValues(alpha: 0.14),
    ];
    for (var i = 0; i < bands.length; i++) {
      final top = size.height * (0.06 + i * 0.29);
      canvas.drawRect(
        Rect.fromLTRB(0, top, size.width, top + size.height * 0.29),
        Paint()..color = bands[i],
      );
    }

    final hairline = Paint()
      ..color = AppColors.inkFaint.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (final label in const ['nord', 'centre', 'sud']) {
      final y = size.height * (0.22 + const ['nord', 'centre', 'sud'].indexOf(label) * 0.26);
      canvas.drawLine(Offset(size.width * 0.18, y), Offset(size.width * 0.62, y), hairline);
    }

    final road = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final coastal = Path();
    for (var i = 0; i < kTunisiaOutline.length - 1; i++) {
      final p = _project(kTunisiaOutline[i], size);
      if (i == 0) {
        coastal.moveTo(p.dx, p.dy);
      } else {
        coastal.lineTo(p.dx * 0.94, p.dy * 0.99 + 6);
      }
    }
    canvas.drawPath(coastal, road);
    canvas.restore();
  }

  void _paintPin(Canvas canvas, AppEvent event, Offset anchor, Size size) {
    final isSelected = event.id == selected?.id;
    final colors = AppPalette.heroFor(event.categoryKey);
    final color = event.effectiveStatus == EventStatus.soldOut
        ? AppColors.danger
        : colors.last;
    final radius = isSelected ? 9.0 : event.isFeatured ? 7.5 : 6.0;

    // Stick.
    canvas.drawLine(
      anchor - Offset(0, radius + 6),
      anchor,
      Paint()
        ..color = AppColors.ink.withValues(alpha: isSelected ? 0.75 : 0.35)
        ..strokeWidth = isSelected ? 2.0 : 1.3,
    );

    final head = anchor - Offset(0, radius + 6 + radius);
    if (isSelected) {
      canvas.drawCircle(
        head,
        radius + 6,
        Paint()..color = color.withValues(alpha: 0.18),
      );
    }
    canvas.drawCircle(
      head,
      radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(head, radius - 1.6, Paint()..color = color);

    final label = TextPainter(
      text: TextSpan(
        text: event.city,
        style: TextStyle(
          fontSize: isSelected ? 11 : 9.5,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          color: AppColors.ink,
          backgroundColor: Colors.white.withValues(alpha: 0.72),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(
      canvas,
      Offset(
        (head.dx + radius + 4).clamp(2.0, size.width - label.width - 2),
        head.dy - label.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(_TunisiaPainter old) =>
      old.selected?.id != selected?.id || old.markerKey != markerKey;

  /// Cheap signature of what is on the canvas, so pins only move when the
  /// selection or a seat count actually changed.
  String get markerKey => events.map((e) => '${e.id}:${e.sold}').join(',');
}
