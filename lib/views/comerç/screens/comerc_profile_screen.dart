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
import 'package:somlocal/views/comerç/widgets/horarios_dialog.dart';
import 'package:somlocal/views/comerç/widgets/category_selector.dart';
import 'package:somlocal/views/auth/auth_wrapper.dart';
import 'package:somlocal/services/geocoding_service.dart';

class ComercProfileScreen extends StatefulWidget {
  const ComercProfileScreen({super.key});

  @override
  State<ComercProfileScreen> createState() => _ComercProfileScreenState();
}

class _ComercProfileScreenState extends State<ComercProfileScreen> {
  Map<String, dynamic>? _comecioData;
  bool _loading = true;
  bool _usarMismoWhatsapp = false;
  final _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    _loadComercData();
  }

  Future<void> _loadComercData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection("comercos")
          .doc(user.uid)
          .get();

      if (doc.exists && mounted) {
        setState(() {
          _comecioData = doc.data();
          _usarMismoWhatsapp =
              _comecioData?['whatsapp'] == _comecioData?['telefon'];
          _loading = false;
        });
      }
    }
  }

  Future<void> _updateField(String field, dynamic value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance
            .collection("comercos")
            .doc(user.uid)
            .update({
          field: value,
          'ultima_actualizacio': DateTime.now(),
        });

        // Si s'actualitza l'adreça, re-geocodificar
        if (field == 'adreca' && value is String && value.isNotEmpty) {
          try {
            await GeocodingService().geocodeComercio(user.uid, value);
            print('✅ Adreça geocodificada correctament');
          } catch (e) {
            print('⚠️ Error geocodificant adreça: $e');
            // No mostrar error a l'usuari, la geocodificació és opcional
          }
        }

        if (mounted) {
          setState(() {
            _comecioData?[field] = value;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Actualitzat correctament"),
              backgroundColor: AppColors.primary,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error: $e"),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _uploadLogo(File file) async {
    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final logoUrl = await _storageService.uploadComercLogo(file, user.uid);
        await _updateField('logo_url', logoUrl);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error al pujar logo: $e"),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }

    setState(() => _loading = false);
  }

  Future<void> _showHorariosDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => HorariosDialog(
        currentHorarios: _comecioData?['horarios'],
      ),
    );

    if (result != null) {
      await _updateField('horarios', result);
    }
  }

  String _formatHorarios() {
    if (_comecioData?['horarios'] == null) {
      return 'No configurat';
    }

    final horarios = _comecioData!['horarios'] as Map<String, dynamic>;

    // Count how many days have the same schedule
    final Map<String, List<String>> scheduleGroups = {};

    horarios.forEach((dia, horario) {
      final tancat = horario['tancat'] as bool? ?? false;
      final obre = horario['obre'] as String? ?? '';
      final tanca = horario['tanca'] as String? ?? '';

      final schedule = tancat ? 'Tancat' : '$obre - $tanca';

      if (!scheduleGroups.containsKey(schedule)) {
        scheduleGroups[schedule] = [];
      }
      scheduleGroups[schedule]!.add(dia);
    });

    // If all days are the same, show simplified version
    if (scheduleGroups.length == 1) {
      final schedule = scheduleGroups.keys.first;
      return schedule == 'Tancat' ? 'Sempre tancat' : 'Tots els dies: $schedule';
    }

    // Otherwise show first few entries
    final entries = scheduleGroups.entries.take(2).map((entry) {
      final days = entry.value.length > 1
          ? '${entry.value.length} dies'
          : entry.value.first;
      return '$days: ${entry.key}';
    }).join(', ');

    return '$entries...';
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
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          const Text(
            'Perfil del Comerç',
            style: AppTextStyles.title,
          ),
          const SizedBox(height: AppConstants.paddingLarge),

          // Logo
          Center(
            child: ProfileLogoPicker(
              currentLogoUrl: _comecioData?['logo_url'],
              onImageSelected: _uploadLogo,
              size: 120,
            ),
          ),
          const SizedBox(height: AppConstants.paddingLarge),

          // Business Name
          EditableField(
            label: 'Nom del comerç',
            value: _comecioData?['nom'] ?? '',
            icon: Icons.store,
            onSave: (value) => _updateField('nom', value),
          ),

          // Category
          CategorySelector(
            currentCategory: _comecioData?['categoria'] ?? 'General',
            onSave: (value) => _updateField('categoria', value),
          ),

          // Location/Address
          EditableField(
            label: 'Ubicació',
            value: _comecioData?['adreca'] ?? '',
            icon: Icons.location_on,
            onSave: (value) => _updateField('adreca', value),
          ),

          // Horarios (Business hours)
          GestureDetector(
            onTap: _showHorariosDialog,
            child: Container(
              margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
              padding: const EdgeInsets.all(AppConstants.paddingMedium),
              decoration: BoxDecoration(
                color: AppColors.widgetSecondary,
                borderRadius:
                    BorderRadius.circular(AppConstants.borderRadiusMedium),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Horaris',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatHorarios(),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.edit,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),

          // Description
          EditableField(
            label: 'Descripció',
            value: _comecioData?['descripcio'] ?? '',
            icon: Icons.description,
            maxLines: 4,
            onSave: (value) => _updateField('descripcio', value),
          ),

          // Section title
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppConstants.paddingMedium),
            child: Text(
              'Informació de contacte',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),

          // Email (read-only)
          Container(
            margin: const EdgeInsets.only(bottom: AppConstants.paddingMedium),
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            decoration: BoxDecoration(
              color: AppColors.widgetSecondary.withValues(alpha: 0.5),
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusMedium),
            ),
            child: Row(
              children: [
                const Icon(Icons.email, size: 18, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Email',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _comecioData?['email'] ?? '',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.lock,
                  size: 16,
                  color: AppColors.textPrimary.withValues(alpha: 0.3),
                ),
              ],
            ),
          ),

          // Phone
          EditableField(
            label: 'Telèfon',
            value: _comecioData?['telefon'] ?? '',
            icon: Icons.phone,
            keyboardType: TextInputType.phone,
            onSave: (value) {
              _updateField('telefon', value);
              if (_usarMismoWhatsapp) {
                _updateField('whatsapp', value);
              }
            },
          ),

          // WhatsApp
          EditableField(
            label: 'WhatsApp',
            value: _comecioData?['whatsapp'] ?? _comecioData?['telefon'] ?? '',
            icon: FontAwesomeIcons.whatsapp,
            keyboardType: TextInputType.phone,
            readOnly: _usarMismoWhatsapp,
            onSave: (value) => _updateField('whatsapp', value),
          ),

          // WhatsApp checkbox
          Row(
            children: [
              Checkbox(
                value: _usarMismoWhatsapp,
                onChanged: (value) {
                  setState(() {
                    _usarMismoWhatsapp = value!;
                    if (value) {
                      _updateField('whatsapp', _comecioData?['telefon']);
                      _updateField('usar_mismo_whatsapp', true);
                    } else {
                      _updateField('usar_mismo_whatsapp', false);
                    }
                  });
                },
                activeColor: AppColors.primary,
              ),
              const Text('Utilitzar mateix número que telèfon'),
            ],
          ),
          const SizedBox(height: AppConstants.paddingMedium),

          // Instagram
          EditableField(
            label: 'Instagram',
            value: _comecioData?['instagram'] ?? '',
            icon: FontAwesomeIcons.instagram,
            onSave: (value) {
              // Remove @ if user added it
              final cleanValue = value.replaceAll('@', '').trim();
              _updateField('instagram', cleanValue);
            },
          ),

          const SizedBox(height: AppConstants.paddingLarge),

          // Logout button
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
              child: const Text(
                'Tancar sessió',
                style: AppTextStyles.buttonText,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.paddingLarge),
        ],
      ),
    );
  }
}
