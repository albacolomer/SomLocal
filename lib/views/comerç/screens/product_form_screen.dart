import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/services/storage_service.dart';
import 'package:somlocal/views/comerç/widgets/product_image_picker.dart';
import 'package:somlocal/views/comerç/widgets/product_category_selector.dart';

enum ProductFormMode { add, edit }

class ProductFormScreen extends StatefulWidget {
  final ProductFormMode mode;
  final String? productId;
  final Map<String, dynamic>? productData;

  const ProductFormScreen({
    super.key,
    required this.mode,
    this.productId,
    this.productData,
  });

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();

  String _selectedCategory = "Decoració";
  File? _selectedImageFile;
  String? _currentImageUrl;
  bool _loading = false;
  bool _isSaving = false;
  bool _actiu = true;

  final _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    if (widget.mode == ProductFormMode.edit && widget.productData != null) {
      _loadProductData();
    }
  }

  void _loadProductData() {
    setState(() {
      _loading = true;
    });

    final data = widget.productData!;
    _nameController.text = data['name'] ?? '';
    _descriptionController.text = data['description'] ?? '';

    // Format price for display
    final price = data['price'];
    if (price != null) {
      _priceController.text = price.toString().replaceAll('.', ',');
    }

    _selectedCategory = data['category'] ?? 'Decoració';
    _currentImageUrl = data['image_url'];
    _actiu = data['actiu'] ?? true;

    setState(() {
      _loading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El nom és obligatori';
    }
    if (value.length > 100) {
      return 'El nom no pot superar els 100 caràcters';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El preu és obligatori';
    }
    final price = double.tryParse(value.replaceAll(',', '.'));
    if (price == null || price <= 0) {
      return 'Introdueix un preu vàlid superior a 0';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    if (value != null && value.length > 500) {
      return 'La descripció no pot superar els 500 caràcters';
    }
    return null;
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('No s\'ha trobat l\'usuari');
      }

      // Generate product ID for new products
      final productId = widget.mode == ProductFormMode.add
          ? FirebaseFirestore.instance.collection('temp').doc().id
          : widget.productId!;

      // Upload image if selected
      String? imageUrl = _currentImageUrl;
      if (_selectedImageFile != null) {
        imageUrl = await _storageService.uploadProductImage(
          _selectedImageFile!,
          user.uid,
          productId,
        );
      }

      // Parse price
      final price = double.parse(_priceController.text.replaceAll(',', '.'));

      // Prepare product data
      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': price,
        'category': _selectedCategory,
        'image_url': imageUrl ?? '',
        'actiu': _actiu,
        'comercio_uid': user.uid,
        'updated_at': DateTime.now(),
      };

      // Add created_at only for new products
      if (widget.mode == ProductFormMode.add) {
        productData['created_at'] = DateTime.now();
      }

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('comercos')
          .doc(user.uid)
          .collection('products')
          .doc(productId)
          .set(productData, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producte guardat correctament'),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteProduct() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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

    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Delete from Firestore
      await FirebaseFirestore.instance
          .collection('comercos')
          .doc(user.uid)
          .collection('products')
          .doc(widget.productId)
          .delete();

      // Delete image from Storage
      await _storageService.deleteProductImage(user.uid, widget.productId!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producte eliminat'),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al eliminar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _togglePause() async {
    setState(() => _actiu = !_actiu);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
        ),
        backgroundColor: AppColors.background,
        body: const Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.mode == ProductFormMode.add
              ? 'AFEGIR PRODUCTE'
              : 'EDITAR PRODUCTE',
          style: AppTextStyles.title,
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image picker
              ProductImagePicker(
                currentImageUrl: _currentImageUrl,
                selectedImageFile: _selectedImageFile,
                onImageSelected: (file) {
                  setState(() {
                    _selectedImageFile = file;
                  });
                },
                height: 200,
              ),
              const SizedBox(height: AppConstants.paddingLarge),

              // Name field
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Nom del producte',
                  filled: true,
                  fillColor: AppColors.widgetSecondary,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: _validateName,
                maxLength: 100,
              ),
              const SizedBox(height: AppConstants.paddingMedium),

              // Description field
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Descripció',
                  hintText: 'Afegeix descripció',
                  filled: true,
                  fillColor: AppColors.widgetSecondary,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: _validateDescription,
                maxLines: 4,
                maxLength: 500,
              ),
              const SizedBox(height: AppConstants.paddingMedium),

              // Price field
              TextFormField(
                controller: _priceController,
                decoration: InputDecoration(
                  labelText: 'Preu (€)',
                  filled: true,
                  fillColor: AppColors.widgetSecondary,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                    borderSide: BorderSide.none,
                  ),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _validatePrice,
              ),
              const SizedBox(height: AppConstants.paddingMedium),

              // Category selector
              ProductCategorySelector(
                currentCategory: _selectedCategory,
                onSave: (category) {
                  setState(() {
                    _selectedCategory = category;
                  });
                },
              ),
              const SizedBox(height: AppConstants.paddingLarge),

              // Buttons
              if (widget.mode == ProductFormMode.edit) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _togglePause,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppConstants.paddingMedium,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                          ),
                        ),
                        child: Text(_actiu ? 'Pausar' : 'Activar'),
                      ),
                    ),
                    const SizedBox(width: AppConstants.paddingMedium),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _deleteProduct,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppConstants.paddingMedium,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                          ),
                        ),
                        child: const Text('Eliminar'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.paddingMedium),
              ],

              // Save button
              ElevatedButton(
                onPressed: _isSaving ? null : _saveProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.paddingMedium,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: AppColors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Guardar',
                        style: AppTextStyles.buttonText,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
