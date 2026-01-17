import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/admin_service.dart';
import 'package:somlocal/services/storage_service.dart';
import 'package:somlocal/views/comerç/widgets/profile_logo_picker.dart';

class CreateClientDialog extends StatefulWidget {
  const CreateClientDialog({super.key});

  @override
  State<CreateClientDialog> createState() => _CreateClientDialogState();
}

class _CreateClientDialogState extends State<CreateClientDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _cognomsController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  File? _selectedImage;
  bool _loading = false;

  @override
  void dispose() {
    _nomController.dispose();
    _cognomsController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final adminService = AdminService();
      String? imageUrl;
      final tempEmail = _emailController.text.trim();
      final tempPassword = _passwordController.text;

      // Create client first to get uid
      await adminService.createClient(
        nom: _nomController.text.trim(),
        cognoms: _cognomsController.text.trim(),
        email: tempEmail,
        password: tempPassword,
        fotoPerfilUrl: null,
      );

      // If image selected, upload and update
      if (_selectedImage != null) {
        // Login to get the created user's UID
        final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: tempEmail,
          password: tempPassword,
        );
        final uid = userCredential.user!.uid;

        final storageService = StorageService();
        imageUrl = await storageService.uploadClientFoto(_selectedImage!, uid);

        // Update client with image URL
        await adminService.updateClient(uid, {'foto_perfil_url': imageUrl});

        // Sign out the client
        await FirebaseAuth.instance.signOut();
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        String message = 'Error creant client';
        if (e.code == 'email-already-in-use') {
          message = 'Aquest correu electrònic ja està registrat';
        } else if (e.code == 'weak-password') {
          message = 'La contrasenya és massa feble';
        } else if (e.code == 'invalid-email') {
          message = 'El correu electrònic no és vàlid';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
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
                  const Icon(Icons.person_add, color: AppColors.white),
                  const SizedBox(width: 12),
                  const Text(
                    'Crear Client',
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
                        currentLogoUrl: null,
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

                      // Email
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email *',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'L\'email és obligatori';
                          }
                          if (!value.contains('@')) {
                            return 'Introdueix un email vàlid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Password
                      TextFormField(
                        controller: _passwordController,
                        decoration: const InputDecoration(
                          labelText: 'Contrasenya *',
                          border: OutlineInputBorder(),
                          helperText: 'Mínim 6 caràcters',
                        ),
                        obscureText: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'La contrasenya és obligatòria';
                          }
                          if (value.length < 6) {
                            return 'La contrasenya ha de tenir mínim 6 caràcters';
                          }
                          return null;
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
                    onPressed: _loading ? null : _handleCreate,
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
                        : const Text('Crear'),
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
