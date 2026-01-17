import 'dart:io';
import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/admin_service.dart';
import 'package:somlocal/services/storage_service.dart';
import 'package:somlocal/views/comerç/widgets/profile_logo_picker.dart';
import 'package:somlocal/views/comerç/widgets/category_selector.dart';

class EditComercioDialog extends StatefulWidget {
  final Map<String, dynamic> comercioData;

  const EditComercioDialog({
    super.key,
    required this.comercioData,
  });

  @override
  State<EditComercioDialog> createState() => _EditComercioDialogState();
}

class _EditComercioDialogState extends State<EditComercioDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomController;
  late final TextEditingController _adrecaController;
  late final TextEditingController _telefonController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _instagramController;
  late final TextEditingController _descripcioController;

  late String _selectedCategory;
  File? _selectedImage;
  bool _loading = false;
  late bool _isBlocked;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController(text: widget.comercioData['nom']);
    _adrecaController = TextEditingController(text: widget.comercioData['adreca']);
    _telefonController = TextEditingController(text: widget.comercioData['telefon']);
    _whatsappController = TextEditingController(text: widget.comercioData['whatsapp'] ?? '');
    _instagramController = TextEditingController(text: widget.comercioData['instagram'] ?? '');
    _descripcioController = TextEditingController(text: widget.comercioData['descripcio'] ?? '');
    _selectedCategory = widget.comercioData['categoria'] ?? CategorySelector.categories[0];
    _isBlocked = widget.comercioData['blocked'] == true;
  }

  @override
  void dispose() {
    _nomController.dispose();
    _adrecaController.dispose();
    _telefonController.dispose();
    _whatsappController.dispose();
    _instagramController.dispose();
    _descripcioController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final adminService = AdminService();
      final uid = widget.comercioData['uid'];
      final Map<String, dynamic> updates = {};

      // Check what changed
      if (_nomController.text.trim() != widget.comercioData['nom']) {
        updates['nom'] = _nomController.text.trim();
      }
      if (_adrecaController.text.trim() != widget.comercioData['adreca']) {
        updates['adreca'] = _adrecaController.text.trim();
      }
      if (_telefonController.text.trim() != widget.comercioData['telefon']) {
        updates['telefon'] = _telefonController.text.trim();
      }
      if (_whatsappController.text.trim() != (widget.comercioData['whatsapp'] ?? '')) {
        updates['whatsapp'] = _whatsappController.text.trim();
      }
      if (_instagramController.text.trim() != (widget.comercioData['instagram'] ?? '')) {
        updates['instagram'] = _instagramController.text.trim();
      }
      if (_descripcioController.text.trim() != (widget.comercioData['descripcio'] ?? '')) {
        updates['descripcio'] = _descripcioController.text.trim();
      }
      if (_selectedCategory != widget.comercioData['categoria']) {
        updates['categoria'] = _selectedCategory;
      }
      if (_isBlocked != (widget.comercioData['blocked'] == true)) {
        updates['blocked'] = _isBlocked;
      }

      // Upload image if selected
      if (_selectedImage != null) {
        final storageService = StorageService();
        final imageUrl = await storageService.uploadComercLogo(_selectedImage!, uid);
        updates['logo_url'] = imageUrl;
      }

      // Update comercio if there are changes
      if (updates.isNotEmpty) {
        await adminService.updateComercio(uid, updates);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error actualitzant comerç: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.background,
      insetPadding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppConstants.borderRadiusMedium),
                  topRight: Radius.circular(AppConstants.borderRadiusMedium),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.edit, color: AppColors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Editar Comerç',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.paddingLarge),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Logo picker
                      ProfileLogoPicker(
                        currentLogoUrl: widget.comercioData['logo_url'],
                        onImageSelected: (file) {
                          setState(() {
                            _selectedImage = file;
                          });
                        },
                        size: 100,
                      ),
                      const SizedBox(height: AppConstants.paddingLarge),

                      // Nom
                      TextFormField(
                        controller: _nomController,
                        decoration: const InputDecoration(
                          labelText: 'Nom del comerç *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'El nom és obligatori';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Email (read-only)
                      TextFormField(
                        initialValue: widget.comercioData['email'],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                          enabled: false,
                          helperText: 'El correu no es pot modificar',
                        ),
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Categoria
                      DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Categoria *',
                          border: OutlineInputBorder(),
                        ),
                        items: CategorySelector.categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value!;
                          });
                        },
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Adreça
                      TextFormField(
                        controller: _adrecaController,
                        decoration: const InputDecoration(
                          labelText: 'Adreça *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'L\'adreça és obligatòria';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Telèfon
                      TextFormField(
                        controller: _telefonController,
                        decoration: const InputDecoration(
                          labelText: 'Telèfon *',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'El telèfon és obligatori';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // WhatsApp
                      TextFormField(
                        controller: _whatsappController,
                        decoration: const InputDecoration(
                          labelText: 'WhatsApp (opcional)',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Instagram
                      TextFormField(
                        controller: _instagramController,
                        decoration: const InputDecoration(
                          labelText: 'Instagram (opcional)',
                          border: OutlineInputBorder(),
                          prefixText: '@',
                        ),
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Descripció
                      TextFormField(
                        controller: _descripcioController,
                        decoration: const InputDecoration(
                          labelText: 'Descripció (opcional)',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 4,
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Status dropdown
                      DropdownButtonFormField<bool>(
                        value: _isBlocked,
                        decoration: const InputDecoration(
                          labelText: 'Estat',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: false,
                            child: Row(
                              children: [
                                Icon(Icons.check_circle, color: Colors.green, size: 20),
                                SizedBox(width: 8),
                                Text('Actiu'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: true,
                            child: Row(
                              children: [
                                Icon(Icons.block, color: AppColors.error, size: 20),
                                SizedBox(width: 8),
                                Text('Bloquejat'),
                              ],
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _isBlocked = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: AppColors.widgetSecondary,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _loading ? null : () => Navigator.pop(context),
                    child: const Text(
                      'Cancel·lar',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _loading ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Text('Guardar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
