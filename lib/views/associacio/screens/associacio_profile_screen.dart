import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/services/storage_service.dart';
import 'package:somlocal/views/comerç/widgets/profile_logo_picker.dart';
import 'package:somlocal/views/comerç/widgets/editable_field.dart';
import 'package:somlocal/views/auth/auth_wrapper.dart';

class AssociacioProfileScreen extends StatefulWidget {
  const AssociacioProfileScreen({super.key});

  @override
  State<AssociacioProfileScreen> createState() =>
      _AssociacioProfileScreenState();
}

class _AssociacioProfileScreenState extends State<AssociacioProfileScreen> {
  Map<String, dynamic>? _associacioData;
  bool _loading = true;
  final _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    _loadAssociacioData();
  }

  Future<void> _loadAssociacioData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection("associacions")
          .doc(user.uid)
          .get();

      if (doc.exists && mounted) {
        setState(() {
          _associacioData = doc.data();
          _loading = false;
        });
      }
    }
  }

  Future<void> _updateField(String field, dynamic value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection("associacions")
          .doc(user.uid)
          .update({field: value});

      setState(() {
        _associacioData?[field] = value;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Actualitzat correctament'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    }
  }

  Future<void> _uploadLogo(File file) async {
    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final logoUrl =
            await _storageService.uploadAssociacioLogo(file, user.uid);
        await _updateField('logo_url', logoUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Logo actualitzat'),
              backgroundColor: AppColors.primary,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al pujar el logo: $e'),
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
        title: const Text(
          'Tancar sessió',
          style: TextStyle(color: AppColors.primary),
        ),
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

          // Logo editable
          ProfileLogoPicker(
            currentLogoUrl: _associacioData?['logo_url'],
            onImageSelected: _uploadLogo,
            size: 120,
          ),

          const SizedBox(height: AppConstants.paddingLarge),

          // Nombre de la asociación (editable inline)
          EditableField(
            label: 'Nom de l\'associació',
            value: _associacioData?['nom'] ?? '',
            onSave: (value) => _updateField('nom', value),
          ),

          // Sector (editable inline)
          EditableField(
            label: 'Sector',
            value: _associacioData?['categoria'] ?? '',
            icon: Icons.category,
            onSave: (value) => _updateField('categoria', value),
          ),

          // Municipi (editable inline)
          EditableField(
            label: 'Municipi',
            value: _associacioData?['municipi'] ?? '',
            icon: Icons.location_on,
            onSave: (value) => _updateField('municipi', value),
          ),

          // Descripción (editable inline)
          EditableField(
            label: 'Descripció',
            value: _associacioData?['descripcio'] ?? '',
            icon: Icons.description,
            maxLines: 5,
            onSave: (value) => _updateField('descripcio', value),
          ),

          const SizedBox(height: AppConstants.paddingMedium),

          // Email (read-only) - Similar a EditableField pero sin edición
          Container(
            margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            decoration: BoxDecoration(
              color: AppColors.widgetSecondary.withValues(alpha: 0.5),
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusMedium),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.email, size: 18, color: Colors.red),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Email',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.lock,
                      size: 18,
                      color: AppColors.textPrimary.withValues(alpha: 0.3),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _associacioData?['email'] ?? '',
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),

          // Teléfono (editable con icono lápiz)
          EditableField(
            label: 'Telèfon',
            value: _associacioData?['telefon'] ?? '',
            icon: Icons.phone,
            keyboardType: TextInputType.phone,
            onSave: (value) => _updateField('telefon', value),
          ),

          // WhatsApp (editable con icono lápiz)
          EditableField(
            label: 'WhatsApp',
            value: _associacioData?['whatsapp'] ?? '',
            icon: FontAwesomeIcons.whatsapp,
            keyboardType: TextInputType.phone,
            onSave: (value) => _updateField('whatsapp', value),
          ),

          // Instagram (editable con icono lápiz)
          EditableField(
            label: 'Instagram',
            value: _associacioData?['instagram'] ?? '',
            icon: FontAwesomeIcons.instagram,
            onSave: (value) {
              final cleanValue = value.replaceAll('@', '').trim();
              _updateField('instagram', cleanValue);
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
