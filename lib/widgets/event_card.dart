import 'package:flutter/material.dart';

import '../main.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'common.dart';
import 'star_rating.dart';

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
            text: '${eventDateLabel(event.startsAt)} • ${event.timeLabel}',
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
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
