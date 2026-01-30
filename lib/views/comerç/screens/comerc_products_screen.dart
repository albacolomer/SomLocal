import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/services/storage_service.dart';
import 'package:somlocal/views/comerç/widgets/product_card.dart';
import 'package:somlocal/views/comerç/screens/product_form_screen.dart';

class ComercProductsScreen extends StatefulWidget {
  const ComercProductsScreen({super.key});

  @override
  State<ComercProductsScreen> createState() => _ComercProductsScreenState();
}

class _ComercProductsScreenState extends State<ComercProductsScreen> {
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;
  final _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _loading = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('comercos')
          .doc(user.uid)
          .collection('products')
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

  Future<void> _addProduct() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProductFormScreen(
          mode: ProductFormMode.add,
        ),
      ),
    );

    if (result == true) {
      _loadProducts();
    }
  }

  Future<void> _editProduct(Map<String, dynamic> product) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(
          mode: ProductFormMode.edit,
          productId: product['id'],
          productData: product,
        ),
      ),
    );

    if (result == true) {
      _loadProducts();
    }
  }

  Future<void> _deleteProduct(String productId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Eliminar producte'),
        content: const Text('Estàs segur que vols eliminar aquest producte?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel·lar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Delete from Firestore
      await FirebaseFirestore.instance
          .collection('comercos')
          .doc(user.uid)
          .collection('products')
          .doc(productId)
          .delete();

      // Delete image from Storage
      await _storageService.deleteProductImage(user.uid, productId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producte eliminat'),
            backgroundColor: AppColors.primary,
          ),
        );
        _loadProducts();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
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
            'No tens productes encara',
            style: AppTextStyles.title,
          ),
          const SizedBox(height: 8),
          Text(
            'Toca el botó + per afegir-ne un',
            style: AppTextStyles.link,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              child: const Text(
                'ELS MEUS PRODUCTES',
                style: AppTextStyles.title,
              ),
            ),
            Expanded(
              child: _products.isEmpty
                  ? _buildEmptyState()
                  : GridView.builder(
                      padding: const EdgeInsets.all(AppConstants.paddingMedium),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: AppConstants.paddingMedium,
                        mainAxisSpacing: AppConstants.paddingMedium,
                        childAspectRatio: 0.75,
                      ),
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final product = _products[index];
                        return ProductCard(
                          productId: product['id'],
                          productData: product,
                          onEdit: () => _editProduct(product),
                          onDelete: () => _deleteProduct(product['id']),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addProduct,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.white),
      ),
    );
  }
}
