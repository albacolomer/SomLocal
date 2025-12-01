import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
      // 1️⃣ Crear usuari a Firebase Auth
      final UserCredential cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      );

      // 2️⃣ Guardar dades a Cloud Firestore (colecció CLIENTS)
      await FirebaseFirestore.instance.collection("clients").doc(cred.user!.uid).set({
        "nom": _nameCtrl.text.trim(),
        "cognoms": _surnameCtrl.text.trim(),
        "email": _emailCtrl.text.trim(),
        "rol": "client",
        "data_registre": DateTime.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Compte creat correctament 🎉")),
      );

      Navigator.pop(context);

    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.message}")),
      );
    }

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4C6B30),
        title: const Text("Crear compte · Client"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          child: Column(
            children: [

              const SizedBox(height: 20),

              _input("Nom", _nameCtrl),
              const SizedBox(height: 12),

              _input("Cognoms", _surnameCtrl),
              const SizedBox(height: 12),

              _input("Correu electrònic", _emailCtrl,
                  type: TextInputType.emailAddress),
              const SizedBox(height: 12),

              _input("Contrasenya", _passwordCtrl, isPass: true),
              const SizedBox(height: 12),

              _input("Confirma la contrasenya", _confirmCtrl, isPass: true,
                validatorExtra: (value) {
                  if (value != _passwordCtrl.text) return "Les contrasenyes no coincideixen";
                  return null;
                }
              ),

              const SizedBox(height: 25),

              _loading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4C6B30),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: registerClient,
                      child: const Text(
                        "Crear compte",
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  /// 📌 Input reusable
  Widget _input(String label, TextEditingController ctrl,
      {bool isPass = false,
      TextInputType type = TextInputType.text,
      String? Function(String?)? validatorExtra}) {
    return TextFormField(
      controller: ctrl,
      obscureText: isPass,
      keyboardType: type,
      validator: (value) {
        if (value == null || value.isEmpty) return "Camp obligatori";
        if (validatorExtra != null) return validatorExtra(value);
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xFFEDEDED),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
