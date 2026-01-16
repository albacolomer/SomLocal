import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

class ComercioCard extends StatelessWidget {
  final Map<String, dynamic> comercioData;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;
  final double? averageRating;
  final int totalReviews;

  const ComercioCard({
    super.key,
    required this.comercioData,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteTap,
    this.averageRating,
    this.totalReviews = 0,
  });

  @override
  Widget build(BuildContext context) {
    final logoUrl = comercioData['logo_url'] as String?;
    final nom = comercioData['nom'] as String? ?? 'Sense nom';

    return GestureDetector(
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMedium,
          vertical: AppConstants.paddingSmall,
        ),
        elevation: 2,
        color: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Row(
            children: [
              // Logo del comercio
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppConstants.borderRadiusSmall),
                  image: logoUrl != null && logoUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(logoUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: logoUrl == null || logoUrl.isEmpty
                    ? Icon(
                        Icons.store,
                        size: 40,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      )
                    : null,
              ),

              const SizedBox(width: AppConstants.paddingMedium),

              // Nombre y rating
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nom,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (totalReviews > 0)
                      Row(
                        children: [
                          ...List.generate(5, (index) {
                            if (index < averageRating!.floor()) {
                              return const Icon(
                                Icons.star,
                                color: AppColors.primary,
                                size: 14,
                              );
                            } else if (index < averageRating!) {
                              return const Icon(
                                Icons.star_half,
                                color: AppColors.primary,
                                size: 14,
                              );
                            } else {
                              return const Icon(
                                Icons.star_border,
                                color: AppColors.primary,
                                size: 14,
                              );
                            }
                          }),
                          const SizedBox(width: 4),
                          Text(
                            '${averageRating!.toStringAsFixed(1)} ($totalReviews)',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      )
                    else
                      Text(
                        'Encara no hi ha ressenyes',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary.withValues(alpha: 0.6),
                        ),
                      ),
                  ],
                ),
              ),

              // Iconos de favorito y flecha
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? AppColors.primary : AppColors.textPrimary,
                    ),
                    onPressed: onFavoriteTap,
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: AppColors.textPrimary.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
