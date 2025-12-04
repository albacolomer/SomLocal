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
  final TextEditingController _descripcioCtrl = TextEditingController();

  bool _loading = false;

  Future<void> registerAssociacio() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      // Crear usuario en Firebase Auth
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: widget.email,
        password: widget.password,
      );

      // Guardar datos en Firestore
      await FirebaseFirestore.instance
          .collection("associacions")
          .doc(cred.user!.uid)
          .set({
        "nom": widget.nom,
        "email": widget.email,
        "municipi": _municipiCtrl.text.trim(),
        "descripcio": _descripcioCtrl.text.trim(),
        "rol": "associacio",
        "data_registre": DateTime.now(),
      });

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Error inesperat")),
        );
      }
    }

    setState(() => _loading = false);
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

                // Municipi o sector
                TextFormField(
                  controller: _municipiCtrl,
                  decoration:
                      AppDecorations.inputDecoration("Municipi o sector"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    return null;
                  },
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
