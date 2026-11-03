import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

/// White rounded container used for every card in the mockups.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.radius = AppRadius.lg,
    this.color = AppColors.surface,
    this.border,
    this.shadows = AppShadows.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final Color color;
  final BoxBorder? border;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadows,
        border: border,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Small pill badge: category, status, or metadata.
class Tag extends StatelessWidget {
  const Tag({
    super.key,
    required this.label,
    this.icon,
    this.background = AppColors.primarySoft,
    this.foreground = AppColors.primaryDark,
    this.dense = false,
    this.solid = false,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;
  final bool dense;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final bg = solid ? foreground : background;
    final fg = solid ? Colors.white : foreground;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 11,
        vertical: dense ? 3.5 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: dense ? 10.5 : 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusTag extends StatelessWidget {
  const StatusTag({super.key, required this.status, this.dense = false});

  final EventStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg) = switch (status) {
      EventStatus.open => (
        'Confirmé',
        Icons.verified_rounded,
        AppColors.successSoft,
        AppColors.success,
      ),
      EventStatus.almostFull => (
        'Presque complet',
        Icons.local_fire_department_rounded,
        AppColors.warningSoft,
        AppColors.warning,
      ),
      EventStatus.soldOut => (
        'Complet',
        Icons.lock_rounded,
        AppColors.dangerSoft,
        AppColors.danger,
      ),
      EventStatus.past => (
        'Terminé',
        Icons.history_rounded,
        AppColors.primarySoft,
        AppColors.inkSoft,
      ),
      EventStatus.draft => (
        'Brouillon',
        Icons.edit_rounded,
        AppColors.primarySoft,
        AppColors.inkSoft,
      ),
    };
    return Tag(
      label: label,
      icon: icon,
      background: bg,
      foreground: fg,
      dense: dense,
    );
  }
}

class BookingStatusTag extends StatelessWidget {
  const BookingStatusTag({super.key, required this.status, this.dense = false});

  final BookingStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg) = switch (status) {
      BookingStatus.pending => (
        'En attente',
        Icons.hourglass_top_rounded,
        AppColors.warningSoft,
        AppColors.warning,
      ),
      BookingStatus.confirmed => (
        'Confirmé',
        Icons.verified_rounded,
        AppColors.successSoft,
        AppColors.success,
      ),
      BookingStatus.validated => (
        'Validé',
        Icons.check_circle_rounded,
        AppColors.infoSoft,
        AppColors.info,
      ),
      BookingStatus.cancelled => (
        'Annulé',
        Icons.cancel_rounded,
        AppColors.dangerSoft,
        AppColors.danger,
      ),
    };
    return Tag(
      label: label,
      icon: icon,
      background: bg,
      foreground: fg,
      dense: dense,
    );
  }
}

class CategoryTag extends StatelessWidget {
  const CategoryTag({super.key, required this.categoryKey, this.dense = false});

  final String categoryKey;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final category = categoryByKey(categoryKey);
    final (bg, fg) = switch (categoryKey) {
      'sportif' => (AppColors.infoSoft, AppColors.info),
      'divertissement' => (AppColors.warningSoft, AppColors.warning),
      'plein-air' => (AppColors.successSoft, AppColors.success),
      'traditionnel' => (AppColors.dangerSoft, AppColors.danger),
      _ => (AppColors.primarySoft, AppColors.primaryDark),
    };
    return Tag(
      label: category.label,
      icon: category.icon,
      background: bg,
      foreground: fg,
      dense: dense,
    );
  }
}

/// Filled violet call-to-action, the dominant button in the mockups.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.trailingIcon,
    this.expand = true,
    this.danger = false,
    this.compact = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool expand;
  final bool danger;
  final bool compact;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.primary;
    return SizedBox(
      width: expand ? double.infinity : null,
      height: compact ? 42 : 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          gradient: onPressed == null || loading
              ? null
              : LinearGradient(
                  colors: [color, Color.lerp(color, Colors.black, 0.22)!],
                ),
          color: onPressed == null || loading ? color.withValues(alpha: 0.4) : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: loading ? null : onPressed,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  if (loading)
                    const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, size: 18, color: Colors.white),
                  if (icon != null || loading) const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: compact ? 13 : 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: 8),
                    Icon(trailingIcon, size: 18, color: Colors.white),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.compact = false,
    this.foreground = AppColors.ink,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool expand;
  final bool compact;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: expand ? double.infinity : null,
      height: compact ? 42 : 52,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: foreground),
        label: Text(
          label,
          style: TextStyle(
            fontSize: compact ? 13 : 15,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          backgroundColor: Colors.white,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.showRule = false,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final bool showRule;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          ),
        ),
        if (showRule)
          Container(
            width: 34,
            height: 3,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        if (action != null) ?action,
      ],
    );
  }
}

class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.size = 15,
    this.count,
  });

  final double rating;
  final double size;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : rating >= i - 0.5
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded,
            size: size,
            color: AppColors.gold,
          ),
        if (count != null) ...[
          const SizedBox(width: 5),
          Text(
            '($count avis)',
            style: TextStyle(fontSize: size - 3.5, color: AppColors.inkSoft),
          ),
        ],
      ],
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.initials,
    this.size = 40,
    this.color = AppColors.primary,
  });

  final String initials;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, AppColors.primaryDark, 0.55)!],
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class LabeledDivider extends StatelessWidget {
  const LabeledDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: AppColors.inkFaint,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel({
    super.key,
    required this.label,
    this.required = false,
    this.hint,
  });

  final String label;
  final bool required;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7, top: 2),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (required)
                  const Text(' *', style: TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
            ),
          ),
          if (hint != null)
            Text(hint!, style: const TextStyle(fontSize: 11, color: AppColors.inkFaint)),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.color = AppColors.primary,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: color),
                ),
                const SizedBox(width: 7),
              ],
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: color,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

class OccupancyBar extends StatelessWidget {
  const OccupancyBar({
    super.key,
    required this.event,
    this.showLabel = true,
  });

  final AppEvent event;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final ratio = event.occupancy.clamp(0.0, 1.0);
    final color = ratio >= 0.95
        ? AppColors.danger
        : ratio >= 0.85
        ? AppColors.warning
        : AppColors.primary;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: ratio),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: AppColors.primarySoft,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 10),
          Text(
            '${event.sold} / ${event.capacity}  (${(ratio * 100).round()}%)',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ],
    );
  }
}

/// A 220px-tall generated "photo" for an event: category gradient plus a
/// painted motif. Stands in for the photography in the mockups so the demo
/// ships without external image assets.
class EventHero extends StatelessWidget {
  const EventHero({
    super.key,
    required this.event,
    this.height = 150,
    this.badges = true,
    this.price,
    this.favourite = false,
    this.onFavourite,
    this.showTitle = false,
  });

  final AppEvent event;
  final double height;
  final bool badges;
  final double? price;
  final bool favourite;
  final VoidCallback? onFavourite;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.heroFor(event.categoryKey);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
              ),
            ),
            CustomPaint(painter: _HeroMotif(event.categoryKey)),
            Positioned(
              left: 10,
              right: 10,
              top: 10,
              child: badges
                  ? Row(
                      children: [
                        CategoryTag(categoryKey: event.categoryKey, dense: true),
                        const Spacer(),
                        StatusTag(status: event.effectiveStatus, dense: true),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
            if (price != null)
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    boxShadow: AppShadows.floating,
                  ),
                  child: Text(
                    event.isFree ? 'Gratuit' : dt(price!),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            if (onFavourite != null)
              Positioned(
                left: 10,
                bottom: 10,
                child: _FavouriteButton(
                  active: favourite,
                  onPressed: onFavourite!,
                ),
              ),
            if (showTitle)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    shadows: [Shadow(color: Color(0x99000000), blurRadius: 12, offset: Offset(0, 2))],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FavouriteButton extends StatelessWidget {
  const _FavouriteButton({required this.active, required this.onPressed});

  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(
            active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 17,
            color: active ? AppColors.danger : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _HeroMotif extends CustomPainter {
  const _HeroMotif(this.categoryKey);

  final String categoryKey;

  @override
  void paint(Canvas canvas, Size size) {
    switch (categoryKey) {
      case 'sportif':
        _paintStadium(canvas, size);
      case 'divertissement':
        _paintSpotlights(canvas, size);
      case 'plein-air':
        _paintDunes(canvas, size);
      case 'traditionel':
        _paintArabesque(canvas, size);
      default:
        _paintArches(canvas, size);
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.6, -0.7),
          colors: [Colors.white.withValues(alpha: 0.16), Colors.transparent],
          radius: 1.1,
        ).createShader(Offset.zero & size),
    );
  }

  void _paintArches(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    const columns = 6;
    final w = size.width / columns;
    for (var i = 0; i < columns; i++) {
      final left = i * w + w * 0.16;
      final right = left + w * 0.68;
      final top = size.height * 0.42;
      final path = Path()
        ..moveTo(left, size.height)
        ..lineTo(left, top + w * 0.34)
        ..arcToPoint(
          Offset(right, top + w * 0.34),
          radius: Radius.circular(w * 0.34),
        )
        ..lineTo(right, size.height);
      canvas.drawPath(path, paint);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.94, size.width, size.height * 0.06),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );
  }

  void _paintStadium(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final field = Rect.fromLTWH(
      size.width * 0.1,
      size.height * 0.45,
      size.width * 0.8,
      size.height * 0.5,
    );
    canvas.drawRect(field, paint);
    canvas.drawLine(
      Offset(field.center.dx, field.top),
      Offset(field.center.dx, field.bottom),
      paint,
    );
    canvas.drawCircle(field.center, field.height * 0.24, paint);
    for (var i = 0; i < 5; i++) {
      final band = Paint()
        ..color = Colors.white.withValues(alpha: 0.05)
        ..style = PaintingStyle.fill;
      canvas.drawRect(
        Rect.fromLTWH(
          size.width * (0.02 + i * 0.2),
          0,
          size.width * 0.09,
          size.height * 0.4,
        ),
        band,
      );
    }
  }

  void _paintSpotlights(Canvas canvas, Size size) {
    for (var i = 0; i < 4; i++) {
      final cx = size.width * (0.18 + i * 0.22);
      final path = Path()
        ..moveTo(cx, 0)
        ..lineTo(cx - size.width * 0.14, size.height)
        ..lineTo(cx + size.width * 0.14, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.22),
              Colors.transparent,
            ],
          ).createShader(path.getBounds()),
      );
    }
  }

  void _paintDunes(Canvas canvas, Size size) {
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.26),
      size.height * 0.14,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    for (var i = 0; i < 3; i++) {
      final path = Path()
        ..moveTo(0, size.height)
        ..quadraticBezierTo(
          size.width * (0.3 + i * 0.1),
          size.height * (0.55 + i * 0.14),
          size.width,
          size.height * (0.72 + i * 0.1),
        )
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = Colors.black.withValues(alpha: 0.1 + i * 0.06),
      );
    }
  }

  void _paintArabesque(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    const step = 46.0;
    for (var x = step * 0.5; x < size.width + step; x += step) {
      for (var y = step * 0.5; y < size.height + step; y += step) {
        final r = step * 0.34;
        canvas.drawPath(
          Path()
            ..moveTo(x, y - r)
            ..lineTo(x + r, y)
            ..lineTo(x, y + r)
            ..lineTo(x - r, y)
            ..close(),
          paint,
        );
        canvas.drawCircle(Offset(x, y), r * 0.42, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HeroMotif old) => old.categoryKey != categoryKey;
}

/// Bottom navigation shared by the attendee and organiser shells.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
  });

  final List<BottomNavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppShadows.floating,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavItem(
                  item: items[i],
                  selected: i == index,
                  onTap: () => onChanged(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BottomNavItem {
  const BottomNavItem(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final BottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.inkFaint;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppColors.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Icon(
                selected ? item.activeIcon : item.icon,
                size: 21,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded top sheet wrapper matching the "Laisser un avis" mockup.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required Widget Function(BuildContext) builder,
  bool expand = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final sheet = Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: builder(context),
      );
      return expand
          ? SizedBox(height: MediaQuery.sizeOf(context).height * 0.86, child: sheet)
          : sheet;
    },
  );
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key, this.title, this.onClose});

  final String? title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 14, 6),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.hairline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ),
          if (onClose != null)
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 20),
                color: AppColors.inkSoft,
              ),
            ),
        ],
      ),
    );
  }
}
