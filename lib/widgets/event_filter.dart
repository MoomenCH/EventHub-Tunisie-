import 'package:flutter/material.dart';

import '../models/models.dart';
import '../providers/app_providers.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// City selector used in the feed header: a compact pill opening the list of
/// Tunisian cities with their region.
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
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkFaint,
                    ),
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
              const Icon(
                Icons.expand_more_rounded,
                size: 16,
                color: AppColors.primaryDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal row of category chips.
class CategoryStrip extends StatelessWidget {
  const CategoryStrip({super.key, required this.active, required this.onTap});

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

/// Search box of the feed, with the mic/clear affordances from the mockup.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onCleared,
    this.hint = 'Rechercher un événement...',
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onCleared;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        shadows: AppShadows.card,
        child: Row(
          children: [
            const Icon(
              Icons.search_rounded,
              size: 20,
              color: AppColors.inkFaint,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                onChanged: onChanged,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  hintText: hint,
                  suffixIcon: controller.text.isEmpty
                      ? const Icon(Icons.mic_none_rounded, size: 19)
                      : IconButton(
                          onPressed: () {
                            controller.clear();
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
    );
  }
}

/// Date window and geographic zone, side by side, above the feed.
///
/// The feed and the map share the same zone keys, so a zone chosen here
/// selects the same centre-plus-radius rule on the map.
class QuickFilters extends StatelessWidget {
  const QuickFilters({
    super.key,
    required this.window,
    required this.zone,
    required this.onWindow,
    required this.onZone,
  });

  final DateWindow window;
  final String zone;
  final ValueChanged<DateWindow> onWindow;
  final ValueChanged<String> onZone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (final option in DateWindow.values)
              _FilterChip(
                key: ValueKey('date-filter-${option.name}'),
                icon: Icons.event_rounded,
                label: option.label,
                selected: option == window,
                onTap: () => onWindow(option),
              ),
            const _ChipSeparator(),
            for (final area in kZones)
              _FilterChip(
                key: ValueKey('zone-filter-${area.key}'),
                icon: Icons.public_rounded,
                label: area.label,
                selected: area.key == zone,
                onTap: () => onZone(area.key),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 13),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryDark : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.primaryDark : AppColors.hairline,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : AppColors.inkSoft,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipSeparator extends StatelessWidget {
  const _ChipSeparator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: AppColors.hairline,
    );
  }
}

/// Availability window + sorting controls of the feed.
class EventFilterBar extends StatelessWidget {
  const EventFilterBar({
    super.key,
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
                      option == sort ? Icons.check_rounded : Icons.sort_rounded,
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
                const Icon(
                  Icons.swap_vert_rounded,
                  size: 16,
                  color: AppColors.inkSoft,
                ),
                const SizedBox(width: 5),
                Text(
                  sort.label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Chips for the geographic zones. The map tab and the feed share this row so
/// both filter with the same centre-plus-radius rule.
class ZoneChips extends StatelessWidget {
  const ZoneChips({
    super.key,
    required this.active,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final String active;
  final ValueChanged<String> onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: kZones.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final zone = kZones[i];
          final selected = zone.key == active;
          return GestureDetector(
            key: ValueKey('zone-filter-${zone.key}'),
            onTap: () => onTap(zone.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 170),
              padding: const EdgeInsets.symmetric(horizontal: 13),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryDark : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: selected ? AppColors.primaryDark : AppColors.hairline,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.public_rounded,
                    size: 14,
                    color: selected ? Colors.white : AppColors.inkSoft,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    zone.label,
                    style: TextStyle(
                      fontSize: 12,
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

/// Empty-state shown when no event matches the current filters.
class NoResultsPlaceholder extends StatelessWidget {
  const NoResultsPlaceholder({super.key});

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
