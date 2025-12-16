import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/views/comerç/widgets/public_product_card.dart';

class ComercPublicProductsScreen extends StatefulWidget {
  final String comercioId;

  const ComercPublicProductsScreen({
    super.key,
    required this.comercioId,
  });

  @override
  State<ComercPublicProductsScreen> createState() =>
      _ComercPublicProductsScreenState();
}

class _ComercPublicProductsScreenState
    extends State<ComercPublicProductsScreen> {
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _loading = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('comercos')
          .doc(widget.comercioId)
          .collection('products')
          .where('actiu', isEqualTo: true)
          .orderBy('created_at', descending: true)
          .get();

      if (mounted) {
        setState(() {
          _products = snapshot.docs.map((doc) {
            return {
              'id': doc.id,
              ...doc.data(),
            };
          }).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant productes: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _loading = false);
      }
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 80,
            color: AppColors.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          const Text(
            'No hi ha productes disponibles',
            style: AppTextStyles.title,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with back button
            Padding(
              padding: const EdgeInsets.all(AppConstants.paddingMedium),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'PRODUCTES',
                    style: AppTextStyles.title,
                  ),
                ],
              ),
            ),

            // Products grid
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : _products.isEmpty
                      ? _buildEmptyState()
                      : GridView.builder(
                          padding:
                              const EdgeInsets.all(AppConstants.paddingMedium),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: AppConstants.paddingMedium,
                            mainAxisSpacing: AppConstants.paddingMedium,
                            childAspectRatio: 0.75,
                          ),
                          itemCount: _products.length,
                          itemBuilder: (context, index) {
                            final product = _products[index];
                            return PublicProductCard(
                              productData: product,
                              comercioId: widget.comercioId,
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
