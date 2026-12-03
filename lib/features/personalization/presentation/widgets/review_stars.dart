import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';

/// Icons avoid relying on a font's optional Unicode star glyphs.
class ReviewStars extends StatelessWidget {
  const ReviewStars(this.rating, {super.key});
  final int rating;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating trên 5 sao',
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
              color: AppColors.accent,
              size: 23,
            ),
        ],
      ),
    ),
  );
}
