import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../services/services.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../shell/main_shell.dart' show PageHeader;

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
    final events = _showPast ? state.events.pastEvents : state.events.visibleEvents;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          _FeedHeader(
            search: _search,
            onSubmitted: (value) => state.events.setQuery(value),
            onCleared: () => state.events.setQuery(''),
          ),
          _CategoryStrip(active: _showPast ? '' : state.events.category, onTap: (key) {
            setState(() => _showPast = false);
            state.events.setCategory(key);
          }),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: _FilterBar(
              showPast: _showPast,
              sort: state.events.sort,
              onTogglePast: (value) => setState(() => _showPast = value),
              onSort: state.events.setSort,
            ),
          ),
          Expanded(
            child: events.isEmpty
                ? const _NoResults()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: events.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => EventCard(event: events[i]),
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
    required this.onSubmitted,
    required this.onCleared,
  });

  final TextEditingController search;
  final ValueChanged<String> onSubmitted;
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
                onPressed: () => ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Aucune nouvelle notification.')),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              shadows: AppShadows.card,
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, size: 20, color: AppColors.inkFaint),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: search,
                      textInputAction: TextInputAction.search,
                      onChanged: onSubmitted,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        hintText: 'Rechercher un événement...',
                        suffixIcon: search.text.isEmpty
                            ? const Icon(Icons.mic_none_rounded, size: 19)
                            : IconButton(
                                onPressed: () {
                                  search.clear();
                                  onCleared();
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CityPicker extends StatelessWidget {
  const CityPicker({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Padding(
      padding: EdgeInsets.only(left: compact ? 4 : 0, right: 4),
      child: PopupMenuButton<String>(
        tooltip: 'Choisir une ville',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        onSelected: state.events.setCity,
        itemBuilder: (context) => [
          for (final city in kCities)
            PopupMenuItem(
              value: city.name,
              child: Row(
                children: [
                  Icon(
                    city.name == state.events.city
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 17,
                    color: city.name == state.events.city
                        ? AppColors.primary
                        : AppColors.inkFaint,
                  ),
                  const SizedBox(width: 10),
                  Text(city.name, style: const TextStyle(fontSize: 13.5)),
                  const Spacer(),
                  Text(
                    city.region,
                    style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
                  ),
                ],
              ),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                state.events.city == 'Tunis'
                    ? Icons.location_city_rounded
                    : Icons.place_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Text(
                state.events.city,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const Icon(Icons.expand_more_rounded, size: 16, color: AppColors.primaryDark),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.active, required this.onTap});

  final String active;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: kCategories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final category = kCategories[i];
          final selected = category.key == active;
          return GestureDetector(
            key: ValueKey('category-filter-${category.key}'),
            onTap: () => onTap(category.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 170),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.hairline,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    category.icon,
                    size: 15,
                    color: selected ? Colors.white : AppColors.inkSoft,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    category.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.showPast,
    required this.sort,
    required this.onTogglePast,
    required this.onSort,
  });

  final bool showPast;
  final SortLabel sort;
  final ValueChanged<bool> onTogglePast;
  final ValueChanged<SortLabel> onSort;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                for (final entry in {false: 'À vendre', true: 'Passés'}.entries)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => onTogglePast(entry.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 170),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: showPast == entry.key
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: showPast == entry.key
                                ? Colors.white
                                : AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        PopupMenuButton<SortLabel>(
          tooltip: 'Trier',
          position: PopupMenuPosition.under,
          onSelected: onSort,
          itemBuilder: (context) => [
            for (final option in SortLabel.values)
              PopupMenuItem(
                value: option,
                child: Row(
                  children: [
                    Icon(
                      option == sort
                          ? Icons.check_rounded
                          : Icons.sort_rounded,
                      size: 17,
                      color: option == sort
                          ? AppColors.primary
                          : AppColors.inkFaint,
                    ),
                    const SizedBox(width: 9),
                    Text(option.label, style: const TextStyle(fontSize: 13.5)),
                  ],
                ),
              ),
          ],
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                const Icon(Icons.swap_vert_rounded, size: 16, color: AppColors.inkSoft),
                const SizedBox(width: 5),
                Text(
                  sort.label,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Aucun événement trouvé',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Essayez une autre ville, une autre catégorie ou effacez la recherche.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 190,
              child: PrimaryButton(
                label: 'Réinitialiser les filtres',
                icon: Icons.refresh_rounded,
                compact: true,
                onPressed: () => AppScope.of(context).events.resetFilters(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The headline card of the feed: artwork, meta rows, rating and price.
class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event});

  final AppEvent event;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rating = state.events.ratingOf(event);
    final reviews = state.events.reviewCountOf(event);

    return AppCard(
      padding: const EdgeInsets.all(10),
      onTap: () => Nav.toEvent(context, event),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EventHero(
            event: event,
            height: 138,
            price: event.bestPrice,
            favourite: state.events.isFavourite(event.id),
            onFavourite: () => state.events.toggleFavourite(event.id),
          ),
          const SizedBox(height: 11),
          Text(
            event.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 7),
          _MetaRow(
            icon: Icons.calendar_today_rounded,
            text:
                '${eventDateLabel(event.startsAt)} • ${event.timeLabel}',
            accent: relativeDays(event.startsAt),
          ),
          const SizedBox(height: 4),
          _MetaRow(
            icon: Icons.place_rounded,
            text: '${event.venue}, ${event.city}',
          ),
          const SizedBox(height: 9),
          const Divider(height: 1),
          const SizedBox(height: 9),
          Row(
            children: [
              StarRating(rating: rating, size: 14),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  rating == 0
                      ? 'Nouveau'
                      : '${rating.toStringAsFixed(1)} ($reviews avis)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  event.isFree ? 'Gratuit' : dt(event.bestPrice),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: AppShadows.card,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text, this.accent});

  final IconData icon;
  final String text;
  final String? accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.inkFaint),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
          ),
        ),
        if (accent != null)
          Text(
            accent!,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
      ],
    );
  }
}
