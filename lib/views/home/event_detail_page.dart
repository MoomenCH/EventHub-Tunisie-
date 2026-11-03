import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/report_sheet.dart';
import '../../widgets/star_rating.dart';
import '../reservation/cart_page.dart';
import '../user/my_reviews_page.dart' show ReviewTile, MyReviewsPage;

class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.event});

  final AppEvent event;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Re-read from the store so sold-seat updates land after a booking.
    final live = state.events.eventById(event.id) ?? event;
    final rating = state.events.ratingOf(live);
    final reviewCount = state.events.reviewCountOf(live);
    final reviews = state.reviews.reviewsFor(live.id);
    final status = live.effectiveStatus;
    final bookable =
        status != EventStatus.past &&
        status != EventStatus.soldOut &&
        status != EventStatus.draft;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: CustomScrollView(
        slivers: [
          _DetailAppBar(event: live),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            sliver: SliverList.list(
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    CategoryTag(categoryKey: live.categoryKey),
                    StatusTag(status: status),
                    Tag(
                      label: '${live.remaining} places restantes',
                      icon: Icons.confirmation_number_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  live.title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  live.headliner.isEmpty ? live.tagline : live.headliner,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.calendar_today_rounded,
                        overline: 'Date et heure',
                        title:
                            '${eventDateLabel(live.startsAt)} • ${live.timeLabel}',
                        caption: 'Ouverture des portes 1h30 avant',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.place_rounded,
                        overline: 'Lieu du spectacle',
                        title: '${live.venue}, ${live.city}',
                        caption: 'Voir l\'itinéraire',
                        captionIsLink: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(0),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Cell(
                          label: 'Tarif',
                          value: live.isFree ? 'Gratuit' : dt(live.bestPrice),
                          caption: 'Par place',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 58,
                        color: AppColors.hairline,
                      ),
                      Expanded(
                        child: _Cell(
                          label: 'Disponibilité',
                          value: '${live.remaining}',
                          caption: 'places restantes',
                          icon: Icons.event_available_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'À propos de l\'événement'),
                const SizedBox(height: 10),
                Text(
                  live.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (live.highlights.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final highlight in live.highlights)
                        Tag(label: highlight, icon: Icons.check_circle_rounded),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                const SectionHeader(title: 'Localisation'),
                const SizedBox(height: 10),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 158,
                        width: double.infinity,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppRadius.lg),
                          ),
                          child: CustomPaint(
                            painter: _MapPainter(seed: live.id.hashCode),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.place_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    live.venue,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    live.address,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Tag(
                              label: 'Itinéraire',
                              icon: Icons.directions_rounded,
                              dense: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('report-event'),
                    onPressed: () => ReportSheet.show(context, live),
                    icon: const Icon(Icons.flag_outlined, size: 15),
                    label: const Text('Signaler une erreur sur cet événement'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.inkFaint,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: 'Avis ($reviewCount)',
                  action: Row(
                    children: [
                      Text(
                        rating == 0 ? '—' : rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const Text(
                        ' / 5.0',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (reviewCount > 0)
                  AppCard(
                    child: Row(
                      children: [
                        Text(
                          rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              StarRating(rating: rating),
                              const SizedBox(height: 4),
                              Text(
                                '$reviewCount avis vérifiés • ${live.city}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                if (reviews.isEmpty)
                  AppCard(
                    child: Text(
                      'Aucun avis pour le moment. Soyez la première personne '
                      'à partager votre expérience.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  for (final review in reviews.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ReviewTile(review: review, showEvent: false),
                    ),
                if (reviews.length > 3)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => Nav.push(context, const MyReviewsPage()),
                      icon: const Icon(
                        Icons.format_list_bulleted_rounded,
                        size: 17,
                      ),
                      label: Text('Voir les $reviewCount avis'),
                    ),
                  ),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BookBar(
        event: live,
        enabled: bookable,
        onAddToCart: () {
          final tier = live.seatTiers.isNotEmpty
              ? live.seatTiers.first
              : SeatTier(
                  label: 'Plein tarif',
                  price: live.bestPrice,
                  remaining: live.remaining,
                );
          state.reservations.addToCart(live, tier);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('« ${live.title} » ajouté au panier.'),
                action: SnackBarAction(
                  label: 'Voir',
                  onPressed: () => Nav.push(context, const CartPage()),
                ),
              ),
            );
        },
        onBook: () async {
          final booking = await Nav.toPayment(context, live);
          if (booking != null && context.mounted) {
            await Nav.toTicket(context, booking);
          }
        },
      ),
    );
  }
}

class _DetailAppBar extends StatelessWidget {
  const _DetailAppBar({required this.event});

  final AppEvent event;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return SliverAppBar(
      expandedHeight: 250,
      pinned: true,
      backgroundColor: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      leading: _CircleAction(
        icon: Icons.arrow_back_rounded,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Opacity(
        opacity: 0,
        child: Text(
          event.title,
          style: const TextStyle(color: Colors.transparent),
        ),
      ),
      actions: [
        _CircleAction(
          icon: state.events.isFavourite(event.id)
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          color: state.events.isFavourite(event.id) ? AppColors.danger : null,
          onPressed: () => state.events.toggleFavourite(event.id),
        ),
        _CircleAction(
          icon: Icons.ios_share_rounded,
          onPressed: () => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text('Lien copié : eventhub.tn/${event.id}')),
            ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12, left: 4),
          child: Avatar(initials: state.auth.user?.initials ?? 'E', size: 34),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            EventHero(event: event, height: 250, badges: false),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x55000000),
                    Colors.transparent,
                    Color(0x66000000),
                  ],
                  stops: [0, 0.45, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  const Tag(
                    label: 'Billetterie officielle',
                    icon: Icons.shield_rounded,
                    dense: true,
                    solid: true,
                    foreground: AppColors.primary,
                  ),
                  Tag(
                    label: '${event.sold} / ${event.capacity} vendus',
                    icon: Icons.groups_rounded,
                    dense: true,
                    solid: true,
                    foreground: AppColors.ink,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: Colors.white.withValues(alpha: 0.9),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 19, color: color ?? AppColors.ink),
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.overline,
    required this.title,
    required this.caption,
    this.captionIsLink = false,
  });

  final IconData icon;
  final String overline;
  final String title;
  final String caption;
  final bool captionIsLink;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  overline.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: TextStyle(
              fontSize: 11,
              color: captionIsLink ? AppColors.primary : AppColors.inkSoft,
              fontWeight: captionIsLink ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.value,
    required this.caption,
    this.icon,
  });

  final String label;
  final String value;
  final String caption;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  caption,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          if (icon != null)
            Icon(
              icon,
              size: 20,
              color: AppColors.primary.withValues(alpha: 0.6),
            ),
        ],
      ),
    );
  }
}

class _BookBar extends StatelessWidget {
  const _BookBar({
    required this.event,
    required this.enabled,
    required this.onBook,
    required this.onAddToCart,
  });

  final AppEvent event;
  final bool enabled;
  final VoidCallback onBook;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
        boxShadow: AppShadows.floating,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'À partir de',
                    style: TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
                  ),
                  Text(
                    event.isFree ? 'Gratuit' : dt(event.bestPrice),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              if (enabled)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GhostButton(
                    key: const ValueKey('add-to-cart'),
                    label: 'Panier',
                    icon: Icons.shopping_bag_outlined,
                    expand: false,
                    compact: true,
                    onPressed: onAddToCart,
                  ),
                ),
              Expanded(
                child: enabled
                    ? PrimaryButton(
                        label: 'Réserver',
                        icon: Icons.bolt_rounded,
                        onPressed: onBook,
                      )
                    : PrimaryButton(
                        label: switch (event.effectiveStatus) {
                          EventStatus.past => 'Événement terminé',
                          EventStatus.draft => 'Billetterie en attente',
                          _ => 'Complet',
                        },
                        icon: Icons.lock_rounded,
                        danger: true,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stylised street map — deterministic per event so it never flickers.
class _MapPainter extends CustomPainter {
  const _MapPainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFEAF1EC),
    );

    final block = Paint()..color = const Color(0xFFDCE7DF);
    for (var i = 0; i < 26; i++) {
      final w = 18 + random.nextDouble() * 40;
      final h = 14 + random.nextDouble() * 30;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            random.nextDouble() * (size.width - w),
            random.nextDouble() * (size.height - h),
            w,
            h,
          ),
          const Radius.circular(3),
        ),
        block,
      );
    }

    final water = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.58,
        size.width * 0.62,
        size.height * 0.8,
      )
      ..lineTo(size.width, size.height * 0.74)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(water, Paint()..color = const Color(0xFFBFDCEF));

    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final minor = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    for (var i = 1; i < 4; i++) {
      final y = size.height * (i / 4) + random.nextInt(12) - 6;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i.isOdd ? road : minor,
      );
    }
    for (var i = 1; i < 5; i++) {
      final x = size.width * (i / 5) + random.nextInt(12) - 6;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i.isOdd ? road : minor,
      );
    }

    final target = Offset(size.width * 0.46, size.height * 0.42);
    canvas.drawCircle(
      target,
      22,
      Paint()..color = AppColors.primary.withValues(alpha: 0.14),
    );
    canvas.drawCircle(
      target,
      11,
      Paint()..color = AppColors.primary.withValues(alpha: 0.3),
    );
    canvas.drawCircle(target, 6.5, Paint()..color = AppColors.primary);
    canvas.drawCircle(target, 2.4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.seed != seed;
}
