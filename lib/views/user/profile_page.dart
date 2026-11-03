import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/page_header.dart';
import '../shell/main_shell.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.auth.user;
    final organizer = state.auth.isOrganizer;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const PageHeader(title: 'Mon Profil', showBack: false),
          const SizedBox(height: 6),
          AppCard(
            child: Column(
              children: [
                Avatar(initials: user?.initials ?? 'E', size: 62),
                const SizedBox(height: 10),
                Text(
                  state.auth.displayName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  user?.email ?? 'Aucun compte lié',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Tag(
                  label: organizer ? 'Organisateur Pro' : 'Membre EventHub',
                  icon: organizer
                      ? Icons.workspace_premium_rounded
                      : Icons.verified_rounded,
                  solid: true,
                  foreground: organizer ? AppColors.warning : AppColors.primary,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        value: '${state.reservations.upcomingBookings.length}',
                        label: 'Billets à venir',
                        icon: Icons.confirmation_number_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        value: '${state.reviews.myReviews.length}',
                        label: 'Avis publiés',
                        icon: Icons.rate_review_rounded,
                        color: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        value: '${state.events.favourites.length}',
                        label: 'Favoris',
                        icon: Icons.favorite_rounded,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Espace'),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _ProfileRow(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Rôle actif',
                  trailing: SegmentedButton<UserRole>(
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: UserRole.attendee,
                        label: Text('Membre'),
                      ),
                      ButtonSegment(
                        value: UserRole.organizer,
                        label: Text('Pro'),
                      ),
                    ],
                    selected: {user?.role ?? UserRole.attendee},
                    onSelectionChanged: (values) {
                      state.auth.switchRole(values.first);
                      if (!organizer) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text('Bascule vers l\'espace membre.'),
                            ),
                          );
                      }
                    },
                  ),
                ),
                _ProfileRow(
                  icon: Icons.place_rounded,
                  label: 'Ville par défaut',
                  trailing: InlineDropdown(
                    value: state.events.city,
                    items: kCities.map((c) => c.name).toList(),
                    onChanged: state.events.setCity,
                  ),
                ),
                _ProfileRow(
                  icon: Icons.credit_card_rounded,
                  label: 'Moyens de paiement',
                  trailing: const Tag(label: 'Visa •••• 4242', dense: true),
                  onTap: () => _snack(
                    context,
                    'Carte enregistrée pour les prochains paiements.',
                  ),
                ),
                _ProfileRow(
                  icon: Icons.language_rounded,
                  label: 'Langue',
                  trailing: const Tag(label: 'Français', dense: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Mes activités'),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _ProfileRow(
                  icon: Icons.confirmation_number_rounded,
                  label: 'Mes réservations',
                  trailing: Tag(
                    label: '${state.reservations.activeBookingCount}',
                    dense: true,
                  ),
                  onTap: () => goTab(context, forAttendee: 2, forOrganizer: 2),
                ),
                _ProfileRow(
                  icon: Icons.rate_review_rounded,
                  label: 'Mes avis',
                  trailing: Tag(
                    label: '${state.reviews.myReviews.length}',
                    dense: true,
                  ),
                  onTap: () => Nav.toReviews(context),
                ),
                if (organizer)
                  _ProfileRow(
                    icon: Icons.storefront_rounded,
                    label: 'Mes événements',
                    trailing: Tag(
                      label: '${state.events.organizerEvents.length}',
                      dense: true,
                    ),
                    onTap: () =>
                        goTab(context, forAttendee: 0, forOrganizer: 0),
                  ),
                _ProfileRow(
                  icon: Icons.help_outline_rounded,
                  label: 'Aide & support',
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () =>
                      _snack(context, 'Support EventHub : +216 71 000 000'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GhostButton(
            label: 'Se déconnecter',
            icon: Icons.logout_rounded,
            foreground: AppColors.danger,
            onPressed: () {
              state.auth.signOut();
              Nav.toOnboarding(context);
            },
          ),
        ],
      ),
    );
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.primarySofter,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 16, color: AppColors.primary),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
