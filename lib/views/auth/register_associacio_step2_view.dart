import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/auth/auth_wrapper.dart';

class RegisterAssociacioStep2View extends StatefulWidget {
  final String nom;
  final String email;
  final String password;

  const RegisterAssociacioStep2View({
    super.key,
    required this.nom,
    required this.email,
    required this.password,
  });

  @override
  State<RegisterAssociacioStep2View> createState() =>
      _RegisterAssociacioStep2ViewState();
}

class _RegisterAssociacioStep2ViewState
    extends State<RegisterAssociacioStep2View> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _municipiCtrl = TextEditingController();
  final TextEditingController _sectorCtrl = TextEditingController();
  final TextEditingController _descripcioCtrl = TextEditingController();

  bool _loading = false;

  String? _validateMunicipiOrSector() {
    if (_municipiCtrl.text.trim().isEmpty && _sectorCtrl.text.trim().isEmpty) {
      return "Has d'omplir almenys Municipi o Sector";
    }
    return null;
  }

  Future<void> registerAssociacio() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      // Crear usuario en Firebase Auth
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: widget.email,
        password: widget.password,
      ).timeout(const Duration(seconds: 15));

      // Guardar datos en Firestore
      await FirebaseFirestore.instance
          .collection("associacions")
          .doc(cred.user!.uid)
          .set({
        "nom": widget.nom,
        "email": widget.email,
        "municipi": _municipiCtrl.text.trim(),
        "categoria": _sectorCtrl.text.trim(),
        "descripcio": _descripcioCtrl.text.trim(),
        "rol": "associacio",
        "data_registre": DateTime.now(),
      }).timeout(const Duration(seconds: 10));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Associació registrada correctament")),
        );

        // Navegar al AuthWrapper que redirigirá al home de associació
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const AuthWrapper()),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        String errorMsg;
        if (e.code == 'email-already-in-use') {
          errorMsg = 'Aquest correu electrònic ja està registrat';
        } else if (e.code == 'weak-password') {
          errorMsg = 'La contrasenya és massa feble';
        } else if (e.code == 'invalid-email') {
          errorMsg = 'Correu electrònic no vàlid';
        } else if (e.code == 'network-request-failed') {
          errorMsg = 'Error de connexió. Comprova la teva connexió a internet';
        } else {
          errorMsg = e.message ?? 'Error inesperat';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error de connexió. Torna-ho a provar')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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

                // Botón "enrere" (atrás)
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.arrow_back_ios, size: 16),
                        SizedBox(width: 4),
                        Text("enrere", style: AppTextStyles.link),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Título
                const Center(
                  child: Text("REGISTRE", style: AppTextStyles.title),
                ),

                const SizedBox(height: 40),

                // Municipi
                TextFormField(
                  controller: _municipiCtrl,
                  decoration: AppDecorations.inputDecoration("Municipi (opcional)"),
                  validator: (value) => _validateMunicipiOrSector(),
                ),

                const SizedBox(height: 16),

                // Sector
                TextFormField(
                  controller: _sectorCtrl,
                  decoration: AppDecorations.inputDecoration("Sector (opcional)"),
                  validator: (value) => _validateMunicipiOrSector(),
                ),

                const SizedBox(height: 8),

                // Nota informativa
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    "* Has d'omplir almenys un dels dos camps: Municipi o Sector",
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary.withValues(alpha: 0.6),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Descripció (opcional)
                TextFormField(
                  controller: _descripcioCtrl,
                  maxLines: 3,
                  decoration:
                      AppDecorations.inputDecoration("Descripció (opcional)"),
                ),

                const SizedBox(height: 40),

                // Botón Registra't
                ElevatedButton(
                  style: AppDecorations.primaryButtonStyle,
                  onPressed: _loading ? null : registerAssociacio,
                  child: _loading
                      ? const CircularProgressIndicator(color: AppColors.white)
                      : const Text("Registra't",
                          style: AppTextStyles.buttonText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
