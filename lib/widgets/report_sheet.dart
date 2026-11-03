import 'package:flutter/material.dart';

import '../models/models.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Bottom sheet a member uses to flag a wrong address, a wrong schedule or a
/// misleading description. The report lands in the admin moderation queue.
class ReportSheet extends StatefulWidget {
  const ReportSheet({super.key, required this.event});

  final AppEvent event;

  static const minMessageLength = 12;

  static Future<void> show(BuildContext context, AppEvent event) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: ReportSheet(event: event),
      ),
    );
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  final TextEditingController _message = TextEditingController();
  String _reason = kReportReasons.first;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    final state = AppScope.of(context);
    final report = state.reports.submit(
      eventId: widget.event.id,
      reason: _reason,
      message: _message.text,
    );
    if (report == null) {
      setState(
        () => _error =
            'Décrivez le problème en ${ReportSheet.minMessageLength} '
            'caractères minimum.',
      );
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Signalement transmis à l\'équipe EventHub.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final alreadyFiled = state.reports.reportsFor(widget.event.id);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: 10),
            Text(
              'Signaler une erreur',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              widget.event.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            const FieldLabel(label: 'Motif'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final reason in kReportReasons)
                  _ReasonChip(
                    label: reason,
                    selected: reason == _reason,
                    onTap: () => setState(() => _reason = reason),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            FieldLabel(
              label: 'Détails',
              required: true,
              hint:
                  'Soyez précis : l\'administrateur ne voit que ce message '
                  'et le motif choisi.',
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('report-message'),
              controller: _message,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText:
                    'Ex : l\'entrée décrite est fermée, le vrai accès est '
                    'côté avenue…',
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ],
            if (alreadyFiled.isNotEmpty) ...[
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.mark_email_read_rounded,
                      size: 16,
                      color: AppColors.inkFaint,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${alreadyFiled.length} signalement(s) déjà '
                        'enregistrés pour cet événement.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            PrimaryButton(
              key: const ValueKey('report-submit'),
              label: 'Envoyer le signalement',
              icon: Icons.flag_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected)
              const Padding(
                padding: EdgeInsets.only(right: 5),
                child: Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: AppColors.primaryDark,
                ),
              ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primaryDark : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
