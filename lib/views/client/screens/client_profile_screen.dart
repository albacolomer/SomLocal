import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/services/storage_service.dart';
import 'package:somlocal/views/comerç/widgets/profile_logo_picker.dart';
import 'package:somlocal/views/client/widgets/profile_menu_button.dart';
import 'package:somlocal/views/client/screens/client_config_screen.dart';
import 'package:somlocal/views/client/screens/client_favorites_screen.dart';
import 'package:somlocal/views/client/screens/client_reviews_screen.dart';
import 'package:somlocal/views/auth/auth_wrapper.dart';

class ClientProfileScreen extends StatefulWidget {
  final VoidCallback? onNavigateToMap;

  const ClientProfileScreen({
    super.key,
    this.onNavigateToMap,
  });

  @override
  State<ClientProfileScreen> createState() => _ClientProfileScreenState();
}

class _ClientProfileScreenState extends State<ClientProfileScreen> {
  Map<String, dynamic>? _clientData;
  bool _loading = true;
  final _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    _loadClientData();
  }

  Future<void> _loadClientData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection("clients")
          .doc(user.uid)
          .get();

      if (doc.exists && mounted) {
        setState(() {
          _clientData = doc.data();
          _loading = false;
        });
      }
    }
  }

  Future<void> _uploadFotoPerfil(File file) async {
    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final fotoUrl = await _storageService.uploadClientFoto(file, user.uid);
        await FirebaseFirestore.instance
            .collection("clients")
            .doc(user.uid)
            .update({'foto_perfil_url': fotoUrl});

        if (mounted) {
          setState(() {
            _clientData?['foto_perfil_url'] = fotoUrl;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto de perfil actualitzada'),
              backgroundColor: AppColors.primary,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al pujar la foto: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }

    setState(() => _loading = false);
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Tancar sessió'),
        content: const Text('Estàs segur que vols tancar la sessió?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel·lar',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Tancar sessió'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthWrapper()),
          (_) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Column(
        children: [
          // Título
          const Text('PERFIL', style: AppTextStyles.title),
          const SizedBox(height: AppConstants.paddingLarge),

          // Avatar con foto editable
          ProfileLogoPicker(
            currentLogoUrl: _clientData?['foto_perfil_url'],
            onImageSelected: _uploadFotoPerfil,
            size: 120,
          ),
          const SizedBox(height: AppConstants.paddingMedium),

          // Nom Cognoms
          Text(
            '${_clientData?['nom'] ?? ''} ${_clientData?['cognoms'] ?? ''}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),

          // Email
          Text(
            _clientData?['email'] ?? '',
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingLarge),

          // Botón: Les meves ressenyes
          ProfileMenuButton(
            label: 'Les meves ressenyes',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ClientReviewsScreen(),
                ),
              );
            },
          ),

          // Botón: Favorits
          ProfileMenuButton(
            label: 'Favorits',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClientFavoritesScreen(
                    onNavigateToMap: widget.onNavigateToMap,
                  ),
                ),
              );
            },
          ),

          // Botón: Configuració
          ProfileMenuButton(
            label: 'Configuració',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ClientConfigScreen(),
                ),
              ).then((_) {
                // Recargar datos al volver de configuración
                _loadClientData();
              });
            },
          ),

          const SizedBox(height: AppConstants.paddingLarge),

          // Botón Tancar sessió
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _logout,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: AppConstants.paddingMedium,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AppConstants.borderRadiusMedium),
                ),
              ),
              child: const Text('Tancar sessió', style: AppTextStyles.buttonText),
            ),
          ),
        ],
      ),
    );
  }
}
