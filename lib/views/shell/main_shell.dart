import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../home/event_list_page.dart';
import '../organizer/organizer_pages.dart';
import '../reservation/my_reservations_page.dart';

/// Hosts the bottom navigation. Attendees and organisers get different tab
/// sets, mirroring the two navigation bars in the mockups.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final organizer = state.auth.isOrganizer;

    final tabs = organizer
        ? const [
            BottomNavItem('Mes Événements', Icons.event_note_rounded, Icons.event_note_rounded),
            BottomNavItem('Créer', Icons.add_circle_outline_rounded, Icons.add_circle_rounded),
            BottomNavItem('Profil', Icons.person_outline_rounded, Icons.person_rounded),
          ]
        : const [
            BottomNavItem('Accueil', Icons.home_outlined, Icons.home_rounded),
            BottomNavItem('Calendrier', Icons.calendar_today_outlined, Icons.calendar_today_rounded),
            BottomNavItem('Réservations', Icons.confirmation_number_outlined, Icons.confirmation_number_rounded),
            BottomNavItem('Profil', Icons.person_outline_rounded, Icons.person_rounded),
          ];

    final pages = organizer
        ? <Widget>[
            const MyEventsPage(),
            const CreateEventPage(),
            const ProfileScreen(),
          ]
        : <Widget>[
            const EventListPage(),
            const CalendarPage(),
            const MyReservationsPage(),
            const ProfileScreen(),
          ];

    final index = _index.clamp(0, tabs.length - 1);

    return ShellScope(
      go: (target) => setState(() => _index = target.clamp(0, tabs.length - 1)),
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: IndexedStack(index: index, children: pages),
        bottomNavigationBar: AppBottomNav(
          items: tabs,
          index: index,
          onChanged: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}

/// Lets a tab ask the shell to switch tabs without rebuilding the stack.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.go, required super.child});

  final ValueChanged<int> go;

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope old) => false;
}

/// Switches the enclosing shell tab, or opens a shell when called from a
/// pushed screen.
void goTab(
  BuildContext context, {
  required int forAttendee,
  int? forOrganizer,
}) {
  final state = AppScope.of(context);
  final index = state.auth.isOrganizer ? (forOrganizer ?? forAttendee) : forAttendee;
  final shell = ShellScope.maybeOf(context);
  if (shell != null) {
    shell.go(index);
    return;
  }
  Nav.toShell(context, tab: index);
}

/// Standard inner-page header: back chevron, title, trailing actions.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.leading,
    this.actions = const [],
    this.subtitle,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 14, 4),
      child: Row(
        children: [
          if (leading != null)
            leading!
          else if (showBack && Navigator.of(context).canPop())
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded, size: 22),
            )
          else
            const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarPage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final events = state.events.upcomingEvents;
    final daysWithEvents = events
        .where((e) => e.startsAt.year == _month.year && e.startsAt.month == _month.month)
        .map((e) => e.startsAt.day)
        .toSet();

    final selectedEvents = _selected == null
        ? events
        : events
              .where(
                (e) =>
                    e.startsAt.year == _selected!.year &&
                    e.startsAt.month == _selected!.month &&
                    e.startsAt.day == _selected!.day,
              )
              .toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          PageHeader(
            title: 'Calendrier',
            showBack: false,
            subtitle: 'Agenda des prochaines sorties',
            actions: [
              IconButton(
                onPressed: () => setState(() => _selected = null),
                icon: const Icon(Icons.filter_alt_outlined, size: 21),
                tooltip: 'Tout afficher',
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => setState(
                              () => _month = DateTime(_month.year, _month.month - 1),
                            ),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Text(
                              _monthLabel(_month),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(
                              () => _month = DateTime(_month.year, _month.month + 1),
                            ),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _MonthGrid(
                        month: _month,
                        marked: daysWithEvents,
                        selected: _selected,
                        onTap: (day) => setState(
                          () => _selected = day == _selected ? null : day,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: _selected == null
                      ? 'Prochains événements'
                      : 'Le ${eventDateLabel(_selected!)}',
                  action: Tag(label: '${selectedEvents.length}', dense: true),
                ),
                const SizedBox(height: 10),
                if (selectedEvents.isEmpty)
                  const AppCard(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          'Aucun événement ce jour-là.',
                          style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
                        ),
                      ),
                    ),
                  )
                else
                  for (final event in selectedEvents)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () => Nav.toEvent(context, event),
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            _DateCube(date: event.startsAt),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${event.timeLabel} • ${event.venue}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  CategoryTag(categoryKey: event.categoryKey, dense: true),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              dt(event.bestPrice),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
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

String _monthLabel(DateTime month) {
  const labels = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];
  return '${labels[month.month - 1]} ${month.year}';
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.marked,
    required this.selected,
    required this.onTap,
  });

  final DateTime month;
  final Set<int> marked;
  final DateTime? selected;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    const weekdayLabels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = firstDay.weekday - 1;
    final today = DateTime.now();
    final cells = <Widget>[
      for (final label in weekdayLabels)
        _GridHeader(label: label),
      for (var i = 0; i < leading; i++) const SizedBox(),
      for (var day = 1; day <= daysInMonth; day++)
        _GridDay(
          date: DateTime(month.year, month.month, day),
          marked: marked.contains(day),
          selected:
              selected != null &&
              selected!.year == month.year &&
              selected!.month == month.month &&
              selected!.day == day,
          isToday:
              today.year == month.year &&
              today.month == month.month &&
              today.day == day,
          onTap: onTap,
        ),
    ];

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.86,
      children: cells,
    );
  }
}

class _GridHeader extends StatelessWidget {
  const _GridHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.inkFaint,
        ),
      ),
    );
  }
}

class _GridDay extends StatelessWidget {
  const _GridDay({
    required this.date,
    required this.marked,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final bool marked;
  final bool selected;
  final bool isToday;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final past = date.isBefore(DateTime.now()) && !isToday;
    return GestureDetector(
      onTap: () => onTap(date),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : isToday
              ? AppColors.primarySoft
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected || isToday ? FontWeight.w800 : FontWeight.w500,
                color: selected
                    ? Colors.white
                    : past
                    ? AppColors.inkFaint
                    : AppColors.ink,
              ),
            ),
            if (marked)
              Container(
                margin: const EdgeInsets.only(top: 2),
                height: 4,
                width: 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? Colors.white : AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DateCube extends StatelessWidget {
  const _DateCube({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    const months = [
      'JAN',
      'FÉV',
      'MAR',
      'AVR',
      'MAI',
      'JUIN',
      'JUIL',
      'AOÛ',
      'SEP',
      'OCT',
      'NOV',
      'DÉC',
    ];
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primarySofter,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          Text(
            '${date.day}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Text(
            months[date.month - 1],
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
                      ButtonSegment(value: UserRole.attendee, label: Text('Membre')),
                      ButtonSegment(value: UserRole.organizer, label: Text('Pro')),
                    ],
                    selected: {user?.role ?? UserRole.attendee},
                    onSelectionChanged: (values) {
                      state.auth.switchRole(values.first);
                      if (!organizer) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(content: Text('Bascule vers l\'espace membre.')),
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
                  onTap: () => _snack(context, 'Carte enregistrée pour les prochains paiements.'),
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
                  trailing: Tag(label: '${state.reservations.activeBookingCount}', dense: true),
                  onTap: () => goTab(context, forAttendee: 2, forOrganizer: 2),
                ),
                _ProfileRow(
                  icon: Icons.rate_review_rounded,
                  label: 'Mes avis',
                  trailing: Tag(label: '${state.reviews.myReviews.length}', dense: true),
                  onTap: () => Nav.toReviews(context),
                ),
                if (organizer)
                  _ProfileRow(
                    icon: Icons.storefront_rounded,
                    label: 'Mes événements',
                    trailing: Tag(label: '${state.events.organizerEvents.length}', dense: true),
                    onTap: () => goTab(context, forAttendee: 0, forOrganizer: 0),
                  ),
                _ProfileRow(
                  icon: Icons.help_outline_rounded,
                  label: 'Aide & support',
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () => _snack(context, 'Support EventHub : +216 71 000 000'),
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
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Compact inline dropdown used in the profile rows.
class InlineDropdown extends StatelessWidget {
  const InlineDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<String>(
      value: items.contains(value) ? value : items.first,
      underline: const SizedBox(),
      borderRadius: BorderRadius.circular(AppRadius.md),
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.primaryDark,
      ),
      items: [
        for (final item in items)
          DropdownMenuItem(value: item, child: Text(item)),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
