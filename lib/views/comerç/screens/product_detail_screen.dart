import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

class ProductDetailScreen extends StatelessWidget {
  final Map<String, dynamic> productData;

  const ProductDetailScreen({
    super.key,
    required this.productData,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header amb botó back
              Padding(
                padding: const EdgeInsets.all(AppConstants.paddingMedium),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              // Imatge del producte
              _buildProductImage(),

              const SizedBox(height: AppConstants.paddingLarge),

              // Títol del producte
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingLarge,
                ),
                child: Text(
                  productData['name'] ?? 'Sense títol',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),

              const SizedBox(height: AppConstants.paddingMedium),

              // Descripció del producte
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingLarge,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.paddingMedium),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius:
                        BorderRadius.circular(AppConstants.borderRadiusMedium),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    productData['description']?.toString().isNotEmpty == true
                        ? productData['description']
                        : 'Sense descripció',
                    style: TextStyle(
                      fontSize: 14,
                      color: productData['description']
                                  ?.toString()
                                  .isNotEmpty ==
                              true
                          ? AppColors.textPrimary
                          : AppColors.textPrimary.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppConstants.paddingLarge),

              // Preu del producte
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingLarge,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Preu',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatPrice(productData['price']),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppConstants.paddingLarge),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductImage() {
    final imageUrl = productData['image_url'] as String?;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLarge),
      child: Container(
        height: 400,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
      child: imageUrl != null && imageUrl.isNotEmpty
          ? Image.network(
              imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                    color: AppColors.primary,
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Icon(
                    Icons.image,
                    size: 80,
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                );
              },
            )
          : Center(
              child: Icon(
                Icons.image,
                size: 80,
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
      ),
    );
  }

  String _formatPrice(dynamic price) {
    final priceValue = price as double? ?? 0.0;
    return "${priceValue.toStringAsFixed(2).replaceAll('.', ',')}€";
  }
}
