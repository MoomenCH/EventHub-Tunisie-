import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../theme/app_theme.dart';
import '../../widgets/event_card.dart';
import '../../widgets/event_filter.dart';
import '../../widgets/page_header.dart';
import '../../widgets/responsive.dart';
import '../reservation/cart_page.dart';
import 'events_map_page.dart';

class EventListPage extends StatefulWidget {
  const EventListPage({super.key});

  @override
  State<EventListPage> createState() => _EventsFeedScreenState();
}

class _EventsFeedScreenState extends State<EventListPage> {
  final _search = TextEditingController();
  bool _showPast = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final events = _showPast
        ? state.map.inZone(state.events.pastEvents, state.events.zone)
        : state.events.visibleEvents;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          _FeedHeader(
            search: _search,
            onChanged: (value) => state.events.setQuery(value),
            onCleared: () => state.events.setQuery(''),
          ),
          CategoryStrip(
            active: _showPast ? '' : state.events.category,
            onTap: (key) {
              setState(() => _showPast = false);
              state.events.setCategory(key);
            },
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: QuickFilters(
              window: state.events.window,
              zone: state.events.zone,
              onWindow: state.events.setWindow,
              onZone: state.events.setZone,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: EventFilterBar(
              showPast: _showPast,
              sort: state.events.sort,
              onTogglePast: (value) => setState(() => _showPast = value),
              onSort: state.events.setSort,
            ),
          ),
          Expanded(
            child: events.isEmpty
                ? const NoResultsPlaceholder()
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = Breakpoints.columnsFor(
                        constraints.maxWidth,
                      );
                      if (columns == 1) {
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          itemCount: events.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) =>
                              EventCard(event: events[i]),
                        );
                      }
                      return GridView.builder(
                        key: const ValueKey('event-grid'),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        gridDelegate: feedGridDelegate(columns),
                        itemCount: events.length,
                        itemBuilder: (context, i) =>
                            EventCard(event: events[i]),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FeedHeader extends StatelessWidget {
  const _FeedHeader({
    required this.search,
    required this.onChanged,
    required this.onCleared,
  });

  final TextEditingController search;
  final ValueChanged<String> onChanged;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primarySofter, AppColors.canvas],
        ),
      ),
      child: Column(
        children: [
          PageHeader(
            title: 'Événements',
            subtitle: 'Tunisie en direct',
            showBack: false,
            leading: const CityPicker(compact: true),
            actions: [
              IconButton(
                onPressed: () => Nav.push(context, const CartPage()),
                tooltip: 'Mon panier',
                icon: Badge(
                  isLabelVisible: state.reservations.cart.isNotEmpty,
                  label: Text('${state.reservations.cart.length}'),
                  backgroundColor: AppColors.danger,
                  child: const Icon(Icons.shopping_bag_outlined, size: 21),
                ),
              ),
              IconButton(
                onPressed: () => Nav.push(context, const EventsMapPage()),
                icon: const Icon(Icons.map_outlined, size: 21),
                tooltip: 'Voir la carte',
              ),
              IconButton(
                onPressed: () => ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Aucune nouvelle notification.'),
                    ),
                  ),
                icon: Badge(
                  backgroundColor: AppColors.danger,
                  smallSize: 6,
                  child: const Icon(Icons.notifications_none_rounded, size: 22),
                ),
              ),
              IconButton(
                onPressed: () => state.events.resetFilters(),
                icon: const Icon(Icons.tune_rounded, size: 21),
                tooltip: 'Réinitialiser les filtres',
              ),
            ],
          ),
          SearchField(
            controller: search,
            onChanged: onChanged,
            onCleared: onCleared,
          ),
        ],
      ),
    );
  }
}
