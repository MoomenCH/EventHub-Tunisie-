import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/event_filter.dart';
import '../shell/main_shell.dart' show goTab;
import './booking_page.dart' show TicketCard;

class MyReservationsPage extends StatefulWidget {
  const MyReservationsPage({super.key});

  @override
  State<MyReservationsPage> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<MyReservationsPage> {
  bool _upcoming = true;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final bookings = _upcoming
        ? state.reservations.upcomingBookings
        : state.reservations.pastBookings;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.primarySofter, AppColors.canvas],
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const CityPicker(),
                    const Spacer(),
                    IconButton(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.refresh_rounded, size: 21),
                      tooltip: 'Rafraîchir',
                    ),
                    Avatar(
                      initials: state.auth.user?.initials ?? 'E',
                      size: 32,
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    children: [
                      Text(
                        'Mes Réservations',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(width: 7),
                      Tag(
                        label: '${state.reservations.activeBookingCount}',
                        dense: true,
                        solid: true,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _Segments(
                    upcoming: _upcoming,
                    upcomingCount: state.reservations.upcomingBookings.length,
                    pastCount: state.reservations.pastBookings.length,
                    onChanged: (value) => setState(() => _upcoming = value),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Expanded(
            child: bookings.isEmpty
                ? _EmptyReservations(upcoming: _upcoming)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
                    itemCount:
                        bookings.length +
                        1 +
                        (state.reservations.orders.isEmpty ? 0 : 1),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      if (i == 0) return const _EticketNotice();
                      if (i > bookings.length) return const _OrdersSummary();
                      final booking = bookings[i - 1];
                      return _ReservationCard(
                        booking: booking,
                        upcoming: _upcoming,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Grouped checkouts of the basket: one payment, several tickets.
class _OrdersSummary extends StatelessWidget {
  const _OrdersSummary();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final orders = state.reservations.orders.reversed.toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Mes commandes',
            subtitle: 'Paiements groupés du panier',
          ),
          const SizedBox(height: 6),
          for (final order in orders)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${order.ref} • ${order.paymentMethod}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${order.bookingIds.length} billet'
                    '${order.bookingIds.length > 1 ? 's' : ''} • ${dt(order.total)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({
    required this.upcoming,
    required this.upcomingCount,
    required this.pastCount,
    required this.onChanged,
  });

  final bool upcoming;
  final int upcomingCount;
  final int pastCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          for (final entry in {
            true: 'À venir ($upcomingCount)',
            false: 'Passées ($pastCount)',
          }.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 170),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: upcoming == entry.key
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: upcoming == entry.key
                          ? Colors.white
                          : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EticketNotice extends StatelessWidget {
  const _EticketNotice();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primarySofter,
      border: Border.all(color: AppColors.hairline),
      shadows: null,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.qr_code_scanner_rounded,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Présentez vos e-billets à l\'entrée',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  'Accès direct depuis votre smartphone, aucune impression requise.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({required this.booking, required this.upcoming});

  final Booking booking;
  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final event = state.events.eventById(booking.eventId);
    if (event == null) return const SizedBox.shrink();

    final daysLeft = event.startsAt.difference(DateTime.now()).inDays;

    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              EventHero(event: event, height: 112, badges: false),
              Positioned(
                left: 8,
                top: 8,
                child: Row(
                  children: [
                    CategoryTag(categoryKey: event.categoryKey, dense: true),
                    const SizedBox(width: 6),
                    BookingStatusTag(status: booking.status, dense: true),
                  ],
                ),
              ),
              if (upcoming && daysLeft >= 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Tag(
                    label: daysLeft == 0 ? 'Aujourd\'hui' : '$daysLeft J',
                    dense: true,
                    solid: true,
                    foreground: daysLeft <= 2
                        ? AppColors.danger
                        : AppColors.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${booking.ref}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkFaint,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const Text(
                'Paiement en ligne',
                style: TextStyle(fontSize: 10.5, color: AppColors.inkSoft),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 9),
          _Row(
            icon: Icons.calendar_today_rounded,
            text: '${eventDateLabel(event.startsAt)} • ${event.timeLabel}',
          ),
          const SizedBox(height: 5),
          _Row(
            icon: Icons.place_rounded,
            text: '${event.venue}, ${event.city}',
          ),
          const SizedBox(height: 5),
          _Row(
            icon: Icons.confirmation_number_rounded,
            text: booking.tierLabel,
          ),
          if (booking.seatLabel.isNotEmpty) ...[
            const SizedBox(height: 5),
            _Row(icon: Icons.meeting_room_rounded, text: booking.seatLabel),
          ],
          const SizedBox(height: 11),
          const Divider(height: 1),
          const SizedBox(height: 11),
          _QrReveal(booking: booking, event: event),
          const SizedBox(height: 12),
          Row(
            children: [
              if (upcoming && booking.status != BookingStatus.validated)
                Expanded(
                  child: GhostButton(
                    label: 'Annuler',
                    icon: Icons.close_rounded,
                    compact: true,
                    foreground: AppColors.inkSoft,
                    onPressed: () =>
                        _confirmCancel(context, state, booking, event),
                  ),
                )
              else if (event.effectiveStatus == EventStatus.past &&
                  !state.reviews.hasReviewed(event.id))
                Expanded(
                  child: GhostButton(
                    label: 'Laisser un avis',
                    icon: Icons.rate_review_rounded,
                    compact: true,
                    onPressed: () => Nav.toReviews(context),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Voir le billet',
                  icon: Icons.qr_code_2_rounded,
                  compact: true,
                  onPressed: () => Nav.toTicket(context, booking),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    AppProviders state,
    Booking booking,
    AppEvent event,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler la réservation ?'),
        content: Text(
          'Vos ${booking.seats} billet(s) pour ${event.title} seront remis en '
          'vente. Le remboursement de ${dt(booking.total)} est sous 5 jours '
          'ouvrés.',
          style: const TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Conserver'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    state.reservations.cancelBooking(booking.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Réservation ${booking.ref} annulée.')),
      );
  }
}

/// Collapsible QR block, matching the "Afficher le QR code d'accès" row.
class _QrReveal extends StatefulWidget {
  const _QrReveal({required this.booking, required this.event});

  final Booking booking;
  final AppEvent event;

  @override
  State<_QrReveal> createState() => _QrRevealState();
}

class _QrRevealState extends State<_QrReveal> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: AppColors.primarySofter,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _open
                          ? Icons.qr_code_scanner_rounded
                          : Icons.qr_code_2_rounded,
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
                          _open
                              ? 'Masquer le QR code'
                              : 'Afficher le QR code d\'accès',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Scannable à ${widget.event.venue}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(
                      Icons.expand_more_rounded,
                      size: 18,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TicketCard(
                    booking: widget.booking,
                    event: widget.event,
                    compact: true,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.inkFaint),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
          ),
        ),
      ],
    );
  }
}

class _EmptyReservations extends StatelessWidget {
  const _EmptyReservations({required this.upcoming});

  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final guest = AppScope.of(context).auth.isGuest;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                upcoming
                    ? Icons.confirmation_number_rounded
                    : Icons.history_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              upcoming ? 'Aucune réservation à venir' : 'Aucune sortie passée',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              guest
                  ? 'Connectez-vous pour retrouver vos billets.'
                  : upcoming
                  ? 'Réservez votre première place pour un festival, un match '
                        'ou une pièce de théâtre.'
                  : 'Vos événements terminés apparaîtront ici, avec la '
                        'possibilité de laisser un avis.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            if (upcoming)
              SizedBox(
                width: 200,
                child: PrimaryButton(
                  label: 'Parcourir les événements',
                  icon: Icons.explore_rounded,
                  compact: true,
                  onPressed: () => goTab(context, forAttendee: 0),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
