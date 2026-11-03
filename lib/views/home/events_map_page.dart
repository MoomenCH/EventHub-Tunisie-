import 'package:flutter/material.dart';

import '../../main.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/event_filter.dart';
import '../../widgets/page_header.dart';
import '../../widgets/responsive.dart';
import '../../widgets/tunisia_map.dart';

/// Interactive map of the geolocated events, filtered by zone.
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

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final geolocated = state.events.visibleEvents
        .where((e) => e.isGeolocated)
        .toList();
    final shown = state.map.inZone(geolocated, _zone);
    final selectedLive = _selected == null
        ? null
        : state.events.eventById(_selected!.id);

    final header = Column(
      children: [
        PageHeader(
          title: 'Carte des événements',
          subtitle: '${shown.length} événements géolocalisés',
          actions: [
            IconButton(
              onPressed: () {
                _transform.value = Matrix4.identity();
                setState(() => _selected = null);
              },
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
      ],
    );

    final mapArea = Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: shown.isEmpty
          ? const NoResultsPlaceholder()
          : TunisiaMap(
              controller: _transform,
              pins: [
                for (final event in shown)
                  TunisiaPin(
                    id: event.id,
                    label: event.city,
                    point: event.location,
                    color: _pinColor(event),
                    radius: event.isFeatured ? 7.5 : 6,
                    selected: event.id == selectedLive?.id,
                    halo: event.id == selectedLive?.id,
                  ),
              ],
              onTap: (pin, _) {
                if (pin == null) return;
                setState(
                  () => _selected = shown.firstWhere((e) => e.id == pin.id),
                );
              },
            ),
    );

    final sidePanel = selectedLive != null
        ? _SelectedEventCard(
            event: selectedLive,
            rating: state.events.ratingOf(selectedLive),
          )
        : const _MapHint();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      // On a wide window the map keeps its square-ish shape and the selected
      // event moves beside it instead of under it.
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < kDesktopBreakpoint) {
            return Column(
              children: [
                header,
                Expanded(child: mapArea),
                sidePanel,
              ],
            );
          }
          return Column(
            children: [
              header,
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: mapArea),
                    SizedBox(
                      width: 340,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: sidePanel,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

Color _pinColor(AppEvent event) {
  if (event.effectiveStatus == EventStatus.soldOut) return AppColors.danger;
  if (event.effectiveStatus == EventStatus.almostFull) return AppColors.warning;
  return AppPalette.heroFor(event.categoryKey).last;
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
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusTag(status: event.effectiveStatus, dense: true),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.place_rounded,
                  size: 14,
                  color: AppColors.inkFaint,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${event.venue}, ${event.city}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
                Text(
                  rating > 0 ? '★ ${rating.toStringAsFixed(1)}' : 'Nouveau',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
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
              '${eventDateLabel(event.startsAt)} • ${event.timeLabel} • '
              '${zoneByKey(event.zoneKey).label}',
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
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Row(
        children: [
          Icon(Icons.touch_app_rounded, size: 15, color: AppColors.inkFaint),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Pincez pour zoomer, glissez pour parcourir le pays et touchez '
              'un repère pour ouvrir l\'événement.',
              style: TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}
