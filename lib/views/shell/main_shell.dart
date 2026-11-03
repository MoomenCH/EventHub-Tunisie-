import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/responsive.dart';
import '../home/event_list_page.dart';
import '../organizer/organizer_pages.dart';
import '../reservation/my_reservations_page.dart';
import '../user/profile_page.dart';
import '../home/calendar_page.dart';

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
            BottomNavItem(
              'Mes Événements',
              Icons.event_note_rounded,
              Icons.event_note_rounded,
            ),
            BottomNavItem(
              'Créer',
              Icons.add_circle_outline_rounded,
              Icons.add_circle_rounded,
            ),
            BottomNavItem(
              'Profil',
              Icons.person_outline_rounded,
              Icons.person_rounded,
            ),
          ]
        : const [
            BottomNavItem('Accueil', Icons.home_outlined, Icons.home_rounded),
            BottomNavItem(
              'Calendrier',
              Icons.calendar_today_outlined,
              Icons.calendar_today_rounded,
            ),
            BottomNavItem(
              'Réservations',
              Icons.confirmation_number_outlined,
              Icons.confirmation_number_rounded,
            ),
            BottomNavItem(
              'Profil',
              Icons.person_outline_rounded,
              Icons.person_rounded,
            ),
          ];

    final pages = organizer
        ? <Widget>[
            const MyEventsPage(),
            const CreateEventPage(),
            const ProfilePage(),
          ]
        : <Widget>[
            const EventListPage(),
            const CalendarPage(),
            const MyReservationsPage(),
            const ProfilePage(),
          ];

    final index = _index.clamp(0, tabs.length - 1);

    return ShellScope(
      go: (target) => setState(() => _index = target.clamp(0, tabs.length - 1)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final page = IndexedStack(index: index, children: pages);
          // A desktop window is too wide for a bottom bar: the same tabs
          // become a rail and the selected page keeps a readable column.
          if (constraints.maxWidth >= kDesktopBreakpoint) {
            return Scaffold(
              backgroundColor: AppColors.canvas,
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: index,
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: AppColors.surface,
                    indicatorColor: AppColors.primarySoft,
                    selectedIconTheme: const IconThemeData(
                      color: AppColors.primaryDark,
                    ),
                    unselectedIconTheme: const IconThemeData(
                      color: AppColors.inkFaint,
                    ),
                    selectedLabelTextStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                    unselectedLabelTextStyle: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkFaint,
                    ),
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Icon(
                        Icons.confirmation_number_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    onDestinationSelected: (i) => setState(() => _index = i),
                    destinations: [
                      for (final tab in tabs)
                        NavigationRailDestination(
                          icon: Icon(tab.icon),
                          selectedIcon: Icon(tab.activeIcon),
                          label: Text(tab.label),
                        ),
                    ],
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.hairline,
                  ),
                  Expanded(child: ReadableWidth(maxWidth: 980, child: page)),
                ],
              ),
            );
          }
          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: page,
            bottomNavigationBar: AppBottomNav(
              items: tabs,
              index: index,
              onChanged: (i) => setState(() => _index = i),
            ),
          );
        },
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
  final index = state.auth.isOrganizer
      ? (forOrganizer ?? forAttendee)
      : forAttendee;
  final shell = ShellScope.maybeOf(context);
  if (shell != null) {
    shell.go(index);
    return;
  }
  Nav.toShell(context, tab: index);
}
