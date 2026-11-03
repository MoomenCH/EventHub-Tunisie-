import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 1-5 star widget used by cards, reviews and the review editor.
class StarRating extends StatelessWidget {
  const StarRating({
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
