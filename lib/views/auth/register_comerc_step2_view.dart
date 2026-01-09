import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/auth/auth_wrapper.dart';
import 'package:somlocal/services/geocoding_service.dart';

class RegisterComercStep2View extends StatefulWidget {
  final String nom;
  final String email;
  final String password;
  final String categoria;

  const RegisterComercStep2View({
    super.key,
    required this.nom,
    required this.email,
    required this.password,
    required this.categoria,
  });

  @override
  State<RegisterComercStep2View> createState() =>
      _RegisterComercStep2ViewState();
}

class _RegisterComercStep2ViewState extends State<RegisterComercStep2View> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _adrecaCtrl = TextEditingController();
  final TextEditingController _telefonCtrl = TextEditingController();
  final TextEditingController _descripcioCtrl = TextEditingController();

  bool _loading = false;

  Future<void> registerComerc() async {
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
          .collection("comercos")
          .doc(cred.user!.uid)
          .set({
        "nom": widget.nom,
        "email": widget.email,
        "categoria": widget.categoria,
        "adreca": _adrecaCtrl.text.trim(),
        "descripcio": _descripcioCtrl.text.trim(),
        "telefon": _telefonCtrl.text.trim(),
        "logo_url": null,
        "rol": "comerc",
        "data_registre": DateTime.now()
      }).timeout(const Duration(seconds: 10));

      // Geocodificar l'adreça en background
      try {
        await GeocodingService().geocodeComercio(
          cred.user!.uid,
          _adrecaCtrl.text.trim(),
        );
      } catch (e) {
        print('Error geocodificant comerç: $e');
        // Continuar encara que falli
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Comerç registrat correctament")),
        );

        // Navegar al AuthWrapper que redirigirá al home de comerç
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

                // Adreça
                TextFormField(
                  controller: _adrecaCtrl,
                  decoration: AppDecorations.inputDecoration("Adreça del comerç"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Telèfon (opcional)
                TextFormField(
                  controller: _telefonCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: AppDecorations.inputDecoration("Telèfon (opcional)"),
                ),

                const SizedBox(height: 16),

                // Descripció (opcional)
                TextFormField(
                  controller: _descripcioCtrl,
                  maxLines: 3,
                  decoration: AppDecorations.inputDecoration("Descripció (opcional)"),
                ),

                const SizedBox(height: 40),

                // Botón Registra't
                ElevatedButton(
                  style: AppDecorations.primaryButtonStyle,
                  onPressed: _loading ? null : registerComerc,
                  child: _loading
                      ? const CircularProgressIndicator(color: AppColors.white)
                      : const Text("Registra't", style: AppTextStyles.buttonText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
