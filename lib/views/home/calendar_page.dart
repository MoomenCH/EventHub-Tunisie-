import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/page_header.dart';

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
        .where(
          (e) =>
              e.startsAt.year == _month.year &&
              e.startsAt.month == _month.month,
        )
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
                              () => _month = DateTime(
                                _month.year,
                                _month.month - 1,
                              ),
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
                              () => _month = DateTime(
                                _month.year,
                                _month.month + 1,
                              ),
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
                          style: TextStyle(
                            color: AppColors.inkSoft,
                            fontSize: 13,
                          ),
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
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  CategoryTag(
                                    categoryKey: event.categoryKey,
                                    dense: true,
                                  ),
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
      for (final label in weekdayLabels) _GridHeader(label: label),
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
                fontWeight: selected || isToday
                    ? FontWeight.w800
                    : FontWeight.w500,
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
