import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';

/// A pin drawn on [TunisiaMap]: a labelled marker with its own colour.
class TunisiaPin {
  const TunisiaPin({
    required this.id,
    required this.label,
    required this.point,
    required this.color,
    this.radius = 6,
    this.selected = false,
    this.halo = false,
  });

  final String id;
  final String label;
  final GeoPoint point;
  final Color color;
  final double radius;
  final bool selected;
  final bool halo;
}

/// Hand-drawn, dependency-free map of Tunisia.
///
/// The country is projected by [MapService] and painted with a
/// [CustomPainter] inside an [InteractiveViewer], so pan, zoom and taps work
/// offline. The same widget backs the event map tab and the organiser's
/// location picker.
class TunisiaMap extends StatefulWidget {
  const TunisiaMap({
    super.key,
    required this.pins,
    required this.onTap,
    this.selectedId,
    this.controller,
    this.maxScale = 6,
    this.showLabels = true,
  });

  final List<TunisiaPin> pins;
  final String? selectedId;

  /// Called with the pin that was hit, or `null` plus raw coordinates when the
  /// organiser taps open country.
  final void Function(TunisiaPin? pin, GeoPoint point) onTap;
  final TransformationController? controller;
  final double maxScale;
  final bool showLabels;

  @override
  State<TunisiaMap> createState() => _TunisiaMapState();
}

class _TunisiaMapState extends State<TunisiaMap> {
  final MapService _map = const MapService();
  late final TransformationController _controller =
      widget.controller ?? TransformationController();
  bool _ownsController = false;

  Map<String, Offset> _anchors = const {};
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _reset() => _controller.value = Matrix4.identity();

  void _handleTap(Offset local) {
    TunisiaPin? hit;
    double best = 26;
    for (final pin in widget.pins) {
      final anchor = _anchors[pin.id];
      if (anchor == null) continue;
      final distance = (anchor - local).distance;
      if (distance < best) {
        best = distance;
        hit = pin;
      }
    }
    final point =
        hit?.point ??
        _map.denormalize(local.dx / _size.width, local.dy / _size.height);
    widget.onTap(hit, point);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Fit the whole country inside the slot, keeping real proportions.
        final ratio = _map.aspectRatio;
        var width = constraints.maxWidth;
        var height = width / ratio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * ratio;
        }
        _size = Size(width, height);
        final child = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _handleTap(details.localPosition),
          child: CustomPaint(
            size: _size,
            painter: TunisiaMapPainter(
              map: _map,
              pins: widget.pins,
              showLabels: widget.showLabels,
              onAnchors: (anchors) => _anchors = anchors,
            ),
          ),
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Container(
            color: AppColors.infoSoft,
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    transformationController: _controller,
                    minScale: 1,
                    maxScale: widget.maxScale,
                    boundaryMargin: const EdgeInsets.all(60),
                    child: Center(child: child),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: _MapButton(
                    icon: Icons.replay_rounded,
                    tooltip: 'Recentrer la vue',
                    onPressed: _reset,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: const BorderSide(color: AppColors.hairline),
      ),
      elevation: 1,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 17, color: AppColors.primaryDark),
        ),
      ),
    );
  }
}

/// Paints the sea, the country silhouette and one pin per marker.
class TunisiaMapPainter extends CustomPainter {
  TunisiaMapPainter({
    required this.map,
    required this.pins,
    required this.onAnchors,
    this.showLabels = true,
  });

  final MapService map;
  final List<TunisiaPin> pins;
  final bool showLabels;
  final ValueChanged<Map<String, Offset>> onAnchors;

  String get pinKey => pins.map((p) => '${p.id}:${p.selected}').join(',');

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
    for (final pin in pins) {
      anchors[pin.id] = _project(pin.point, size);
    }
    // Quiet pins first so the selected one paints on top.
    final ordered = [...pins.where((p) => !p.selected)];
    ordered.addAll(pins.where((p) => p.selected));
    for (final pin in ordered) {
      final anchor = anchors[pin.id];
      if (anchor == null) continue;
      _paintPin(canvas, pin, anchor, size);
    }
    onAnchors(anchors);
  }

  void _paintSea(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFCFE3F7), Color(0xFFE4EEFB)],
        ).createShader(Offset.zero & size),
    );

    final ripple = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var i = 0; i < 5; i++) {
      final y = size.height * (0.10 + i * 0.045);
      canvas.drawPath(
        Path()
          ..moveTo(size.width * 0.60, y)
          ..quadraticBezierTo(size.width * 0.72, y - 6, size.width * 0.85, y)
          ..quadraticBezierTo(size.width * 0.94, y + 5, size.width, y - 2),
        ripple,
      );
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
    return path..close();
  }

  void _paintLand(Canvas canvas, Path land) {
    canvas.drawShadow(
      land,
      AppColors.primaryDark.withValues(alpha: 0.25),
      5,
      true,
    );
    canvas.drawPath(
      land,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFBF2), Color(0xFFF6EEDD)],
        ).createShader(land.getBounds()),
    );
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
      ..color = AppColors.inkFaint.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.22 + i * 0.26);
      canvas.drawLine(
        Offset(size.width * 0.2, y),
        Offset(size.width * 0.58, y),
        hairline,
      );
      _paintText(
        canvas,
        const ['NORD', 'CENTRE', 'SUD'][i],
        Offset(size.width * 0.22, y - 12),
        size,
      );
    }

    // The east-west highway linking the four big venue cities of the demo.
    final highway = Path();
    const waypoints = <GeoPoint>[
      GeoPoint(36.85, 10.32),
      GeoPoint(35.83, 10.64),
      GeoPoint(34.74, 10.76),
      GeoPoint(33.88, 10.09),
    ];
    for (var i = 0; i < waypoints.length; i++) {
      final at = _project(waypoints[i], size);
      if (i == 0) {
        highway.moveTo(at.dx, at.dy);
      } else {
        highway.lineTo(at.dx, at.dy);
      }
    }
    canvas.drawPath(
      highway,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.restore();
  }

  void _paintPin(Canvas canvas, TunisiaPin pin, Offset anchor, Size size) {
    final radius = pin.selected ? 9.0 : pin.radius;

    canvas.drawLine(
      anchor - Offset(0, radius + 6),
      anchor,
      Paint()
        ..color = AppColors.ink.withValues(alpha: pin.selected ? 0.75 : 0.35)
        ..strokeWidth = pin.selected ? 2.0 : 1.3,
    );

    final head = anchor - Offset(0, radius + 6 + radius);
    if (pin.halo) {
      canvas.drawCircle(
        head,
        radius + 7,
        Paint()..color = pin.color.withValues(alpha: 0.18),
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
    canvas.drawCircle(head, radius - 1.6, Paint()..color = pin.color);

    if (!showLabels) return;
    _paintText(
      canvas,
      pin.label,
      Offset((head.dx + radius + 4).clamp(2.0, size.width - 40), head.dy - 6),
      size,
      bold: pin.selected,
    );
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset at,
    Size size, {
    bool bold = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: bold ? 10.5 : 9,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: AppColors.ink,
          letterSpacing: bold ? 0 : 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.4);
    painter.paint(canvas, at.translate(0, -painter.height / 2));
  }

  @override
  bool shouldRepaint(TunisiaMapPainter old) =>
      old.pinKey != pinKey || old.showLabels != showLabels;
}
