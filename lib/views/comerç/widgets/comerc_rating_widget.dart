import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/styles.dart';

class ComercRatingWidget extends StatelessWidget {
  final double? rating; // null = sin ressenyes
  final int totalReviews;

  const ComercRatingWidget({
    super.key,
    this.rating,
    this.totalReviews = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (rating == null || totalReviews == 0) {
      return Text(
        "Encara sense ressenyes",
        style: AppTextStyles.inputLabel,
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Estrelles amb partials
        ...List.generate(5, (index) {
          if (index < rating!.floor()) {
            return const Icon(
              Icons.star,
              color: AppColors.primary,
              size: 40,
            );
          } else if (index < rating!) {
            return const Icon(
              Icons.star_half,
              color: AppColors.primary,
              size: 40,
            );
          } else {
            return const Icon(
              Icons.star_border,
              color: AppColors.primary,
              size: 40,
            );
          }
        }),
        const SizedBox(width: 12),
        // Número i /5 junts
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: rating!.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const TextSpan(
                text: '/5',
                style: TextStyle(
                  fontSize: 20,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
