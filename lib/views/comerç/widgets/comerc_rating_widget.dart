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
        // 5 estrellas
        for (int i = 0; i < 5; i++)
          Icon(
            Icons.star,
            color: AppColors.primary,
            size: 40,
          ),
        const SizedBox(width: 12),
        // Número
        Text(
          rating!.toStringAsFixed(1),
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
