import 'package:flutter/material.dart';

import '../../providers/app_providers.dart';
import '../../services/seed_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/page_header.dart';
import '../../widgets/star_rating.dart';

class MyReviewsPage extends StatelessWidget {
  const MyReviewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final mine = state.reviews.myReviews;
    final pending = state.reviews.reviewableEvents;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          const PageHeader(title: 'Mes Avis'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                AppCard(
                  onTap: pending.isEmpty
                      ? null
                      : () => _openSheet(context, pending.first.id),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.rate_review_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pending.isEmpty
                                  ? 'Rien à noter pour l\'instant'
                                  : 'Laisser un avis',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              pending.isEmpty
                                  ? 'Vos avis s\'affichent après validation de vos billets.'
                                  : 'Évaluez ${pending.first.title}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (pending.isNotEmpty)
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.inkFaint,
                        ),
                    ],
                  ),
                ),
                if (pending.length > 1) ...[
                  const SizedBox(height: 14),
                  const SectionHeader(title: 'En attente d\'avis'),
                  const SizedBox(height: 10),
                  for (final event in pending.skip(1))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.all(10),
                        onTap: () => _openSheet(context, event.id),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 46,
                              height: 46,
                              child: EventHero(
                                event: event,
                                height: 46,
                                badges: false,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                event.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Tag(label: 'Noter', dense: true, solid: true),
                          ],
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                SectionHeader(
                  title: 'Mes avis publiés',
                  action: Tag(label: '${mine.length}', dense: true),
                ),
                const SizedBox(height: 10),
                if (mine.isEmpty)
                  const AppCard(
                    child: Text(
                      'Vous n\'avez pas encore publié d\'avis.',
                      style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
                    ),
                  )
                else
                  for (final review in mine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ReviewTile(review: review),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openSheet(BuildContext context, String eventId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LeaveReviewSheet(eventId: eventId),
    );
  }
}

class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review, this.showEvent = true});

  final Review review;
  final bool showEvent;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final mine = state.reviews.isMine(review);
    final event = showEvent ? state.events.eventById(review.eventId) : null;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(
                initials: mine
                    ? (state.auth.user?.initials ?? 'YS')
                    : review.author.characters.take(2).toString(),
                size: 34,
                color: mine ? AppColors.primary : AppColors.info,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mine ? 'Vous' : review.author,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Publié le ${eventDateLabel(review.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StarRating(rating: review.rating.toDouble(), size: 13),
            ],
          ),
          if (event != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: EventHero(event: event, height: 40, badges: false),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(
            '« ${review.body} »',
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              fontStyle: FontStyle.italic,
            ),
          ),
          if (review.themes.isNotEmpty) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final theme in review.themes)
                  Tag(label: theme, icon: Icons.check_rounded, dense: true),
              ],
            ),
          ],
          const SizedBox(height: 11),
          const Divider(height: 1),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  review.helpful == 1
                      ? '1 personne a trouvé cet avis utile'
                      : '${review.helpful} personnes ont trouvé cet avis utile',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: review.markedHelpful
                    ? null
                    : () => state.reviews.markHelpful(review.id),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(
                    color: review.markedHelpful
                        ? AppColors.success
                        : AppColors.primary,
                  ),
                  foregroundColor: review.markedHelpful
                      ? AppColors.success
                      : AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                icon: Icon(
                  review.markedHelpful
                      ? Icons.thumb_up_rounded
                      : Icons.thumb_up_outlined,
                  size: 13,
                ),
                label: Text(
                  review.markedHelpful ? 'Utile' : 'Utile',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The "Laisser un avis" sheet from the mockups: stars, free text with a
/// counter, and selectable highlight chips.
class LeaveReviewSheet extends StatefulWidget {
  const LeaveReviewSheet({super.key, required this.eventId});

  final String eventId;

  @override
  State<LeaveReviewSheet> createState() => _LeaveReviewSheetState();
}

class _LeaveReviewSheetState extends State<LeaveReviewSheet> {
  static const _maxChars = 500;

  final _text = TextEditingController();
  final _picked = <String>{};
  int _rating = 5;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _publish() {
    if (_text.text.trim().length < 15) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Décrivez votre expérience en 15 caractères minimum.',
            ),
          ),
        );
      return;
    }
    setState(() => _saving = true);
    Future.delayed(const Duration(milliseconds: 550), () {
      if (!mounted) return;
      AppScope.of(context).reviews.addReview(
        eventId: widget.eventId,
        rating: _rating,
        body: _text.text.trim(),
        themes: _picked.toList(),
      );
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final event = state.events.eventById(widget.eventId);
    if (event == null) return const SizedBox.shrink();

    final label = switch (_rating) {
      5 => 'Excellent',
      4 => 'Très bien',
      3 => 'Correct',
      2 => 'Décevant',
      _ => 'À éviter',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            Text(
              'Laisser un avis',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Évaluez votre expérience pour ${event.title}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            AppCard(
              color: AppColors.primarySofter,
              border: Border.all(color: AppColors.hairline),
              shadows: null,
              child: Column(
                children: [
                  const Text(
                    'VOTRE ÉVALUATION',
                    style: TextStyle(
                      fontSize: 9.5,
                      letterSpacing: 0.9,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkFaint,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var star = 1; star <= 5; star++)
                        GestureDetector(
                          onTap: () => setState(() => _rating = star),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: AnimatedScale(
                              duration: const Duration(milliseconds: 150),
                              scale: star <= _rating ? 1.08 : 1,
                              child: Icon(
                                star <= _rating
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 34,
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$label - $_rating/5',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel(
              label: 'Votre retour d\'expérience',
              required: true,
            ),
            TextFormField(
              controller: _text,
              maxLines: 5,
              maxLength: _maxChars,
              buildCounter: (
                context, {
                required currentLength,
                required isFocused,
                maxLength,
              }) => null,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 13, height: 1.5),
              decoration: const InputDecoration(
                hintText:
                    'Racontez l\'ambiance, l\'acoustique, l\'accueil, '
                    'l\'organisation...',
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${_text.text.characters.length}/$_maxChars',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const FieldLabel(label: 'Points forts observés', hint: 'Optionnel'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final theme in kReviewThemes)
                  _ThemeChip(
                    label: theme,
                    selected: _picked.contains(theme),
                    onTap: () => setState(() {
                      if (!_picked.remove(theme)) _picked.add(theme);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: 'Publier l\'avis',
              icon: Icons.send_rounded,
              loading: _saving,
              onPressed: _publish,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.check_rounded : Icons.add_rounded,
              size: 13,
              color: selected ? Colors.white : AppColors.inkFaint,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
