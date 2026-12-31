import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../main.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/map_picker.dart';
import '../shell/main_shell.dart' show ShellScope, goTab;
import '../../widgets/page_header.dart';

class MyEventsPage extends StatefulWidget {
  const MyEventsPage({super.key});

  @override
  State<MyEventsPage> createState() => _OrganizerDashboardState();
}

class _OrganizerDashboardState extends State<MyEventsPage> {
  _OrgSegment _segment = _OrgSegment.vente;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final all = state.events.organizerEvents;
    final finished = all
        .where((e) => e.effectiveStatus == EventStatus.past)
        .toList();
    final pending = all
        .where((e) => e.effectiveStatus == EventStatus.draft)
        .toList();
    final onSale = all
        .where(
          (e) =>
              e.effectiveStatus != EventStatus.past &&
              e.effectiveStatus != EventStatus.draft,
        )
        .toList();
    final shown = switch (_segment) {
      _OrgSegment.vente => onSale,
      _OrgSegment.attente => pending,
      _OrgSegment.passes => finished,
    };

    return Scaffold(
      backgroundColor: AppColors.canvas,
      floatingActionButton: _CreateFab(
        onTap: () => goTab(context, forAttendee: 1),
      ),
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
                PageHeader(
                  title: 'Mes Événements',
                  showBack: false,
                  actions: [
                    IconButton(
                      onPressed: () => ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              '3 ventes dans les 5 dernières minutes.',
                            ),
                          ),
                        ),
                      icon: const Badge(
                        smallSize: 6,
                        backgroundColor: AppColors.danger,
                        child: Icon(Icons.notifications_none_rounded, size: 22),
                      ),
                    ),
                    Avatar(
                      initials: state.auth.user?.initials ?? 'EP',
                      size: 32,
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'APERÇU ORGANISATEUR',
                        style: TextStyle(
                          fontSize: 9.5,
                          letterSpacing: 0.9,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              value: '${all.length}',
                              label: 'Événements',
                              icon: Icons.event_note_rounded,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: StatCard(
                              value: '${state.events.organizerTicketsSold}',
                              label: 'Billets vendus',
                              icon: Icons.confirmation_number_rounded,
                              color: AppColors.info,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: StatCard(
                              value: _compactDt(state.events.organizerRevenue),
                              label: 'Recettes nettes',
                              icon: Icons.account_balance_wallet_rounded,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _OnSaleSegments(
                        segment: _segment,
                        onSaleCount: onSale.length,
                        pendingCount: pending.length,
                        pastCount: finished.length,
                        onChanged: (value) => setState(() => _segment = value),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(switch (_segment) {
                      _OrgSegment.vente => 'Aucun événement en vente.',
                      _OrgSegment.attente => 'Aucun événement en attente.',
                      _OrgSegment.passes => 'Aucun événement terminé.',
                    }, style: Theme.of(context).textTheme.bodySmall),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) =>
                        _OrganizerEventRow(event: shown[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

String _compactDt(double value) {
  if (value >= 1000) {
    final thousands = (value / 1000);
    final text = thousands
        .toStringAsFixed(thousands < 10 ? 1 : 0)
        .replaceAll('.', ',');
    return '$text k DT';
  }
  return dt(value);
}

class _CreateFab extends StatelessWidget {
  const _CreateFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: onTap,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 4,
      icon: const Icon(Icons.add_rounded, size: 20),
      label: const Text(
        'Créer',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      ),
    );
  }
}

enum _OrgSegment { vente, attente, passes }

class _OnSaleSegments extends StatelessWidget {
  const _OnSaleSegments({
    required this.segment,
    required this.onSaleCount,
    required this.pendingCount,
    required this.pastCount,
    required this.onChanged,
  });

  final _OrgSegment segment;
  final int onSaleCount;
  final int pendingCount;
  final int pastCount;
  final ValueChanged<_OrgSegment> onChanged;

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
            _OrgSegment.vente: 'À vendre ($onSaleCount)',
            _OrgSegment.attente: 'En attente ($pendingCount)',
            _OrgSegment.passes: 'Passés ($pastCount)',
          }.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 170),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: segment == entry.key
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: segment == entry.key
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

class _OrganizerEventRow extends StatelessWidget {
  const _OrganizerEventRow({required this.event});

  final AppEvent event;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final daysLeft = event.startsAt.difference(DateTime.now()).inDays;

    return AppCard(
      padding: const EdgeInsets.all(10),
      onTap: () => Nav.toManageEvent(context, event),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              EventHero(event: event, height: 96, badges: false),
              Positioned(
                left: 8,
                top: 8,
                child: CategoryTag(categoryKey: event.categoryKey, dense: true),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Tag(
                  label: daysLeft < 0
                      ? 'Terminé'
                      : daysLeft == 0
                      ? "Aujourd'hui"
                      : '$daysLeft J',
                  dense: true,
                  solid: true,
                  foreground: daysLeft < 0
                      ? AppColors.inkSoft
                      : daysLeft <= 3
                      ? AppColors.danger
                      : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            event.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          StatusTag(status: event.effectiveStatus, dense: true),
          const SizedBox(height: 6),
          _Meta(
            icon: Icons.calendar_today_rounded,
            text: '${eventDateLabel(event.startsAt)} • ${event.timeLabel}',
          ),
          const SizedBox(height: 4),
          _Meta(
            icon: Icons.place_rounded,
            text: '${event.venue}, ${event.city}',
          ),
          const SizedBox(height: 11),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.primarySofter,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Billetterie',
                  style: TextStyle(fontSize: 10.5, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 6),
                OccupancyBar(event: event),
                const SizedBox(height: 11),
                Row(
                  children: [
                    const Text(
                      'Recettes actuelles',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      dt(event.revenue),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _IconAction(
                icon: Icons.edit_rounded,
                tooltip: 'Modifier',
                onPressed: () =>
                    Nav.push(context, CreateEventPage(editing: event)),
              ),
              _IconAction(
                icon: Icons.ios_share_rounded,
                tooltip: 'Partager',
                onPressed: () => ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        'Lien de billetterie copié : eventhub.tn/e/${event.id}',
                      ),
                    ),
                  ),
              ),
              _IconAction(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Archiver',
                danger: true,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Archiver cet événement ?'),
                      content: const Text(
                        'Les billets déjà vendus restent valables pour les '
                        'porteurs.',
                        style: TextStyle(fontSize: 13),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Annuler'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('Archiver'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    state.events.archiveEvent(event.id);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(content: Text('« ${event.title} » archivé.')),
                      );
                  }
                },
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Gérer',
                trailingIcon: Icons.chevron_right_rounded,
                expand: false,
                compact: true,
                onPressed: () => Nav.toManageEvent(context, event),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.danger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: danger ? AppColors.dangerSoft : AppColors.primarySofter,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(
              icon,
              size: 17,
              color: danger ? AppColors.danger : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12.5, color: AppColors.inkFaint),
        const SizedBox(width: 6),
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

/// The "Créer un Événement" form, reused for editing an existing one.
class CreateEventPage extends StatefulWidget {
  const CreateEventPage({super.key, this.editing});

  final AppEvent? editing;

  @override
  State<CreateEventPage> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventPage> {
  static const _maxDescription = 600;

  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.editing?.title ?? '');
  late final _tagline = TextEditingController(
    text: widget.editing?.tagline ?? '',
  );
  late final _venue = TextEditingController(text: widget.editing?.venue ?? '');
  late final _description = TextEditingController(
    text: widget.editing?.description ?? '',
  );
  late final _price = TextEditingController(
    text: widget.editing == null ? '' : '${widget.editing!.price.toInt()}',
  );
  late final _capacity = TextEditingController(
    text: widget.editing == null ? '' : '${widget.editing!.capacity}',
  );

  late String _categoryKey = widget.editing?.categoryKey ?? 'culturel';
  late String _city = widget.editing?.city ?? 'Tunis';
  late DateTime _date =
      widget.editing?.startsAt ?? DateTime.now().add(const Duration(days: 21));
  late TimeOfDay _time = TimeOfDay.fromDateTime(
    widget.editing?.startsAt ?? DateTime.now().add(const Duration(days: 21)),
  );
  late bool _free = widget.editing?.isFree ?? false;
  late GeoPoint? _point = widget.editing?.point;
  late bool _bannerPicked = widget.editing != null;
  bool _publishing = false;

  @override
  void dispose() {
    _title.dispose();
    _tagline.dispose();
    _venue.dispose();
    _description.dispose();
    _price.dispose();
    _capacity.dispose();
    super.dispose();
  }

  DateTime get _dateTime =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      helpText: 'Date de l\'événement',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Heure de début',
    );
    if (picked != null) setState(() => _time = picked);
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _publishing = true);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final state = AppScope.of(context);
      final editing = widget.editing;
      final price = _free ? 0.0 : double.tryParse(_price.text.trim()) ?? 0;
      final capacity = int.tryParse(_capacity.text.trim()) ?? 0;

      if (editing == null) {
        state.events.publishEvent(
          title: _title.text.trim(),
          tagline: _tagline.text.trim(),
          categoryKey: _categoryKey,
          city: _city,
          venue: _venue.text.trim(),
          startsAt: _dateTime,
          price: price,
          capacity: capacity,
          description: _description.text.trim(),
          point: _point,
        );
      } else {
        state.events.updateEvent(
          editing.copyWith(
            title: _title.text.trim(),
            tagline: _tagline.text.trim(),
            categoryKey: _categoryKey,
            city: _city,
            venue: _venue.text.trim(),
            startsAt: _dateTime,
            timeLabel: timeLabel(_dateTime),
            price: price,
            capacity: capacity,
            point: _point ?? pointForCity(_city),
            description: _description.text.trim(),
          ),
        );
      }

      setState(() => _publishing = false);
      // The screen lives both as a shell tab and as a pushed route.
      final shell = ShellScope.maybeOf(context);
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        shell?.go(0);
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              editing == null
                  ? '« ${_title.text.trim()} » est en attente de validation.'
                  : 'Événement mis à jour.',
            ),
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          PageHeader(
            title: editing == null
                ? 'Créer un Événement'
                : 'Modifier l\'Événement',
            showBack: Navigator.of(context).canPop(),
            actions: [
              IconButton(
                onPressed: () => ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Brouillon enregistré.')),
                  ),
                icon: const Icon(Icons.save_outlined, size: 21),
                tooltip: 'Enregistrer le brouillon',
              ),
              IconButton(
                onPressed: () => ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Guide organisateur : 10 % de commission EventHub, '
                        'versement à J+3.',
                      ),
                    ),
                  ),
                icon: const Icon(Icons.help_outline_rounded, size: 21),
                tooltip: 'Aide',
              ),
              Avatar(
                initials: AppScope.of(context).auth.user?.initials ?? 'EP',
                size: 32,
              ),
              const SizedBox(width: 8),
            ],
          ),
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 26),
                children: [
                  _CreateBanner(editing: widget.editing != null),
                  const SizedBox(height: 18),
                  const FieldLabel(
                    label: 'Bannière promotionnelle',
                    hint: 'Format 16:9',
                  ),
                  _BannerPicker(
                    picked: _bannerPicked,
                    categoryKey: _categoryKey,
                    onTap: () => setState(() => _bannerPicked = true),
                  ),
                  const SizedBox(height: 20),
                  const FieldLabel(
                    label: 'Titre de l\'événement',
                    required: true,
                    hint: 'Requis',
                  ),
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Au moins 5 caractères'
                        : null,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.title_rounded, size: 19),
                      hintText: 'Ex: Festival de Jazz de Tabarka',
                    ),
                  ),
                  const SizedBox(height: 16),
                  const FieldLabel(
                    label: 'Sous-titre',
                    hint: 'Affiché sous le titre',
                  ),
                  TextFormField(
                    controller: _tagline,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.short_text_rounded, size: 19),
                      hintText: 'Ex: 3 nuits sous les étoiles',
                    ),
                  ),
                  const SizedBox(height: 16),
                  const FieldLabel(label: 'Catégorie', required: true),
                  _CategoryDropdown(
                    value: _categoryKey,
                    onChanged: (value) => setState(() => _categoryKey = value),
                  ),
                  const SizedBox(height: 16),
                  FieldLabel(
                    label: 'Description',
                    hint:
                        '${_description.text.characters.length}/$_maxDescription',
                  ),
                  TextFormField(
                    controller: _description,
                    maxLines: 5,
                    maxLength: _maxDescription,
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                    onChanged: (_) => setState(() {}),
                    validator: (v) => (v == null || v.trim().length < 30)
                        ? 'Décrivez le programme en 30 caractères minimum'
                        : null,
                    style: const TextStyle(fontSize: 13, height: 1.5),
                    decoration: const InputDecoration(
                      hintText:
                          'Décrivez le programme, les artistes, les consignes '
                          'd\'accès...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const FieldLabel(label: 'Lieu', required: true),
                  TextFormField(
                    controller: _venue,
                    textCapitalization: TextCapitalization.words,
                    validator: (v) => (v == null || v.trim().length < 3)
                        ? 'Nom du lieu requis'
                        : null,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.place_rounded, size: 19),
                      hintText: 'Ex: Amphithéâtre Romain, Carthage',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final city in kCities.take(6))
                        GestureDetector(
                          onTap: () => setState(() {
                            _city = city.name;
                            _point = null;
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _city == city.name
                                  ? AppColors.primary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: _city == city.name
                                    ? AppColors.primary
                                    : AppColors.hairline,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _city == city.name
                                      ? Icons.check_rounded
                                      : Icons.place_rounded,
                                  size: 13,
                                  color: _city == city.name
                                      ? Colors.white
                                      : AppColors.inkFaint,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  city.name,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _city == city.name
                                        ? Colors.white
                                        : AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _GeoLocationRow(
                    city: _city,
                    point: _point,
                    onPick: () async {
                      final picked = await MapPicker.show(
                        context,
                        initial: _point ?? pointForCity(_city),
                      );
                      if (!mounted || picked == null) return;
                      setState(() => _point = picked);
                    },
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const FieldLabel(label: 'Date', required: true),
                            _PickerField(
                              icon: Icons.calendar_today_rounded,
                              value: eventDateLabel(_date),
                              onTap: _pickDate,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const FieldLabel(label: 'Heure', required: true),
                            _PickerField(
                              icon: Icons.schedule_rounded,
                              value: _time.format(context),
                              onTap: _pickTime,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const FieldLabel(
                              label: 'Prix (DT)',
                              hint: '0 = gratuit',
                            ),
                            TextFormField(
                              controller: _price,
                              keyboardType: TextInputType.number,
                              enabled: !_free,
                              validator: (v) {
                                if (_free) return null;
                                final parsed = double.tryParse(
                                  (v ?? '').trim(),
                                );
                                if (parsed == null || parsed <= 0) {
                                  return 'Prix invalide';
                                }
                                return null;
                              },
                              decoration: const InputDecoration(
                                hintText: '0',
                                suffixText: 'DT',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const FieldLabel(label: 'Capacité', required: true),
                            TextFormField(
                              controller: _capacity,
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                final parsed = int.tryParse((v ?? '').trim());
                                if (parsed == null || parsed < 10) {
                                  return '10 places minimum';
                                }
                                return null;
                              },
                              decoration: const InputDecoration(
                                hintText: 'Ex: 250',
                                prefixIcon: Icon(
                                  Icons.groups_rounded,
                                  size: 19,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Options de publication'),
                  const SizedBox(height: 8),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        _ToggleRow(
                          icon: Icons.paid_rounded,
                          title: 'Événement gratuit',
                          subtitle: 'Accès libre sans billet payant',
                          value: _free,
                          onChanged: (value) => setState(() => _free = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: editing == null
                        ? 'Publier l\'événement'
                        : 'Enregistrer les modifications',
                    icon: Icons.send_rounded,
                    loading: _publishing,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.inkFaint,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          editing == null
                              ? 'Votre événement sera examiné par l\'équipe '
                                    'EventHub avant d\'être mis en vente.'
                              : 'Vos modifications sont visibles dès '
                                    'l\'enregistrement.',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.inkFaint,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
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

class _CreateBanner extends StatelessWidget {
  const _CreateBanner({this.editing = false});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primarySoft, AppColors.primarySofter],
        ),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              editing ? Icons.edit_rounded : Icons.add_circle_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  editing ? 'Modifier l\'événement' : 'Nouvel Événement',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  editing
                      ? 'Mettez à jour les informations de votre événement.'
                      : 'Renseignez les détails pour publier sur EventHub Tunisie.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 7,
                  children: const [
                    Tag(
                      label: 'Tunisie',
                      icon: Icons.place_rounded,
                      dense: true,
                    ),
                    Tag(
                      label: 'Organisateur Pro',
                      icon: Icons.workspace_premium_rounded,
                      dense: true,
                      solid: true,
                      foreground: AppColors.warning,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerPicker extends StatelessWidget {
  const _BannerPicker({
    required this.picked,
    required this.categoryKey,
    required this.onTap,
  });

  final bool picked;
  final String categoryKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.heroFor(categoryKey);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 128,
        decoration: BoxDecoration(
          color: AppColors.primarySofter,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: picked ? AppColors.primary : AppColors.hairline,
            width: picked ? 1.6 : 1,
          ),
          gradient: picked
              ? LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
        ),
        child: Center(
          child: picked
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.image_rounded, color: Colors.white, size: 26),
                    SizedBox(height: 6),
                    Text(
                      'Bannière générée',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: const Icon(
                        Icons.upload_rounded,
                        size: 19,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Ajouter une image',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'JPG, PNG ou WEBP (max 5 MB)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 9),
                    const Tag(
                      label: 'Choisir un fichier',
                      icon: Icons.folder_open_rounded,
                      dense: true,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = kCategories.where((c) => c.key != 'tous').toList();
    return PopupMenuButton<String>(
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem(
            value: option.key,
            child: Row(
              children: [
                Icon(option.icon, size: 17, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(option.label, style: const TextStyle(fontSize: 13.5)),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.primarySofter,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Icon(
              categoryByKey(value).icon,
              size: 18,
              color: AppColors.inkFaint,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value.isEmpty
                    ? 'Sélectionner une catégorie'
                    : categoryByKey(value).label,
                style: const TextStyle(fontSize: 13.5),
              ),
            ),
            const Icon(
              Icons.expand_more_rounded,
              size: 18,
              color: AppColors.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.icon,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.primarySofter,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppColors.primary),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Geolocation row of the creation form: the venue can be pinned on the
/// hand-drawn map, or left to follow the city chosen above.
class _GeoLocationRow extends StatelessWidget {
  const _GeoLocationRow({
    required this.city,
    required this.point,
    required this.onPick,
  });

  final String city;
  final GeoPoint? point;
  final Future<void> Function() onPick;

  @override
  Widget build(BuildContext context) {
    const map = MapService();
    final picked = point;
    final near = picked == null ? null : map.nearestCity(picked);
    final km = picked == null || near?.point == null
        ? null
        : map.distanceKm(picked, near!.point!);

    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: picked == null ? AppColors.surface : AppColors.primarySofter,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: picked == null ? AppColors.hairline : AppColors.primary,
          ),
        ),
        child: Row(
          children: [
            Icon(
              picked == null ? Icons.gps_fixed_rounded : Icons.place_rounded,
              size: 18,
              color: picked == null ? AppColors.inkFaint : AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    picked == null
                        ? 'Géolocaliser sur la carte'
                        : near?.name ?? 'Hors ville',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    picked == null
                        ? 'Facultatif — le lieu suivra $city sur la carte'
                        : '${picked.label}'
                              '${km == null ? '' : ' · à ${km.round()} km de ${near?.name ?? city}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              picked == null ? 'Choisir' : 'Modifier',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 19,
          color: value ? AppColors.primary : AppColors.inkFaint,
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Per-event management view reached from "Gérer".
class ManageEventPage extends StatelessWidget {
  const ManageEventPage({super.key, required this.event});

  final AppEvent event;

  Future<void> _collect(BuildContext context, Booking booking) async {
    final state = AppScope.of(context);
    final paid = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer l\'encaissement'),
        content: Text(
          '${booking.attendeeName} a réglé ${dt(booking.total)} sur place ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Paiement reçu'),
          ),
        ],
      ),
    );
    if (paid != true || !context.mounted) return;
    final done = state.reservations.confirmBooking(booking.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            done
                ? 'Réservation ${booking.ref} encaissée.'
                : 'Cette réservation ne peut plus être encaissée.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final live = state.events.eventById(event.id) ?? event;
    final buyers = state.reservations.allBookings
        .where(
          (b) => b.eventId == live.id && b.status != BookingStatus.cancelled,
        )
        .toList();
    final unpaid = buyers
        .where((b) => b.status == BookingStatus.pending)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          PageHeader(title: 'Gérer l\'événement', subtitle: live.title),
          const SizedBox(height: 8),
          Row(
            children: [
              StatusTag(status: live.effectiveStatus),
              const Spacer(),
              if (live.effectiveStatus == EventStatus.draft)
                const Tag(
                  label: 'Validation par un administrateur',
                  icon: Icons.hourglass_top_rounded,
                  dense: true,
                ),
            ],
          ),
          const SizedBox(height: 10),
          EventHero(event: live, height: 150, showTitle: true),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  value: '${live.sold}',
                  label: 'Billets vendus',
                  icon: Icons.confirmation_number_rounded,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: StatCard(
                  value: '${live.remaining}',
                  label: 'Places restantes',
                  icon: Icons.event_available_rounded,
                  color: AppColors.info,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: StatCard(
                  value: _compactDt(live.revenue),
                  label: 'Recettes',
                  icon: Icons.trending_up_rounded,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Remplissage'),
                const SizedBox(height: 10),
                OccupancyBar(event: live),
                const SizedBox(height: 12),
                Text(
                  'Objectif de 100 % atteint le ${eventDateLabel(live.startsAt.add(Duration(days: (live.capacity - live.sold) ~/ 5 + 1)))}.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SectionHeader(title: 'Paliers de billetterie'),
          const SizedBox(height: 10),
          if (live.seatTiers.isEmpty)
            const AppCard(
              child: Text(
                'Tarif unique.',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (final tier in live.seatTiers)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              tier.label,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Tag(
                            label: live.availableIn(tier.label) == 0
                                ? 'Complet'
                                : '${live.availableIn(tier.label)} restantes',
                            dense: true,
                            foreground: live.availableIn(tier.label) == 0
                                ? AppColors.danger
                                : AppColors.success,
                            background: live.availableIn(tier.label) == 0
                                ? AppColors.dangerSoft
                                : AppColors.successSoft,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            dt(tier.price),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (unpaid.isNotEmpty) ...[
            const SizedBox(height: 14),
            SectionHeader(
              title: 'À encaisser à l\'entrée',
              action: Tag(label: '${unpaid.length}', dense: true),
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (final booking in unpaid)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${booking.attendeeName} • ${dt(booking.total)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${booking.tierLabel} • ${booking.ref}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          PrimaryButton(
                            key: ValueKey('collect-${booking.id}'),
                            label: 'Encaisser',
                            expand: false,
                            compact: true,
                            onPressed: () => _collect(context, booking),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SectionHeader(
            title: 'Derniers acheteurs',
            action: Tag(label: '${buyers.length}', dense: true),
          ),
          const SizedBox(height: 10),
          if (buyers.isEmpty)
            const AppCard(
              child: Text(
                'Aucune réservation pour cet événement.',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (final booking in buyers.take(5))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          Avatar(
                            initials: booking.attendeeName
                                .split(' ')
                                .take(2)
                                .map((part) => part.isEmpty ? '' : part[0])
                                .join(),
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  booking.attendeeName,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${booking.tierLabel} • ${booking.ref}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          BookingStatusTag(status: booking.status, dense: true),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Modifier l\'événement',
            icon: Icons.edit_rounded,
            onPressed: () => Nav.push(context, CreateEventPage(editing: live)),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Voir la page publique',
            icon: Icons.visibility_rounded,
            onPressed: () => Nav.toEvent(context, live),
          ),
        ],
      ),
    );
  }
}
