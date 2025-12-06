import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/utils/styles.dart';

class ClientConfigScreen extends StatefulWidget {
  const ClientConfigScreen({super.key});

  @override
  State<ClientConfigScreen> createState() => _ClientConfigScreenState();
}

class _ClientConfigScreenState extends State<ClientConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomCognomsCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  bool _loading = true;
  bool _showPasswordFields = false;
  String _email = '';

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
        final data = doc.data()!;
        setState(() {
          _nomCognomsCtrl.text = '${data['nom']} ${data['cognoms']}';
          _email = data['email'];
          _loading = false;
        });
      }
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Separar nom y cognoms
        final parts = _nomCognomsCtrl.text.trim().split(' ');
        final nom = parts.first;
        final cognoms = parts.length > 1 ? parts.sublist(1).join(' ') : '';

        // Actualizar Firestore
        await FirebaseFirestore.instance
            .collection("clients")
            .doc(user.uid)
            .update({
          'nom': nom,
          'cognoms': cognoms,
        });

        // Si hay contraseña nueva, actualizar
        if (_showPasswordFields && _passwordCtrl.text.isNotEmpty) {
          await user.updatePassword(_passwordCtrl.text);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Dades actualitzades correctament'),
              backgroundColor: AppColors.primary,
            ),
          );
          Navigator.pop(context);
        }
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

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Botón enrere
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_back_ios, size: 16),
                        SizedBox(width: 4),
                        Text("enrere", style: AppTextStyles.link),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Título
                const Center(
                  child: Text('CONFIGURACIO', style: AppTextStyles.title),
                ),
                const SizedBox(height: AppConstants.paddingLarge),

                // Campo: Nom i cognoms (editable)
                TextFormField(
                  controller: _nomCognomsCtrl,
                  decoration: AppDecorations.inputDecoration('Nom i cognoms'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Camp obligatori';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.paddingMedium),

                // Campo: Correu electrònic (solo lectura)
                TextFormField(
                  initialValue: _email,
                  decoration: AppDecorations.inputDecoration('Correu electrònic')
                      .copyWith(
                    enabled: false,
                    suffixIcon: const Icon(Icons.lock, size: 18),
                  ),
                ),
                const SizedBox(height: AppConstants.paddingMedium),

                // Link/Botón: Canviar contrasenya
                TextButton(
                  onPressed: () {
                    setState(() {
                      _showPasswordFields = !_showPasswordFields;
                    });
                  },
                  child: Text(
                    _showPasswordFields
                        ? 'Amagar camps de contrasenya'
                        : 'Canviar contrasenya',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                // Campos de contraseña (condicionales)
                if (_showPasswordFields) ...[
                  const SizedBox(height: AppConstants.paddingMedium),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration:
                        AppDecorations.inputDecoration('Canviar Contrassenya'),
                    validator: (value) {
                      if (_showPasswordFields &&
                          (value == null || value.isEmpty)) {
                        return 'Camp obligatori';
                      }
                      if (value != null &&
                          value.isNotEmpty &&
                          value.length < 6) {
                        return 'Mínim 6 caràcters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppConstants.paddingMedium),
                  TextFormField(
                    controller: _confirmPasswordCtrl,
                    obscureText: true,
                    decoration: AppDecorations.inputDecoration(
                        'Confirmació contrassenya'),
                    validator: (value) {
                      if (_showPasswordFields && value != _passwordCtrl.text) {
                        return 'Les contrasenyes no coincideixen';
                      }
                      return null;
                    },
                  ),
                ],

                const SizedBox(height: AppConstants.paddingXLarge),

                // Botón Guardar
                ElevatedButton(
                  onPressed: _guardar,
                  style: AppDecorations.primaryButtonStyle,
                  child: const Text('Guardar', style: AppTextStyles.buttonText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nomCognomsCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }
}
