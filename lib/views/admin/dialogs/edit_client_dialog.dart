import 'dart:io';
import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/admin_service.dart';
import 'package:somlocal/services/storage_service.dart';
import 'package:somlocal/views/comerç/widgets/profile_logo_picker.dart';

class EditClientDialog extends StatefulWidget {
  final Map<String, dynamic> clientData;

  const EditClientDialog({
    super.key,
    required this.clientData,
  });

  @override
  State<EditClientDialog> createState() => _EditClientDialogState();
}

class _EditClientDialogState extends State<EditClientDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomController;
  late final TextEditingController _cognomsController;
  late final TextEditingController _passwordController;

  File? _selectedImage;
  bool _loading = false;
  late bool _isBlocked;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController(text: widget.clientData['nom']);
    _cognomsController = TextEditingController(text: widget.clientData['cognoms']);
    _passwordController = TextEditingController();
    _isBlocked = widget.clientData['blocked'] == true;
  }

  @override
  void dispose() {
    _nomController.dispose();
    _cognomsController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final adminService = AdminService();
      final uid = widget.clientData['uid'];
      final Map<String, dynamic> updates = {};

      // Check what changed
      if (_nomController.text.trim() != widget.clientData['nom']) {
        updates['nom'] = _nomController.text.trim();
      }
      if (_cognomsController.text.trim() != widget.clientData['cognoms']) {
        updates['cognoms'] = _cognomsController.text.trim();
      }
      if (_isBlocked != (widget.clientData['blocked'] == true)) {
        updates['blocked'] = _isBlocked;
      }

      // Upload image if selected
      if (_selectedImage != null) {
        final storageService = StorageService();
        final imageUrl = await storageService.uploadClientFoto(_selectedImage!, uid);
        updates['foto_perfil_url'] = imageUrl;
      }

      // Update client if there are changes
      if (updates.isNotEmpty) {
        await adminService.updateClient(uid, updates);
      }

      // Update password separately if provided
      if (_passwordController.text.isNotEmpty) {
        // Note: Updating password for another user requires special permissions
        // For now, we'll skip this functionality as it requires admin SDK
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Canvi de contrasenya no implementat. Requereix permisos especials.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error actualitzant client: $e'),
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
        constraints: const BoxConstraints(maxWidth: 500),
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
                    'Editar Client',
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
                      // Profile photo picker
                      ProfileLogoPicker(
                        currentLogoUrl: widget.clientData['foto_perfil_url'],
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
                          labelText: 'Nom *',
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

                      // Cognoms
                      TextFormField(
                        controller: _cognomsController,
                        decoration: const InputDecoration(
                          labelText: 'Cognoms *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Els cognoms són obligatoris';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Email (read-only)
                      TextFormField(
                        initialValue: widget.clientData['email'],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                          enabled: false,
                          helperText: 'El correu no es pot modificar',
                        ),
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Password (optional)
                      TextFormField(
                        controller: _passwordController,
                        decoration: const InputDecoration(
                          labelText: 'Nova contrasenya (opcional)',
                          border: OutlineInputBorder(),
                          helperText: 'Deixa en blanc per no canviar',
                        ),
                        obscureText: true,
                        validator: (value) {
                          if (value != null && value.isNotEmpty && value.length < 6) {
                            return 'La contrasenya ha de tenir mínim 6 caràcters';
                          }
                          return null;
                        },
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
