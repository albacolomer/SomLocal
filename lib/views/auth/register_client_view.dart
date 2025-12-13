import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/styles.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/views/auth/auth_wrapper.dart';

class RegisterClientView extends StatefulWidget {
  const RegisterClientView({super.key});

  @override
  State<RegisterClientView> createState() => _RegisterClientViewState();
}

class _RegisterClientViewState extends State<RegisterClientView> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _surnameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  bool _loading = false;

  Future<void> registerClient() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      // Crear usuario en Firebase Auth
      final UserCredential cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      ).timeout(const Duration(seconds: 15));

      // Guardar datos en Firestore
      await FirebaseFirestore.instance
          .collection("clients")
          .doc(cred.user!.uid)
          .set({
        "nom": _nameCtrl.text.trim(),
        "cognoms": _surnameCtrl.text.trim(),
        "email": _emailCtrl.text.trim(),
        "rol": "client",
        "data_registre": DateTime.now(),
      }).timeout(const Duration(seconds: 10));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Compte creat correctament")),
        );

        // Navegar al AuthWrapper que redirigirá al home de cliente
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

                // Nom
                TextFormField(
                  controller: _nameCtrl,
                  decoration: AppDecorations.inputDecoration("Nom"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Cognoms
                TextFormField(
                  controller: _surnameCtrl,
                  decoration: AppDecorations.inputDecoration("Cognoms"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Correu electrònic
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: AppDecorations.inputDecoration("Correu electrònic"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    if (!value.contains('@')) {
                      return "Correu electrònic no vàlid";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Contrasenya
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: AppDecorations.inputDecoration("Contrasenya"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    if (value.length < 6) {
                      return "Mínim 6 caràcters";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Confirmació contrasenya
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: true,
                  decoration: AppDecorations.inputDecoration("Confirmació contrasenya"),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Camp obligatori";
                    }
                    if (value != _passwordCtrl.text) {
                      return "Les contrasenyes no coincideixen";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 40),

                // Botón Registra't
                ElevatedButton(
                  style: AppDecorations.primaryButtonStyle,
                  onPressed: _loading ? null : registerClient,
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
