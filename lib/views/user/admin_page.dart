import 'package:flutter/material.dart';

import '../../main.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/page_header.dart';

/// Admin space: the moderation queue for member reports, validation of the
/// events still marked "En attente" and the platform-wide figures.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.auth.isAdmin) return const _AdminLocked();

    final pending = state.reports.pendingReports;
    final toValidate = state.events.eventsAwaitingValidation;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Column(
          children: [
            PageHeader(
              title: 'Espace administration',
              subtitle: state.auth.displayName,
              actions: [
                Tag(
                  label: '${pending.length + toValidate.length} à traiter',
                  icon: Icons.admin_panel_settings_rounded,
                  dense: true,
                  solid: pending.length + toValidate.length > 0,
                  foreground: Colors.white,
                  background: AppColors.danger,
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: TabBar(
                tabs: [
                  Tab(text: 'Signalements'),
                  Tab(text: 'Événements'),
                  Tab(text: 'Plateforme'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _ReportsQueue(reports: pending),
                  _ValidationQueue(events: toValidate),
                  const _PlatformStats(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminLocked extends StatelessWidget {
  const _AdminLocked();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const PageHeader(title: 'Espace administration'),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: .1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    color: AppColors.danger,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Accès réservé',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'La modération est réservée aux comptes administrateur. '
                  'Connectez-vous avec admin@eventhub.tn pour ouvrir la file '
                  'de traitement.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                GhostButton(
                  label: 'Retour au profil',
                  icon: Icons.arrow_back_rounded,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportsQueue extends StatelessWidget {
  const _ReportsQueue({required this.reports});

  final List<EventReport> reports;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final closed = state.reports.closedReports;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: reports.length + closed.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        if (i < reports.length) {
          final report = reports[i];
          return _ReportCard(
            report: report,
            onResolve: () => _close(context, state.reports.resolve(report.id)),
            onReject: () => _close(context, state.reports.reject(report.id)),
          );
        }
        final done = closed[i - reports.length];
        return _ReportCard(report: done, readonly: true);
      },
    );
  }

  void _close(BuildContext context, bool changed) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            changed
                ? 'Signalement archivé par la modération.'
                : 'Seul un administrateur peut clôturer un signalement.',
          ),
        ),
      );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    this.onResolve,
    this.onReject,
    this.readonly = false,
  });

  final EventReport report;
  final VoidCallback? onResolve;
  final VoidCallback? onReject;
  final bool readonly;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final event = state.events.eventById(report.eventId);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(initials: _initials(report.author), size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${event?.title ?? report.eventId} · ${_when(report.sentAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _ReportStatusTag(status: report.status),
            ],
          ),
          const SizedBox(height: 10),
          Tag(label: report.reason, icon: Icons.flag_rounded, dense: true),
          const SizedBox(height: 10),
          Text(
            report.message,
            style: const TextStyle(fontSize: 12.5, height: 1.45),
          ),
          if (!readonly) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    key: ValueKey('reject-${report.id}'),
                    label: 'Abusif',
                    icon: Icons.block_rounded,
                    compact: true,
                    foreground: AppColors.danger,
                    onPressed: () => onReject?.call(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PrimaryButton(
                    key: ValueKey('resolve-${report.id}'),
                    label: 'Traité',
                    icon: Icons.done_rounded,
                    compact: true,
                    onPressed: onResolve,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReportStatusTag extends StatelessWidget {
  const _ReportStatusTag({required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      ReportStatus.pending => const Tag(
        label: 'À traiter',
        dense: true,
        background: AppColors.warningSoft,
        foreground: AppColors.warning,
      ),
      ReportStatus.resolved => const Tag(
        label: 'Résolu',
        dense: true,
        background: AppColors.primarySoft,
        foreground: AppColors.primaryDark,
      ),
      ReportStatus.rejected => const Tag(
        label: 'Rejeté',
        dense: true,
        background: AppColors.dangerSoft,
        foreground: AppColors.danger,
      ),
    };
  }
}

class _ValidationQueue extends StatelessWidget {
  const _ValidationQueue({required this.events});

  final List<AppEvent> events;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        if (events.isEmpty)
          AppCard(
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Aucun événement en attente : le catalogue est à jour.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          )
        else
          for (final event in events)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                event.title,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${event.venue}, ${event.city} · '
                                '${eventDateLabel(event.startsAt)} · ${dt(event.price)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Tag(
                          label: 'En attente',
                          dense: true,
                          background: AppColors.warningSoft,
                          foreground: AppColors.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      event.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GhostButton(
                            key: ValueKey('reject-event-${event.id}'),
                            label: 'Refuser',
                            icon: Icons.close_rounded,
                            compact: true,
                            foreground: AppColors.danger,
                            onPressed: () => _answer(
                              context,
                              state.events.rejectEvent(event.id),
                              'Événement refusé et retiré du catalogue.',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PrimaryButton(
                            key: ValueKey('validate-event-${event.id}'),
                            label: 'Valider',
                            icon: Icons.check_rounded,
                            compact: true,
                            onPressed: () => _answer(
                              context,
                              state.events.validateEvent(event.id),
                              'Événement validé : la billetterie est ouverte.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 6),
        const SectionHeader(title: 'Règle de validation', showRule: false),
        const SizedBox(height: 6),
        Text(
          'Un événement créé par un organisateur reste invisible tant '
          'qu\'un administrateur ne l\'a pas validé. Un organisateur ne peut '
          'pas se valider lui-même.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  void _answer(BuildContext context, bool changed, String done) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            changed ? done : 'Garde de rôle : la validation appartient aux administrateurs.',
          ),
        ),
      );
  }
}

class _PlatformStats extends StatelessWidget {
  const _PlatformStats();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final events = state.events.allEvents;
    final bookings = state.reservations.allBookings;
    final seats = bookings
        .where((b) => b.isActive)
        .fold<int>(0, (sum, b) => sum + b.seats);
    final turnover = bookings
        .where((b) => b.isActive)
        .fold<double>(0, (sum, b) => sum + b.total);
    final soldOut = events.where((e) => e.isSoldOut).length;
    final geolocated = events.where((e) => e.isGeolocated).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                value: '${events.length}',
                label: 'Événements',
                icon: Icons.event_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                value: '${bookings.length}',
                label: 'Commandes',
                icon: Icons.receipt_long_rounded,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                value: '$seats',
                label: 'Places vendues',
                icon: Icons.confirmation_number_rounded,
                color: AppColors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Activité'),
              const SizedBox(height: 6),
              _StatRow(
                label: 'Chiffre d\'affaires cumulé',
                value: dt(turnover),
              ),
              _StatRow(label: 'Événements complets', value: '$soldOut'),
              _StatRow(
                label: 'Signalements en attente',
                value: '${state.reports.pendingReports.length}',
              ),
              _StatRow(
                label: 'Signalements traités',
                value: '${state.reports.closedReports.length}',
              ),
              _StatRow(
                label: 'Repères géolocalisés sur la carte',
                value: '$geolocated',
              ),
              _StatRow(
                label: 'En attente de validation',
                value: '${state.events.eventsAwaitingValidation.length}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Catégories'),
              const SizedBox(height: 8),
              for (final category in kCategories.where((c) => c.key != 'tous'))
                _CategoryBar(
                  label: category.label,
                  count: events
                      .where((e) => e.categoryKey == category.key)
                      .length,
                  total: events.length,
                  icon: category.icon,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GhostButton(
          label: 'Voir le catalogue',
          icon: Icons.public_rounded,
          onPressed: () => Nav.toShell(context, tab: 0),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.label,
    required this.count,
    required this.total,
    required this.icon,
  });

  final String label;
  final int count;
  final int total;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.inkFaint),
          const SizedBox(width: 8),
          SizedBox(
            width: 104,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: AppColors.hairline,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
  return letters.isEmpty ? '?' : letters;
}

String _when(DateTime sentAt) {
  final diff = DateTime.now().difference(sentAt);
  if (diff.inHours < 1) {
    return diff.inMinutes < 1 ? 'à l\'instant' : 'il y a ${diff.inMinutes} min';
  }
  if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
  return 'le ${eventDateLabel(sentAt)}';
}
